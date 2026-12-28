<template>
	<article class="ct-comparison" :class="{ 'ct-wide': isComposition }" :data-zone="measure.Key" :style="cardStyle">
		<h3>{{ measure.Caption }}, {{ measure.Edition }}</h3>
		<p v-if="headline" class="ct-figure"><strong>{{ headline.value }}</strong> {{ headline.text }}</p>
		<ul v-if="isComposition" class="ct-keys">
			<li v-for="(category, index) in measure.Categories" :key="index"><i :style="{ background: colors[index % colors.length] }"></i>{{ category }}</li>
		</ul>
		<ul class="ct-comparison-rows">
			<li v-for="row in chainRows" :key="row.Id" :class="{ 'ct-selected': row.IsSelected }">
				<span v-if="row.IsSelected">{{ row.Caption }}</span>
				<button v-else type="button" @click="choose(row, $event)">{{ row.Caption }}</button>
				<template v-if="isComposition">
					<div class="ct-stack"><i v-for="(part, index) in parts(row)" :key="index" :style="part.style" :title="part.title">{{ part.label }}</i></div>
				</template>
				<template v-else>
					<div class="ct-bar"><b :style="barStyle(row)"></b></div>
					<em>{{ write(row) }}</em>
				</template>
			</li>
		</ul>
		<ul v-if="interiorRows.length > 0" class="ct-comparison-rows ct-interiors">
			<li v-for="row in visibleInteriors" :key="row.Id">
				<button type="button" @click="choose(row, $event)">{{ row.Caption }}</button>
				<template v-if="isComposition">
					<div class="ct-stack"><i v-for="(part, index) in parts(row)" :key="index" :style="part.style" :title="part.title">{{ part.label }}</i></div>
				</template>
				<template v-else>
					<div class="ct-bar"><b :style="barStyle(row)"></b></div>
					<em>{{ write(row) }}</em>
				</template>
			</li>
		</ul>
		<button v-if="!isExpanded && interiorRows.length > shownInteriors" type="button" class="ct-link-button" @click="isExpanded = true">
			Ver los {{ interiorRows.length }}
		</button>
		<p v-if="missingText" class="ct-soft">{{ missingText }}</p>
	</article>
</template>

<script>
import { paletteOf } from '../classes/palette';
import { formatNumber, formatPercent, formatShare } from '../classes/formats';

const SHOWN_INTERIORS = 8;

export default {
	name: 'ComparisonCard',
	props: {
		measure: { type: Object, required: true },
		edition: { type: String, required: true }
	},
	data() {
		return { isExpanded: false, shownInteriors: SHOWN_INTERIORS };
	},
	computed: {
		isComposition() {
			return this.measure.Chart === 'B';
		},
		palette() {
			return paletteOf(this.measure.Palette);
		},
		colors() {
			return [this.palette.fondo, this.palette.claro, this.palette.medio, this.palette.oscuro, '#dfe6e9'];
		},
		cardStyle() {
			if (this.isComposition) {
				return null;
			}
			return { background: this.palette.fondo };
		},
		selected() {
			return this.measure.Chain.find((row) => row.IsSelected) || null;
		},
		headline() {
			if (this.isComposition || !this.selected) {
				return null;
			}
			const [value, total] = this.selected.Values[0];
			if (this.measure.Kind === 'R') {
				return { value: formatNumber(total), text: 'en total. Las barras indican ' + this.measure.Unit };
			}
			if (this.measure.Kind === 'P') {
				return {
					value: formatShare(value, total),
					text: formatNumber(value) + ' de ' + formatNumber(total) + ' ' + this.measure.Unit
				};
			}
			return { value: formatNumber(value), text: this.measure.Unit };
		},
		chainRows() {
			return this.measure.Chain;
		},
		interiorRows() {
			const rows = this.measure.Interiors.slice();
			if (this.isComposition) {
				rows.sort((a, b) => b.Population - a.Population);
			} else {
				rows.sort((a, b) => this.numberOf(b) - this.numberOf(a));
			}
			return rows;
		},
		visibleInteriors() {
			if (this.isExpanded) {
				return this.interiorRows;
			}
			return this.interiorRows.slice(0, SHOWN_INTERIORS);
		},
		maximum() {
			return Math.max(...this.chainRows.concat(this.interiorRows).map((row) => this.numberOf(row)), 0);
		},
		missingText() {
			const missing = this.measure.Missing;
			if (missing.length === 0) {
				return '';
			}
			if (missing.length > 3) {
				return 'Sin datos de ' + this.measure.Edition + ' en ' + missing.length + ' lugares';
			}
			return 'Sin datos de ' + this.measure.Edition + ': ' + missing.join(', ');
		}
	},
	methods: {
		numberOf(row) {
			const [value, total] = row.Values[0];
			if (this.measure.Kind === 'P') {
				if (total > 0) {
					return value / total * 100;
				}
				return 0;
			}
			if (this.measure.Kind === 'R') {
				return value / total;
			}
			return value;
		},
		write(row) {
			if (this.measure.Kind === 'P') {
				return formatPercent(this.numberOf(row));
			}
			return formatNumber(this.numberOf(row));
		},
		barStyle(row) {
			let color = this.palette.medio;
			if (row.IsSelected) {
				color = this.palette.oscuro;
			}
			let width = 0;
			if (this.maximum > 0) {
				width = this.numberOf(row) / this.maximum * 100;
			}
			return { width: width + '%', background: color };
		},
		parts(row) {
			return row.Values.map(([value, total], index) => {
				let share = 0;
				if (total > 0) {
					share = value / total * 100;
				}
				let label = '';
				if (share > 9) {
					label = Math.round(share) + ' %';
				}
				let textColor = '#17323b';
				if (index === 3) {
					textColor = '#ffffff';
				}
				return {
					style: { flexGrow: share, background: this.colors[index % this.colors.length], color: textColor },
					title: this.measure.Categories[index] + ': ' + formatPercent(share),
					label: label
				};
			});
		},
		choose(row, event) {
			this.$emit('choose', { id: row.Id, zone: this.measure.Key, row: event.target.closest('li') });
		}
	}
};
</script>
