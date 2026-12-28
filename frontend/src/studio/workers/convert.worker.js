import { ALL_FORMATS, BlobSource, BufferTarget, canEncodeAudio, canEncodeVideo, Conversion, Input, Mp4InputFormat,
	Mp4OutputFormat, Output } from 'mediabunny';
import { registerAacEncoder } from '@mediabunny/aac-encoder';

let currentConversion = null;

function openInput(file) {
	return new Input({ source: new BlobSource(file), formats: ALL_FORMATS });
}

async function probe(file) {
	const input = openInput(file);
	const track = await input.getPrimaryVideoTrack();
	if (track === null) {
		throw new Error('El archivo no contiene video.');
	}
	const format = await input.getFormat();
	return {
		width: await track.getDisplayWidth(),
		height: await track.getDisplayHeight(),
		codec: await track.getCodec(),
		durationSeconds: await input.computeDuration(),
		isMp4: format instanceof Mp4InputFormat,
		bytes: file.size,
		canEncode: await canEncodeVideo('avc')
	};
}

async function convert(file, settings) {
	if (!(await canEncodeAudio('aac'))) {
		registerAacEncoder();
	}
	const output = new Output({ format: new Mp4OutputFormat({ fastStart: 'in-memory' }), target: new BufferTarget() });
	currentConversion = await Conversion.init({
		input: openInput(file),
		output: output,
		video: {
			width: settings.width,
			height: settings.height,
			fit: 'contain',
			codec: 'avc',
			bitrate: settings.videoBitrate,
			keyFrameInterval: 2,
			forceTranscode: true
		},
		audio: { codec: 'aac', bitrate: settings.audioBitrate, numberOfChannels: 1 }
	});
	if (!currentConversion.isValid) {
		throw new Error('El navegador no puede convertir este archivo.');
	}
	currentConversion.onProgress = function (progress) {
		self.postMessage({ progress: progress });
	};
	await currentConversion.execute();
	currentConversion = null;
	return output.target.buffer;
}

self.onmessage = function (event) {
	const message = event.data;
	if (message.command === 'cancel') {
		if (currentConversion !== null) {
			currentConversion.cancel();
		}
		return;
	}
	let task;
	if (message.command === 'probe') {
		task = probe(message.file);
	} else {
		task = convert(message.file, message.settings);
	}
	task.then(function (result) {
		self.postMessage({ result: result });
	}, function (error) {
		self.postMessage({ error: error.message });
	});
};
