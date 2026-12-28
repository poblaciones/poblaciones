/** Reglas de la conversión de video en el navegador. La conversión masiva la hace prepare_videos.py. */

export const PROFILES = {
	'720p': { shortSide: 720, videoBitrate: 500000 },
	'1080p': { shortSide: 1080, videoBitrate: 1000000 }
};
export const AUDIO_BITRATE = 64000;

export function profileFor(typeProfile, isVertical) {
	if (isVertical) {
		return '720p';
	}
	if (PROFILES[typeProfile]) {
		return typeProfile;
	}
	return '720p';
}

function toEven(value) {
	return Math.round(value / 2) * 2;
}

/** Medidas de salida: se reduce el lado menor hasta el del perfil, sin ampliar nunca. */
export function targetSize(width, height, shortSide) {
	const scale = Math.min(1, shortSide / Math.min(width, height));
	return { width: toEven(width * scale), height: toEven(height * scale) };
}

export function expectedBytes(durationSeconds, videoBitrate) {
	return Math.round(durationSeconds * (videoBitrate + AUDIO_BITRATE) / 8);
}

/** Un MP4 con H.264 que ya pesa menos que el resultado esperado se sube tal cual. */
export function canSkipConversion(source, profile) {
	const settings = PROFILES[profile];
	return source.isMp4 && source.codec === 'avc'
		&& Math.min(source.width, source.height) <= settings.shortSide
		&& source.bytes <= expectedBytes(source.durationSeconds, settings.videoBitrate);
}
