<template>
	<div>
		<div v-for="(row, index) in rows()" :key="index" class="mp-btn-group" :style="rowStyle(index)">
			<button v-for="pattern in row" :key="pattern.Key" type="button"
							@click="$emit('change', pattern.Key)" class="mp-btn" :class="isActive(pattern.Key)" :aria-pressed="$ariaPressed(isPressed(pattern.Key))">
				{{ pattern.Caption }}
			</button>
		</div>
	</div>
</template>

<script>
// Botonera de selección de trama, extraída de metricCustomize.vue para
// reutilizarla también en boundaryCustomize.vue (con una lista de patrones
// distinta y más corta). El activo se resuelve igual que
// ActiveMetric.getValidPatterns/metricCustomize.vue: customPattern manda si
// no es '', si no se usa defaultPattern.
const FIRST_ROW_SIZE = 4;

export default {
	name: 'patternButtons',
	props: [
		'patterns',
		'customPattern',
		'defaultPattern',
	],
	methods: {
		// La primera fila lleva las cuatro primeras tramas; cada trama con LineBreak abre una fila nueva.
		rows() {
			var ret = [[]];
			for (var n = 0; n < this.patterns.length; n++) {
				var pattern = this.patterns[n];
				var current = ret[ret.length - 1];
				if (n === FIRST_ROW_SIZE || pattern.LineBreak) {
					if (current.length > 0) {
						ret.push([]);
					}
				}
				ret[ret.length - 1].push(pattern);
			}
			return ret;
		},
		rowStyle(index) {
			if (index === 0) {
				return '';
			}
			return 'margin-top: 5px';
		},
		isPressed(key) {
			return key === this.customPattern ||
				(this.customPattern === '' && key === this.defaultPattern);
		},
		isActive(key) {
			if (this.isPressed(key)) {
				return ' is-selected';
			}
			return '';
		},
	},
};
</script>
