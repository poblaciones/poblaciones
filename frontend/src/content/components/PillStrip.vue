<template>
	<div class="ct-strip" :class="{ 'ct-more-before': hasBefore, 'ct-more-after': hasAfter }">
		<button v-if="hasBefore" type="button" class="ct-arrow ct-strip-before" aria-label="Anteriores" @click="move(-1)">‹</button>
		<nav ref="rail" class="ct-strip-rail" :aria-label="label" @scroll.passive="measure">
			<button v-for="option in options" :key="option.value" type="button" class="ct-pill" :disabled="option.disabled"
				:class="{ 'ct-current': option.value === value }" :aria-pressed="String(option.value === value)"
				@click="$emit('choose', option.value)">{{ option.caption }}</button>
		</nav>
		<button v-if="hasAfter" type="button" class="ct-arrow ct-strip-after" aria-label="Siguientes" @click="move(1)">›</button>
	</div>
</template>

<script>
import { scrollToShow, hiddenSides } from '../classes/strip';

/** Opciones en un solo renglón. Las que no entran se alcanzan desplazándolo; la elegida queda siempre a la vista. */
export default {
	name: 'PillStrip',
	props: {
		// { value, caption, disabled }
		options: { type: Array, required: true },
		value: { required: true },
		label: { type: String, required: true }
	},
	data() {
		return { hasBefore: false, hasAfter: false };
	},
	watch: {
		value() {
			this.$nextTick(this.showCurrent);
		}
	},
	mounted() {
		// El ancho disponible cambia al girar el teléfono y al cargar la tipografía.
		this.sizeObserver = new ResizeObserver(this.showCurrent);
		this.sizeObserver.observe(this.$refs.rail);
	},
	beforeDestroy() {
		this.sizeObserver.disconnect();
	},
	methods: {
		measure() {
			const sides = hiddenSides(this.$refs.rail);
			this.hasBefore = sides.before;
			this.hasAfter = sides.after;
		},
		showCurrent() {
			const rail = this.$refs.rail;
			const current = rail.querySelector('.ct-current');
			if (current) {
				rail.scrollLeft = scrollToShow(rail, { left: current.offsetLeft - rail.offsetLeft, width: current.offsetWidth });
			}
			this.measure();
		},
		move(direction) {
			const rail = this.$refs.rail;
			rail.scrollBy({ left: direction * rail.clientWidth * 0.8, behavior: 'smooth' });
		}
	}
};
</script>
