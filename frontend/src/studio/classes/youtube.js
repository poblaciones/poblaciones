import { formatTime, youtubeChapters } from './chapters';
import { addressOfVideo, publishedAddressOf, replaceLinkMarks } from './linkMarks';
import { hasYoutubeTexts } from './socialTexts';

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

function addressBlocks(video, longVideo, siteUrl) {
	const blocks = [];
	if (video.Slug) {
		blocks.push('Ver en Poblaciones: ' + addressOfVideo(siteUrl, video));
	}
	if (longVideo && longVideo.Slug) {
		blocks.push('Versión completa: ' + addressOfVideo(siteUrl, longVideo));
	}
	return blocks;
}

function joinBlocks(blocks) {
	return blocks.filter(function (block) {
		return block !== null && block !== undefined && block.trim() !== '';
	}).join('\n\n');
}

/** longVideo: en un video vertical, la versión larga, si tiene. */
export function youtubeDescription(video, socialLinks, longVideo, siteUrl) {
	return joinBlocks([socialBlock(socialLinks, siteUrl), video.Description]
		.concat(addressBlocks(video, longVideo, siteUrl), [video.Credits, chapterLines(video.Chapters)]));
}

/** La descripción que trae un video importado ya incluye créditos, capítulos y redes: solo se agregan los enlaces que falten. */
function importedDescription(video, longVideo, siteUrl) {
	const text = replaceLinkMarks(video.Social.youtube.description, addressOfVideo(siteUrl, video), publishedAddressOf(siteUrl, longVideo));
	let publishedLongVideo = null;
	if (publishedAddressOf(siteUrl, longVideo) !== null) {
		publishedLongVideo = longVideo;
	}
	const missing = addressBlocks(video, publishedLongVideo, siteUrl).filter(function (block) {
		const address = block.substring(block.indexOf('http'));
		return !text.includes(address);
	});
	return joinBlocks([text].concat(missing));
}

/** Título, descripción y etiquetas para YouTube. */
export function youtubeTexts(video, topicNames, socialLinks, longVideo, siteUrl) {
	if (hasYoutubeTexts(video.Social)) {
		return {
			title: video.Social.youtube.title || video.Caption,
			description: importedDescription(video, longVideo, siteUrl),
			tags: video.Social.youtube.tags
		};
	}
	return {
		title: video.Caption,
		description: youtubeDescription(video, socialLinks, longVideo, siteUrl),
		tags: ['Poblaciones'].concat(topicNames)
	};
}
