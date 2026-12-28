<template>
	<div class="ct-loading" role="status">
		<span v-for="dot in dots" :key="dot.key" class="ct-loading-dot" :style="dot.style" aria-hidden="true"></span>
		<span class="ct-screen-reader">Cargando…</span>
	</div>
</template>

<script>
// Las columnas coinciden con las de «.ct-loading» en site.css.
const COLUMNS = 12;
const ROWS = 5;
const DELAY_SECONDS = 0.09;

export default {
	name: 'DataLoading',
	computed: {
		dots() {
			const dots = [];
			for (let row = 0; row < ROWS; row++) {
				for (let column = 0; column < COLUMNS; column++) {
					// El retraso crece en diagonal: los puntos se encienden como una ola.
					const delay = (row + column) * DELAY_SECONDS;
					dots.push({ key: row + '-' + column, style: { animationDelay: delay + 's' } });
				}
			}
			return dots;
		}
	}
};
</script>
