<template>
	<div>
		<div class="md-subheading">Archivo y carátula</div>
		<p v-if="video.File && !source" class="current">
			Archivo actual: <code>{{ video.File }}</code>
			<a :href="mediaAddress(video.File, video.FileVersion)" target="_blank">Ver</a>
		</p>
		<p v-if="!video.File && !source" class="current">El video todavía no tiene archivo.</p>

		<label class="fileSelect">
			<span class="md-button md-raised md-theme-default selectButton">
				<template v-if="video.File">Reemplazar el archivo</template>
				<template v-else>Elegir el archivo</template>
			</span>
			<input type="file" accept="video/mp4,video/quicktime,video/webm,video/x-matroska,.mkv" @change="onFileSelected" />
		</label>

		<div v-if="source" class="sourceInfo">
			<div>{{ file.name }}: {{ sizeText(source.bytes) }}, {{ durationText }}, {{ source.width }} × {{ source.height }}, {{ orientationText }}.</div>
			<div v-if="!source.canEncode" class="warning">
				Este navegador no puede codificar H.264. Para convertir, use Chrome o Edge.
			</div>
			<template v-else-if="!converted">
				<md-radio v-model="profile" class="md-primary" value="720p" :disabled="isConverting">720p</md-radio>
				<md-radio v-model="profile" class="md-primary" value="1080p" :disabled="isConverting">1080p</md-radio>
				<md-button v-if="!isConverting" class="md-raised md-primary" @click="convert">Convertir</md-button>
				<md-button v-else @click="cancelConversion">Cancelar la conversión</md-button>
				<md-progress-bar v-if="isConverting" md-mode="determinate" :md-value="progress * 100"></md-progress-bar>
			</template>
		</div>

		<div v-if="converted" class="result">
			<video :src="converted.url" controls :class="{ vertical: isVertical }"></video>
			<div>Archivo a subir: {{ sizeText(converted.blob.size) }}, {{ converted.width }} × {{ converted.height }}.</div>
		</div>

		<div class="cover">
			<img v-if="coverPreview" :src="coverPreview" :class="{ vertical: isVertical }" alt="Carátula" />
			<div v-if="frames.length > 0" class="frames">
				<img v-for="(frame, index) in frames" :key="index" :src="frame" alt="" :class="{ chosen: frame === cover }"
						 @click="chooseCover(frame)" />
			</div>
			<div v-if="videoAddress" class="coverTools">
				<div class="secondField">
					<mp-simple-text label="Momento" helper="Ej.: 0:12" v-model="coverMoment" />
				</div>
				<md-button @click="takeFrameAtMoment">Tomar ese cuadro</md-button>
			</div>
			<mp-image-upload ref="imageUpload" label="O subir una imagen" :showPreview="false" @changed="chooseCover" />
		</div>
	</div>
</template>

<script>
import VideoConverter from '../../classes/VideoConverter';
import { AUDIO_BITRATE, canSkipConversion, profileFor, PROFILES, targetSize } from '../../classes/conversion';
import { extractFrames, suggestedSeconds } from '../../classes/frames';
import { formatTime, parseTime } from '../../classes/chapters';
import { formatBytes } from '../../classes/fileReading';

const SUGGESTED_FRAMES = 6;

export default {
	name: 'VideoFileSection',
	props: {
		video: { type: Object, required: true },
		types: { type: Array, required: true }
	},
	data() {
		return {
			file: null,
			source: null,
			profile: '720p',
			converter: null,
			isConverting: false,
			progress: 0,
			converted: null,
			frames: [],
			cover: null,
			coverMoment: '0:01'
		};
	},
	computed: {
		isVertical() {
			if (this.source) {
				return this.source.height > this.source.width;
			}
			return Number(this.video.IsVertical) === 1;
		},
		orientationText() {
			if (this.isVertical) {
				return 'vertical';
			}
			return 'horizontal';
		},
		durationText() {
			return formatTime(Math.round(this.source.durationSeconds));
		},
		videoAddress() {
			if (this.converted) {
				return this.converted.url;
			}
			if (this.video.File) {
				return this.mediaAddress(this.video.File, this.video.FileVersion);
			}
			return null;
		},
		coverPreview() {
			if (this.cover) {
				return this.cover;
			}
			if (this.video.Cover) {
				return this.mediaAddress(this.video.Cover, this.video.CoverVersion);
			}
			return null;
		}
	},
	watch: {
		isVertical(isVertical) {
			this.$emit('orientation-changed', isVertical);
		}
	},
	beforeDestroy() {
		this.reset();
	},
	methods: {
		reset() {
			if (this.converter) {
				this.converter.dispose();
				this.converter = null;
			}
			if (this.converted) {
				URL.revokeObjectURL(this.converted.url);
			}
			this.file = null;
			this.source = null;
			this.converted = null;
			this.isConverting = false;
			this.progress = 0;
			this.frames = [];
			this.cover = null;
		},
		mediaAddress(path, version) {
			var base = this.video.MediaUrl;
			if (base.indexOf('/') === 0) {
				base = window.host + base;
			}
			return base + '/' + path + '?v=' + version;
		},
		sizeText(bytes) {
			return formatBytes(bytes);
		},
		onFileSelected(event) {
			var loc = this;
			const file = event.target.files[0];
			event.target.value = '';
			if (!file) {
				return;
			}
			this.reset();
			this.file = file;
			this.converter = new VideoConverter();
			this.converter.probe(file).then(function (source) {
				loc.source = source;
				const type = loc.types.find(function (item) { return item.Id === loc.video.TypeId; });
				var typeProfile = '720p';
				if (type) {
					typeProfile = type.Profile;
				}
				loc.profile = profileFor(typeProfile, loc.isVertical);
				if (canSkipConversion(source, loc.profile)) {
					loc.useResult(file, source.width, source.height);
				}
			}, this.showError);
		},
		convert() {
			var loc = this;
			const settings = PROFILES[this.profile];
			const size = targetSize(this.source.width, this.source.height, settings.shortSide);
			this.isConverting = true;
			this.progress = 0;
			const options = { width: size.width, height: size.height, videoBitrate: settings.videoBitrate, audioBitrate: AUDIO_BITRATE };
			const onProgress = function (progress) {
				loc.progress = progress;
			};
			this.converter.convert(this.file, options, onProgress).then(function (buffer) {
				loc.isConverting = false;
				loc.useResult(new Blob([buffer], { type: 'video/mp4' }), size.width, size.height);
			}, function (error) {
				loc.isConverting = false;
				loc.showError(error);
			});
		},
		cancelConversion() {
			this.converter.dispose();
			this.converter = new VideoConverter();
			this.isConverting = false;
		},
		useResult(blob, width, height) {
			var loc = this;
			this.converted = { blob: blob, width: width, height: height, url: URL.createObjectURL(blob) };
			const seconds = suggestedSeconds(this.source.durationSeconds, SUGGESTED_FRAMES);
			extractFrames(this.converted.url, seconds).then(function (frames) {
				loc.frames = frames;
				loc.cover = frames[0];
			}, this.showError);
		},
		chooseCover(dataUrl) {
			this.cover = dataUrl;
		},
		takeFrameAtMoment() {
			var loc = this;
			const second = parseTime(this.coverMoment);
			if (second === null) {
				alert('Indique el momento como minutos y segundos: 0:12.');
				return;
			}
			extractFrames(this.videoAddress, [second]).then(function (frames) {
				loc.cover = frames[0];
			}, this.showError);
		},
		showError(error) {
			alert(error.message);
		},
		/** Lo que falta subir. */
		pendingUpload() {
			var videoUpload = null;
			if (this.converted) {
				videoUpload = {
					blob: this.converted.blob,
					metadata: {
						Width: this.converted.width,
						Height: this.converted.height,
						DurationSeconds: this.source.durationSeconds,
						SourceName: this.file.name
					}
				};
			}
			return { video: videoUpload, cover: this.cover };
		},
		isWaitingForConversion() {
			return this.source !== null && this.converted === null;
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.current code {
		margin: 0 8px;
	}

	.fileSelect input {
		display: none;
	}

	.selectButton {
		cursor: pointer;
		padding: 8px 16px;
		display: inline-block;
	}

	.sourceInfo, .result, .cover {
		margin-top: 12px;
	}

	.warning {
		color: #c62828;
	}

	video, .cover > img {
		max-width: 100%;
		max-height: 260px;
		display: block;
	}

	video.vertical, .cover > img.vertical {
		max-height: 360px;
	}

	.frames {
		display: flex;
		flex-wrap: wrap;
		gap: 6px;
		margin-top: 8px;

		img {
			height: 72px;
			cursor: pointer;
			border: 2px solid transparent;
		}

		img.chosen {
			border-color: #448aff;
		}
	}

	.coverTools {
		display: flex;
		align-items: center;
		gap: 8px;
	}

	.secondField {
		width: 110px;
	}
</style>
