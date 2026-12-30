import { describe, it, expect } from './_harness.mjs';
import { chapterIndexAt, formatDuration, paragraphsOf } from '../classes/formats.js';
import { createMediaLocator } from '../classes/media.js';
import { chapterSegments, segmentProgress, placeTooltip } from '../classes/chapters.js';
import { describeCollection } from '../classes/collections.js';
import { createUsageTracker } from '../classes/usage.js';
import { resolveServerUrl } from '../classes/server.js';

describe('Formatos');

it('la duración se escribe con horas solo cuando hacen falta', () => {
	expect(formatDuration(5)).toBe('0:05');
	expect(formatDuration(305)).toBe('5:05');
	expect(formatDuration(3723)).toBe('1:02:03');
});

it('los párrafos omiten las líneas de etiquetas', () => {
	expect(paragraphsOf('Uno.\n\n#mapas #datos\n\nDos.\n#otra')).toEqual(['Uno.', 'Dos.']);
	expect(paragraphsOf(null)).toEqual([]);
});

it('el capítulo en curso es el último que ya empezó', () => {
	const chapters = [{ Second: 5 }, { Second: 30 }];
	expect(chapterIndexAt(chapters, 0)).toBe(-1);
	expect(chapterIndexAt(chapters, 29.9)).toBe(0);
	expect(chapterIndexAt(chapters, 30)).toBe(1);
});

describe('Capítulos en la línea de tiempo');

it('cada tramo termina donde empieza el siguiente y el último, con el video', () => {
	const chapters = [{ Second: 0, Caption: 'Uno' }, { Second: 30, Caption: 'Dos' }];
	expect(chapterSegments(chapters, 90)).toEqual([
		{ start: 0, end: 30, caption: 'Uno' },
		{ start: 30, end: 90, caption: 'Dos' }
	]);
});

it('lo anterior al primer capítulo no lleva título y se omiten los que exceden la duración', () => {
	const chapters = [{ Second: '10', Caption: 'Uno' }, { Second: 500, Caption: 'Fuera' }];
	expect(chapterSegments(chapters, 60)).toEqual([
		{ start: 0, end: 10, caption: '' },
		{ start: 10, end: 60, caption: 'Uno' }
	]);
});

it('el avance de un tramo queda entre cero y uno', () => {
	const segment = { start: 10, end: 30 };
	expect(segmentProgress(segment, 5)).toBe(0);
	expect(segmentProgress(segment, 20)).toBe(0.5);
	expect(segmentProgress(segment, 80)).toBe(1);
});

describe('Medios');

it('arma la dirección sobre el servidor y agrega la versión', () => {
	const media = createMediaLocator('https://datos.ejemplo.org', '/media', []);
	expect(media.url('reels/a.mp4', '0a1b')).toBe('https://datos.ejemplo.org/media/reels/a.mp4?v=0a1b');
	expect(media.url(null, 'x')).toBe('');
});

it('con una copia, la usa y deja el original como respaldo', () => {
	const media = createMediaLocator('https://datos.ejemplo.org', '/media', ['https://copia.ejemplo.org/media/']);
	expect(media.url('reels/a.mp4')).toBe('https://copia.ejemplo.org/media/reels/a.mp4');
	expect(media.fallbackUrl('reels/a.mp4')).toBe('https://datos.ejemplo.org/media/reels/a.mp4');
});

it('completa las imágenes del cuerpo y no toca las direcciones ajenas', () => {
	const media = createMediaLocator('https://datos.ejemplo.org', '/media', []);
	const html = '<img src="/media/pages/a.jpg"><a href="/media/x">y</a>';
	expect(media.rewriteBody(html)).toBe('<img src="https://datos.ejemplo.org/media/pages/a.jpg"><a href="/media/x">y</a>');
});

describe('Colecciones');

it('cada fila del inicio tiene sus filtros y su dirección', () => {
	const links = [{ Block: 'home_row', Url: 'topic:salud', Caption: 'Salud' }];
	const topic = describeCollection('topic:salud', links);
	expect(topic.path).toBe('/tema/salud');
	expect(topic.caption).toBe('Salud');
	expect(topic.filters).toEqual({ topic: 'salud' });
	expect(describeCollection('vertical', links).filters).toEqual({ vertical: true });
	expect(describeCollection('type:casos', links).path).toBe('/explorar/type:casos');
	expect(describeCollection('places', links)).toBeNull();
});

describe('Uso de los videos');

it('cada suceso se informa una vez y el tráfico al cerrar', () => {
	const sent = [];
	const tracker = createUsageTracker(7, (id, event, fraction) => sent.push(event + ':' + fraction), () => sent.push('salida'));
	tracker.playing();
	tracker.playing();
	tracker.progress(0.2);
	tracker.progress(0.6);
	tracker.progress(0.3);
	tracker.close(false);
	tracker.close(false);
	expect(sent).toEqual(['play:0', 'half:0', 'bytes:0.6']);
});

it('sin reproducción no se informa nada', () => {
	const sent = [];
	const tracker = createUsageTracker(7, () => sent.push('x'), () => sent.push('y'));
	tracker.close(true);
	expect(sent).toEqual([]);
});

describe('Servidor');

it('usa el de la plantilla y, sin ella, el de desarrollo o el propio', () => {
	expect(resolveServerUrl('https://datos.ejemplo.org/', '', 'http://localhost')).toBe('https://datos.ejemplo.org');
	expect(resolveServerUrl('{{ server_url }}', 'https://desa.ejemplo.org', 'http://localhost')).toBe('https://desa.ejemplo.org');
	expect(resolveServerUrl('', undefined, 'http://localhost')).toBe('http://localhost');
});

it('el rótulo se centra en el punto y no se sale por los costados', () => {
	const limits = { from: -10, to: 610 };
	expect(placeTooltip(300, 200, limits)).toBe(200);
	expect(placeTooltip(0, 200, limits)).toBe(-10);
	expect(placeTooltip(600, 200, limits)).toBe(410);
});
