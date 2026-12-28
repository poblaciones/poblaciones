import { formatTime, youtubeChapters } from './chapters';

/** Bloque fijo de las descripciones: el sitio y las redes cargadas en Enlaces. */
export function socialBlock(socialLinks, siteUrl) {
	const lines = ['Poblaciones: ' + siteUrl];
	for (const link of socialLinks) {
		lines.push(link.Caption + ': ' + link.Url);
	}
	return lines.join('\n');
}

export function chapterLines(chapters) {
	const lines = youtubeChapters(chapters).map(function (chapter) {
		return formatTime(chapter.Second) + ' ' + chapter.Caption;
	});
	return lines.join('\n');
}

/** longVideo: en un video vertical, la versión larga, si tiene. */
export function youtubeDescription(video, socialLinks, longVideo, siteUrl) {
	const blocks = [socialBlock(socialLinks, siteUrl), video.Description];
	if (video.Slug) {
		blocks.push('Ver en Poblaciones: ' + siteUrl + '/content/video/' + video.Slug);
	}
	if (longVideo && longVideo.Slug) {
		blocks.push('Versión completa: ' + siteUrl + '/content/video/' + longVideo.Slug);
	}
	blocks.push(video.Credits, chapterLines(video.Chapters));
	return blocks.filter(function (block) {
		return block !== null && block !== undefined && block.trim() !== '';
	}).join('\n\n');
}
