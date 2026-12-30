<template>
	<div>
		<div class="md-subheading">Capítulos</div>
		<div v-for="(row, index) in rows" :key="row.key" class="chapterRow">
			<div class="timeField">
				<mp-simple-text label="Tiempo" v-model="row.time" />
			</div>
			<div class="titleField">
				<mp-simple-text label="Título" :maxlength="120" v-model="row.caption" />
			</div>
			<md-button class="md-icon-button" title="Quitar" @click="remove(index)">
				<md-icon>close</md-icon>
			</md-button>
		</div>
		<md-button @click="add">
			<md-icon>add_circle_outline</md-icon>
			Agregar capítulo
		</md-button>
		<div v-for="problem in problems" :key="problem" class="warning">{{ problem }}</div>
	</div>
</template>

<script>
import { formatTime, parseTime, sortChapters, youtubeChapterProblems } from '../../classes/chapters';

export default {
	name: 'ChapterEditor',
	props: {
		chapters: { type: Array, required: true },
		durationSeconds: { type: Number, default: 0 }
	},
	data() {
		return {
			rows: [],
			nextKey: 0
		};
	},
	computed: {
		problems() {
			return youtubeChapterProblems(this.validChapters(), this.durationSeconds);
		}
	},
	created() {
		this.load();
	},
	methods: {
		load() {
			this.rows = [];
			for (const chapter of this.chapters) {
				this.addRow(formatTime(Number(chapter.Second)), chapter.Caption);
			}
		},
		addRow(time, caption) {
			this.rows.push({ key: this.nextKey, time: time, caption: caption });
			this.nextKey++;
		},
		add() {
			this.addRow('', '');
		},
		remove(index) {
			this.rows.splice(index, 1);
		},
		validChapters() {
			const chapters = [];
			for (const row of this.rows) {
				const second = parseTime(row.time);
				if (second !== null && row.caption.trim() !== '') {
					chapters.push({ Second: second, Caption: row.caption.trim() });
				}
			}
			return sortChapters(chapters);
		},
		/** Fila con título pero sin un tiempo válido, o al revés. */
		hasIncompleteRows() {
			return this.rows.some(function (row) {
				const hasCaption = row.caption.trim() !== '';
				const hasTime = parseTime(row.time) !== null;
				const isEmpty = !hasCaption && row.time.trim() === '';
				return !isEmpty && !(hasCaption && hasTime);
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.chapterRow {
		display: flex;
		align-items: center;
		gap: 12px;
	}

	.timeField {
		width: 90px;
	}

	.titleField {
		flex: 1;
	}

	.warning {
		color: #b26a00;
	}
</style>
