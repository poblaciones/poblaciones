"""Convierte los videos originales del listado y arma la carpeta de medios del sitio.

Deja en <salida>/reels los verticales y en <salida>/tutorials los horizontales, cada uno con su carátula,
y un videos.json con los datos de cada archivo. Se puede interrumpir y volver a ejecutar: no reconvierte lo
hecho, y renombra los archivos si cambió el título.

Sin argumentos usa videos.csv de su carpeta, busca los originales en Producción/producciones y escribe en
storage/content de services o, fuera de él, en la que está junto a este archivo.
"""

import argparse
import csv
import datetime
import hashlib
import json
import re
import shutil
import subprocess
import tempfile
import unicodedata
from pathlib import Path

PROFILES = {
    '720p': {'short_side': 720, 'video_bitrate': '350k'},
    '1080p': {'short_side': 1080, 'video_bitrate': '700k'},
}
TYPES_WITH_SCREENS = ['casos', 'tutoriales']
# Deben coincidir con cvt_file_prefix y con las reglas de VideoFileNames.php.
FILE_PREFIXES = {
    'cartografias': 'cartografia',
    'casos': 'casos',
    'datos': 'datos',
    'novedades': 'novedades',
    'que-son': 'que_son',
    'tutoriales': 'tutoriales',
}
MAX_TITLE_LENGTH = 70
REEL_SUFFIX = '_reel'
AUDIO_BITRATE = '64k'
POSTER_SECOND = 1.0
PASS_TIMEOUT_SECONDS = 45 * 60


def find_folder_with(name):
    folder = Path(__file__).resolve().parent
    while folder.parent != folder:
        if (folder / name).is_dir():
            return folder
        folder = folder.parent
    return None


def find_ffmpeg():
    ffmpeg = shutil.which('ffmpeg')
    if ffmpeg is None:
        import imageio_ffmpeg
        ffmpeg = imageio_ffmpeg.get_ffmpeg_exe()
    return ffmpeg


def default_output_folder(script_folder):
    services_folder = script_folder.parents[1]
    if (services_folder / 'startup.php').is_file():
        return services_folder / 'storage' / 'content'
    else:
        return script_folder / 'storage' / 'content'


def read_arguments():
    script_folder = Path(__file__).resolve().parent
    production = find_folder_with('producciones')
    default_sources = None
    default_log = None
    if production is not None:
        default_sources = production / 'producciones'
        if (production / 'jobs').is_dir():
            default_log = production / 'jobs' / 'registro_videos.txt'
    parser = argparse.ArgumentParser(description='Convierte los videos del sitio.')
    parser.add_argument('--listing', type=Path, default=script_folder / 'videos.csv', help='videos.csv')
    parser.add_argument('--sources', type=Path, default=default_sources, help='carpeta con los originales')
    parser.add_argument('--output', type=Path, default=default_output_folder(script_folder), help='carpeta de medios')
    parser.add_argument('--log', type=Path, default=default_log, help='archivo de registro')
    arguments = parser.parse_args()
    if arguments.sources is None:
        parser.error('indique con --sources la carpeta de los videos originales')
    return arguments


class Log:
    def __init__(self, path):
        self.path = path

    def write(self, message):
        line = datetime.datetime.now().strftime('%H:%M:%S') + '  ' + message
        print(line, flush=True)
        if self.path is not None:
            with open(self.path, 'a', encoding='utf-8') as file:
                file.write(line + '\n')


def sanitize(text):
    decomposed = unicodedata.normalize('NFD', text.lower())
    plain = ''.join(character for character in decomposed if unicodedata.category(character) != 'Mn')
    return re.sub(r'[^a-z0-9]+', '_', plain).strip('_')[:MAX_TITLE_LENGTH].rstrip('_')


def name_from_title(row):
    prefix = FILE_PREFIXES[row['tipo']]
    name = sanitize(row['titulo_propuesto'])
    if name == prefix or name.startswith(prefix + '_'):
        return name
    return f'{prefix}_{name}'


def assign_names(rows):
    """Nombre de archivo de cada video. Los horizontales van primero, para que los cortos tomen su nombre."""
    names = {}
    used = set()
    for row in sorted(rows, key=lambda item: item['vertical'] == 'si'):
        if row['vertical'] != 'si':
            base = name_from_title(row)
        elif row['video_largo'] in names:
            base = names[row['video_largo']] + REEL_SUFFIX
        else:
            base = name_from_title(row) + REEL_SUFFIX
        name = base
        number = 2
        while (subfolder_for(row), name) in used:
            name = f'{base}_{number}'
            number += 1
        used.add((subfolder_for(row), name))
        names[row['clave']] = name
    return names


def description_path(source):
    """El texto para publicar que acompaña al video: «video_gem.mp4» va con «descripcion_gem.txt»."""
    for voice_suffix in ['_gem_varon', '_gem', '']:
        if source.stem.endswith(voice_suffix):
            candidate = source.parent / f'descripcion{voice_suffix}.txt'
            if candidate.is_file():
                return candidate
    return None


def parse_chapter(line):
    timed = re.match(r'^\s*(?:(\d+):)?(\d{1,2}):(\d{2})\s+(.+?)\s*$', line)
    if timed is None:
        return None
    hours, minutes, seconds, title = timed.groups()
    return {'second': int(hours or 0) * 3600 + int(minutes) * 60 + int(seconds), 'title': title}


def remove_supplementary_characters(line):
    """La conexión a la base usa utf8 de tres bytes: los emojis no se pueden guardar."""
    kept = ''.join(character for character in line if ord(character) <= 0xFFFF)
    if kept != line:
        return kept.strip()
    return line


def split_blocks(text):
    """Separa los capítulos y agrupa el resto en bloques divididos por líneas vacías."""
    chapters = []
    blocks = []
    current = []
    for raw_line in text.splitlines() + ['']:
        line = raw_line.rstrip()
        chapter = parse_chapter(line)
        if chapter is not None:
            chapters.append(chapter)
        elif line != '':
            current.append(line)
        elif len(current) > 0:
            blocks.append(current)
            current = []
    return chapters, blocks


def is_social_header(block):
    """Los enlaces a las redes son iguales para todos los videos: se agregan al publicar en YouTube."""
    return all(line.startswith(('Poblaciones: http', 'Instagram')) for line in block)


def is_headline(block):
    """Primera línea de una publicación en redes, que repite el título del video: se reconoce por su emoji."""
    return len(block) == 1 and any(unicodedata.category(character) == 'So' for character in block[0])


def starts_credits(block):
    return block[0].startswith(('Música:', 'Referencias'))


def join_blocks(blocks):
    text = '\n\n'.join('\n'.join(block) for block in blocks)
    return '\n'.join(remove_supplementary_characters(line) for line in text.split('\n'))


def parse_description(text):
    """Devuelve los capítulos, la descripción del video y sus créditos y referencias."""
    chapters, blocks = split_blocks(text)
    blocks = [block for block in blocks if not is_social_header(block)]
    if len(blocks) > 1 and is_headline(blocks[0]):
        blocks = blocks[1:]
    credits_start = len(blocks)
    for position in range(len(blocks) - 1, -1, -1):
        if starts_credits(blocks[position]):
            credits_start = position
    return chapters, join_blocks(blocks[:credits_start]), join_blocks(blocks[credits_start:])


def read_description(source):
    path = description_path(source)
    if path is None:
        return [], '', ''
    return parse_description(path.read_text(encoding='utf-8-sig', errors='replace'))


def read_listing(path):
    with open(path, encoding='utf-8-sig', newline='') as file:
        return list(csv.DictReader(file))


def index_sources(folder):
    sources = {}
    for path in folder.rglob('*'):
        if path.suffix.lower() in ['.mp4', '.mov', '.webm', '.mkv'] and path.is_file():
            sources.setdefault(path.name, []).append(path)
    return sources


def choose_source(candidates, expected_megabytes):
    """Con nombres repetidos, gana el archivo cuyo peso se acerca más al del listado."""
    if expected_megabytes == '':
        return max(candidates, key=lambda path: path.stat().st_mtime)
    expected_bytes = float(expected_megabytes) * 1000000
    return min(candidates, key=lambda path: abs(path.stat().st_size - expected_bytes))


def probe(ffmpeg, path):
    result = subprocess.run([ffmpeg, '-hide_banner', '-i', str(path)], capture_output=True, text=True,
                            encoding='utf-8', errors='replace')
    duration = re.search(r'Duration: (\d+):(\d+):(\d+\.\d+)', result.stderr)
    video = re.search(r'Stream #.*?Video: (\w+).*?, (\d{2,5})x(\d{2,5})', result.stderr)
    if duration is None or video is None:
        raise RuntimeError(f'No se pudo leer {path}:\n{result.stderr}')
    hours, minutes, seconds = duration.groups()
    return {
        'seconds': int(hours) * 3600 + int(minutes) * 60 + float(seconds),
        'codec': video.group(1),
        'width': int(video.group(2)),
        'height': int(video.group(3)),
    }


def profile_for(row):
    if row['vertical'] != 'si' and row['tipo'] in TYPES_WITH_SCREENS:
        return '1080p'
    return '720p'


def subfolder_for(row):
    if row['vertical'] == 'si':
        return 'reels'
    return 'tutorials'


def scale_filter(row, short_side):
    if row['vertical'] == 'si':
        return f"scale='min({short_side},iw)':-2"
    return f"scale=-2:'min({short_side},ih)'"


def run_ffmpeg(ffmpeg, arguments):
    command = [ffmpeg, '-hide_banner', '-loglevel', 'error', '-y'] + arguments
    subprocess.run(command, check=True, timeout=PASS_TIMEOUT_SECONDS)


def encode_two_passes(ffmpeg, row, source, target, work_folder):
    profile = PROFILES[profile_for(row)]
    video_options = [
        '-map', '0:v:0',
        '-vf', scale_filter(row, profile['short_side']),
        '-c:v', 'libx264', '-preset', 'slow', '-pix_fmt', 'yuv420p',
        '-b:v', profile['video_bitrate'],
        '-force_key_frames', 'expr:gte(t,n_forced*2)',
        '-passlogfile', str(work_folder / 'passes'),
    ]
    run_ffmpeg(ffmpeg, ['-i', str(source)] + video_options + ['-pass', '1', '-an', '-f', 'null', '-'])
    run_ffmpeg(ffmpeg, ['-i', str(source)] + video_options + [
        '-pass', '2',
        '-map', '0:a:0?', '-c:a', 'aac', '-b:a', AUDIO_BITRATE, '-ac', '1',
        '-movflags', '+faststart',
        str(target),
    ])


def convert(ffmpeg, row, source, work_folder):
    target = work_folder / 'converted.mp4'
    encode_two_passes(ffmpeg, row, source, target, work_folder)
    original = probe(ffmpeg, source)
    if target.stat().st_size >= source.stat().st_size and original['codec'] == 'h264':
        run_ffmpeg(ffmpeg, ['-i', str(source), '-c', 'copy', '-movflags', '+faststart', str(target)])
    return target


def fingerprint(path):
    digest = hashlib.sha256()
    with open(path, 'rb') as file:
        while chunk := file.read(1024 * 1024):
            digest.update(chunk)
    return digest.hexdigest()[:8]


def extract_poster(ffmpeg, video, seconds, target):
    second = min(POSTER_SECOND, seconds / 2)
    run_ffmpeg(ffmpeg, ['-ss', f'{second:.2f}', '-i', str(video), '-frames:v', '1', '-q:v', '4', str(target)])


def read_manifest(path):
    if path.exists():
        with open(path, encoding='utf-8') as file:
            return {video['key']: video for video in json.load(file)}
    return {}


def write_manifest(path, videos):
    with open(path, 'w', encoding='utf-8') as file:
        json.dump(list(videos.values()), file, ensure_ascii=False, indent=1)


def is_done(entry, source, row, output):
    if entry is None:
        return False
    same_source = entry['source_bytes'] == source.stat().st_size and entry['profile'] == profile_for(row)
    files_present = (output / entry['file']).exists() and (output / entry['poster']).exists()
    return same_source and files_present


def delete_previous_files(entry, output):
    if entry is not None:
        (output / entry['file']).unlink(missing_ok=True)
        (output / entry['poster']).unlink(missing_ok=True)


def remove_unlisted(videos, rows, output, log):
    """Un video que se sacó del listado no puede quedar en la carpeta que se copia a los servidores."""
    listed = {row['clave'] for row in rows}
    unlisted = [key for key in videos if key not in listed]
    for key in unlisted:
        delete_previous_files(videos.pop(key), output)
        log.write(f'{key}: ya no está en el listado; se borran sus archivos')


def split_list(value):
    return [part.strip() for part in value.split(';') if part.strip() != '']


def source_date(source):
    """Fecha del original: es la fecha de publicación con la que se da de alta."""
    return datetime.date.fromtimestamp(source.stat().st_mtime).isoformat()


def listing_data(row, source):
    """Datos del listado y del original, que se copian al manifiesto para generar las altas en la base."""
    chapters, description, credit_lines = read_description(source)
    summary = row['resumen_propuesto']
    if summary == '':
        summary = description.split('\n\n')[0]
    return {
        'key': row['clave'],
        'type_slug': row['tipo'],
        'topic_slugs': split_list(row['tema']),
        'caption': row['titulo_propuesto'],
        'summary': summary,
        'description': description,
        'credits': credit_lines,
        'text_origin': row['origen_del_dato'],
        'work_ids': [int(value) for value in split_list(row['cartografia_publicada'])],
        'boundary_ids': [int(value) for value in split_list(row['delimitacion_publicada'])],
        'is_vertical': row['vertical'] == 'si',
        'long_video_key': row['video_largo'],
        'chapters': chapters,
        'source_date': source_date(source),
    }


def move_to_name(entry, row, name, output):
    """Deja el video y la carátula ya convertidos con el nombre que les corresponde."""
    for field, extension in [('file', 'mp4'), ('poster', 'jpg')]:
        target = f'{subfolder_for(row)}/{name}.{extension}'
        if entry[field] != target:
            (output / entry[field]).replace(output / target)
            entry[field] = target
    entry['file_version'] = fingerprint(output / entry['file'])
    entry['poster_version'] = fingerprint(output / entry['poster'])


def prepare_video(ffmpeg, row, source, output):
    with tempfile.TemporaryDirectory() as temporary:
        work_folder = Path(temporary)
        converted = convert(ffmpeg, row, source, work_folder)
        information = probe(ffmpeg, converted)
        folder = output / subfolder_for(row)
        folder.mkdir(parents=True, exist_ok=True)
        # Nombre provisorio: move_to_name le da el definitivo.
        file = folder / f"{row['clave']}.mp4"
        poster = folder / f"{row['clave']}.jpg"
        extract_poster(ffmpeg, converted, information['seconds'], poster)
        shutil.move(converted, file)
    return {
        'file': file.relative_to(output).as_posix(),
        'poster': poster.relative_to(output).as_posix(),
        'duration_seconds': round(information['seconds']),
        'width': information['width'],
        'height': information['height'],
        'bytes': file.stat().st_size,
        'profile': profile_for(row),
        'source_name': source.name,
        'source_bytes': source.stat().st_size,
    }


def write_contact_sheet(videos, output, target):
    from PIL import Image, ImageDraw
    columns = 9
    cell_width, cell_height, label_height = 200, 250, 24
    rows = (len(videos) + columns - 1) // columns
    sheet = Image.new('RGB', (columns * cell_width, rows * (cell_height + label_height)), 'white')
    draw = ImageDraw.Draw(sheet)
    for position, entry in enumerate(videos.values()):
        left = (position % columns) * cell_width
        top = (position // columns) * (cell_height + label_height)
        with Image.open(output / entry['poster']) as poster:
            poster.thumbnail((cell_width - 8, cell_height - 4))
            sheet.paste(poster, (left + 4, top + 2))
        draw.text((left + 4, top + cell_height + 4), entry['key'][:32], fill='black')
    sheet.save(target, quality=80)


def main():
    arguments = read_arguments()
    log = Log(arguments.log)
    ffmpeg = find_ffmpeg()
    rows = read_listing(arguments.listing)
    sources = index_sources(arguments.sources)
    arguments.output.mkdir(parents=True, exist_ok=True)
    (arguments.output / 'videographs').mkdir(exist_ok=True)
    manifest_path = arguments.output / 'videos.json'
    videos = read_manifest(manifest_path)
    names = assign_names(rows)
    missing = []
    log.write(f'inicio: {len(rows)} videos en el listado')
    remove_unlisted(videos, rows, arguments.output, log)
    write_manifest(manifest_path, videos)
    for number, row in enumerate(rows, start=1):
        candidates = sources.get(row['archivo_original'], [])
        if len(candidates) == 0:
            missing.append(row['clave'])
            log.write(f"{number}/{len(rows)} falta el original de {row['clave']}")
        else:
            source = choose_source(candidates, row['megabytes_del_original'])
            entry = videos.get(row['clave'])
            if not is_done(entry, source, row, arguments.output):
                delete_previous_files(entry, arguments.output)
                entry = prepare_video(ffmpeg, row, source, arguments.output)
                log.write(f"{number}/{len(rows)} {row['clave']}: {entry['source_bytes'] / 1000000:.1f} MB -> "
                          f"{entry['bytes'] / 1000000:.1f} MB, {entry['duration_seconds']} s")
            entry.update(listing_data(row, source))
            move_to_name(entry, row, names[row['clave']], arguments.output)
            videos[row['clave']] = entry
            write_manifest(manifest_path, videos)
    write_contact_sheet(videos, arguments.output, arguments.listing.parent / 'caratulas_revision.jpg')
    total = sum(video['bytes'] for video in videos.values())
    log.write(f'fin: {len(videos)} videos, {total / 1000000:.0f} MB; faltan: {missing}')


if __name__ == '__main__':
    main()
