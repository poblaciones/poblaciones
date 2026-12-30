<template>
	<div>
		<invoker ref="invoker"></invoker>
		<div class="search">
			<md-field>
				<label>Lugar</label>
				<md-input v-model="search" @keyup.enter="searchPlaces"></md-input>
			</md-field>
			<md-button class="md-raised" @click="searchPlaces">Buscar</md-button>
		</div>
		<ul v-if="places.length > 0" class="places">
			<li v-for="item in places" :key="item.Id">
				<button type="button" @click="choose(item)">{{ item.Caption }} ({{ item.Level }})</button>
			</li>
		</ul>
		<p v-if="place">Lugar elegido: {{ place.Caption }}.</p>
		<mp-select label="Tema" :list="topics" :modelKey="true" v-model="topicKey"></mp-select>
		<md-button class="md-raised md-primary" :disabled="!place || !topicKey || isReviewing" @click="review">Revisar</md-button>
		<p v-if="isReviewing" role="status">Revisando las piezas…</p>

		<div v-if="diagnosis" class="columns">
			<div class="lines">
				<p role="status">
					Oraciones: {{ summary.lines }}. Quedan mudas: {{ summary.muteLines }}.
					Piezas faltantes: {{ summary.missing }}. Piezas con observaciones: {{ summary.withProblems }}.
				</p>
				<md-button class="md-raised" @click="playAll(true)">Reproducir con voz y música</md-button>
				<md-button class="md-raised" @click="playAll(false)">Reproducir solo la voz</md-button>
				<md-button class="md-raised" @click="download">Descargar el diagnóstico</md-button>
				<p>«Archivo» reproduce la grabación tal como está guardada. «Como se mezcla» la reproduce recortada y unida, como la oye el público.</p>
				<div v-for="(line, position) in diagnosis.Lines" :key="position" class="line">
					<p>
						<strong>{{ line.Text }}</strong>
						<span class="scene">({{ line.Scene }})</span>
						<md-button class="md-dense" :disabled="!isComplete(line)" @click="playLine(position)">Como se mezcla</md-button>
					</p>
					<ul>
						<li v-for="piece in line.Pieces" :key="piece.Key">
							<md-button class="md-dense" :disabled="!audios[piece.Key]" @click="playFile(piece)">Archivo</md-button>
							«{{ piece.Text }}»
							<small v-if="piece.Modified">({{ piece.Entry.archivo }}, {{ piece.Modified }})</small>
							<span v-if="piece.problems.length > 0" class="problem">{{ piece.problems.join('; ') }}.</span>
						</li>
					</ul>
				</div>
			</div>
			<div ref="stage" class="stage"></div>
		</div>
	</div>
</template>

<script>
import { loadPlayer, musicAddress } from '@/content/classes/videography';
import { SAMPLE_RATE, analyzeSamples, problemsBeforeListening, summarize, toBase64 } from '@/studio/classes/voiceDiagnosis';

export default {
	name: 'VoiceDiagnosis',
	data() {
		return { search: '', places: [], place: null, topics: [], topicKey: null, diagnosis: null, audios: {}, isReviewing: false };
	},
	computed: {
		summary() {
			return summarize(this.diagnosis.Lines);
		}
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo temas', window.Db, window.Db.GetVideographyOverview).then(function (overview) {
			loc.topics = Object.keys(overview.Topics).map((key) => ({ Id: key, Caption: overview.Topics[key] }));
		});
	},
	beforeDestroy() {
		this.stopPlaying();
	},
	methods: {
		searchPlaces() {
			var loc = this;
			if (this.search.trim() === '') {
				return;
			}
			this.$refs.invoker.doMessage('Buscando', window.Db, window.Db.SearchVideographyPlaces, this.search).then(function (result) {
				loc.places = result.Places;
			});
		},
		choose(place) {
			this.place = place;
			this.places = [];
		},
		review() {
			var loc = this;
			this.stopPlaying();
			this.diagnosis = null;
			const args = { placeId: this.place.Id, topic: this.topicKey };
			this.$refs.invoker.doMessage('Obteniendo la videografía', window.Db, window.Db.GetVideographyDiagnosis, args).then(function (result) {
				loc.reviewPieces(result);
			});
		},
		async reviewPieces(diagnosis) {
			this.isReviewing = true;
			const audios = {};
			try {
				for (const line of diagnosis.Lines) {
					for (const piece of line.Pieces) {
						await this.reviewPiece(diagnosis, piece, audios);
					}
				}
				this.audios = audios;
				this.diagnosis = diagnosis;
			} finally {
				this.isReviewing = false;
			}
		},
		async reviewPiece(diagnosis, piece, audios) {
			let downloadedBytes = 0;
			if (piece.Entry !== null && piece.Bytes !== null) {
				// Se pide como lo pide el reproductor, con la caché del navegador.
				const response = await fetch(this.addressOf(diagnosis, piece.Entry.archivo));
				if (!response.ok) {
					throw new Error('No se pudo leer ' + piece.Entry.archivo + '.');
				}
				audios[piece.Key] = await response.arrayBuffer();
				downloadedBytes = audios[piece.Key].byteLength;
			}
			piece.problems = problemsBeforeListening(piece, downloadedBytes);
			piece.measured = null;
			if (audios[piece.Key]) {
				const decoder = new OfflineAudioContext(1, 1, SAMPLE_RATE);
				// Un archivo que no abre es parte del diagnóstico: se informa y la revisión sigue con los demás.
				await decoder.decodeAudioData(audios[piece.Key].slice(0)).then((decoded) => {
					piece.measured = analyzeSamples(decoded.getChannelData(0), SAMPLE_RATE, piece.Entry);
					piece.problems = piece.problems.concat(piece.measured.problems);
				}, (error) => {
					piece.problems.push('El navegador no puede abrir el archivo (' + error.message + ')');
				});
			}
		},
		addressOf(diagnosis, file) {
			return window.host + diagnosis.VoiceFolder + file;
		},
		isComplete(line) {
			return line.Pieces.every((piece) => Boolean(this.audios[piece.Key]));
		},
		playFile(piece) {
			this.stopPlaying();
			this.fileAudio = new Audio(URL.createObjectURL(new Blob([this.audios[piece.Key]], { type: 'audio/mpeg' })));
			this.fileAudio.play();
		},
		async playLine(position) {
			this.stopPlaying();
			const player = await loadPlayer(window.host);
			const recordings = {};
			for (const piece of this.diagnosis.Lines[position].Pieces) {
				recordings[piece.Key] = Object.assign({}, piece.Entry, { audio: this.audios[piece.Key].slice(0) });
			}
			const narration = await player.componerLocucion({ lineas: [this.diagnosis.Script.lineas[position]] }, recordings);
			this.context = new AudioContext();
			const buffer = this.context.createBuffer(1, narration.muestras.length, narration.frecuencia);
			buffer.copyToChannel(narration.muestras, 0);
			const source = this.context.createBufferSource();
			source.buffer = buffer;
			source.connect(this.context.destination);
			source.start();
		},
		async playAll(withMusic) {
			this.stopPlaying();
			const player = await loadPlayer(window.host);
			const script = this.diagnosis.Script;
			let narration;
			if (this.diagnosis.IndexVersion) {
				const folder = this.addressOf(this.diagnosis, '');
				narration = await player.cargarLocucion(script, folder, this.diagnosis.IndexVersion);
			}
			let music;
			if (withMusic) {
				music = musicAddress(script.estilo.musica, window.host);
			}
			this.player = player;
			player.montar(this.$refs.stage, script, { musica: music, locucion: narration, comenzar: true, sonido: true });
		},
		stopPlaying() {
			if (this.player) {
				this.player.desmontar(this.$refs.stage);
			}
			if (this.fileAudio) {
				this.fileAudio.pause();
			}
			if (this.context) {
				this.context.close();
				this.context = null;
			}
		},
		download() {
			const lines = this.diagnosis.Lines.map((line) => ({
				text: line.Text,
				scene: line.Scene,
				pieces: line.Pieces.map((piece) => {
					let audio = null;
					if (this.audios[piece.Key]) {
						audio = toBase64(this.audios[piece.Key]);
					}
					return Object.assign({}, piece, { audioBase64: audio });
				})
			}));
			const report = {
				generated: new Date().toISOString(),
				browser: navigator.userAgent,
				place: this.place,
				topic: this.topicKey,
				indexVersion: this.diagnosis.IndexVersion,
				lines: lines,
				script: this.diagnosis.Script
			};
			const link = document.createElement('a');
			link.href = URL.createObjectURL(new Blob([JSON.stringify(report)], { type: 'application/json' }));
			link.download = 'diagnostico_voz_' + this.place.Id + '_' + this.topicKey + '.json';
			link.click();
			URL.revokeObjectURL(link.href);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.search {
		display: flex;
		align-items: center;
		gap: 12px;
		max-width: 500px;
	}

	.places button {
		border: 0;
		background: none;
		padding: 2px 0;
		cursor: pointer;
		color: #05607d;
		text-align: left;
	}

	.columns {
		display: flex;
		flex-wrap: wrap;
		gap: 32px;
		align-items: flex-start;
	}

	.lines {
		flex: 1;
		min-width: 320px;
	}

	.line {
		border-top: 1px solid #d5dce0;
		padding: 4px 0;
	}

	.scene {
		color: #5f6b73;
	}

	.problem {
		color: #9a5b00;
	}

	.stage {
		width: 340px;
		position: sticky;
		top: 16px;
	}
</style>
