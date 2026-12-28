<template>
	<article class="ct-slide" :style="backgroundStyle" :aria-label="(position + 1) + ' de ' + total">
		<div class="ct-slide-text">
			<p v-if="isQuestion" class="ct-slide-question">
				¿Quiere conocer sobre
				<select aria-label="Tema" :value="slide.Id" @change="$emit('change-topic', Number($event.target.value))">
					<option v-for="topic in topicOptions" :key="topic.Id" :value="topic.Id">{{ topic.Caption }}</option>
				</select>
				en
				<select v-model="regionId" aria-label="Lugar">
					<option :value="null">todo el país</option>
					<option v-for="row in rows" :key="row.Id" :value="row.Id">{{ row.Caption }}</option>
				</select>?
			</p>
			<p v-else class="ct-slide-phrase">
				<span v-if="slide.Parts[0]">{{ slide.Parts[0] }}</span>
				<strong v-if="slide.Parts[1]" :style="figureStyle">{{ slide.Parts[1] }}</strong>
				<span v-if="slide.Parts[2]">{{ slide.Parts[2] }}</span>
			</p>
			<p v-if="isQuestion" class="ct-slide-value">
				<strong :style="figureStyle">{{ regionValue }}</strong>
				<span>{{ slide.Edition }}</span>
			</p>
			<p v-if="slide.Detail" class="ct-slide-detail">{{ slide.Detail }}</p>
			<div class="ct-actions">
				<router-link v-if="path" class="ct-button" :to="path">Ver la síntesis completa</router-link>
				<a v-if="slide.MapUrl" class="ct-button ct-light" :href="slide.MapUrl">Abrir en el mapa</a>
			</div>
			<p v-if="slide.Source" class="ct-slide-source">Fuente: {{ slide.Source }}.</p>
		</div>
		<div class="ct-slide-drawing">
			<SlideDrawing :slide="slide" :palette="palette" :selected-id="regionId" />
		</div>
	</article>
</template>

<script>
import { paletteOf } from '../../classes/palette';
import { formatNumber } from '../../classes/formats';
import SlideDrawing from './SlideDrawing.vue';

export default {
	name: 'SlidePanel',
	components: { SlideDrawing },
	props: {
		slide: { type: Object, required: true },
		// Los temas entre los que elegir en una pregunta.
		topics: { type: Array, required: true },
		position: { type: Number, required: true },
		total: { type: Number, required: true }
	},
	data() {
		return { regionId: null };
	},
	computed: {
		isQuestion() {
			return this.slide.Type === 'question';
		},
		palette() {
			let name = 'pizarra';
			if (this.slide.Card && this.slide.Card.Topic) {
				name = this.slide.Card.Topic.Palette;
			}
			return paletteOf(name);
		},
		backgroundStyle() {
			return { background: this.palette.fondo };
		},
		figureStyle() {
			return { color: this.palette.oscuro };
		},
		topicOptions() {
			const isListed = this.topics.some((topic) => topic.Id === this.slide.Id);
			if (isListed || !this.isQuestion) {
				return this.topics;
			}
			return [{ Id: this.slide.Id, Caption: this.slide.Text }, ...this.topics];
		},
		rows() {
			if (!this.isQuestion) {
				return [];
			}
			return [...this.slide.Drawing.Rows].sort((first, second) => first.Caption.localeCompare(second.Caption, 'es'));
		},
		regionValue() {
			let value = this.slide.Drawing.Total;
			if (this.regionId !== null) {
				value = this.slide.Drawing.Rows.find((row) => row.Id === this.regionId).Value;
			}
			if (value === null) {
				return 'Sin datos';
			}
			const number = formatNumber(value, this.slide.Drawing.Decimals || 1);
			if (this.slide.Drawing.Scale === 100) {
				return number + ' %';
			}
			return number + ' cada ' + formatNumber(this.slide.Drawing.Scale);
		},
		path() {
			if (this.slide.WorkId !== null) {
				return '/cartografia/' + this.slide.WorkId;
			}
			if (this.slide.BoundaryId !== null) {
				return '/delimitacion/' + this.slide.BoundaryId;
			}
			return null;
		}
	}
};
</script>
