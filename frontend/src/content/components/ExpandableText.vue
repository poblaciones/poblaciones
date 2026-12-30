<template>
	<div>
		<div ref="content" :class="{ 'ct-clamped': !isExpanded }">
			<slot></slot>
		</div>
		<button v-if="isOverflowing" type="button" class="ct-link-button ct-expand-text" :aria-expanded="String(isExpanded)"
			@click="isExpanded = !isExpanded">{{ buttonCaption }}</button>
	</div>
</template>

<script>
/** Muestra los primeros renglones de un texto largo y despliega el resto a pedido. */
export default {
	name: 'ExpandableText',
	data() {
		return { isExpanded: false, isOverflowing: false };
	},
	computed: {
		buttonCaption() {
			if (this.isExpanded) {
				return 'Ver menos';
			}
			return 'Ver más';
		}
	},
	mounted() {
		// El alto cambia con el ancho disponible y al cargar la tipografía.
		this.sizeObserver = new ResizeObserver(() => this.measure());
		this.sizeObserver.observe(this.$refs.content);
	},
	updated() {
		this.measure();
	},
	beforeDestroy() {
		this.sizeObserver.disconnect();
	},
	methods: {
		measure() {
			const content = this.$refs.content;
			// Desplegado no hay desborde que medir: se conserva el botón para volver a plegar.
			if (!this.isExpanded) {
				this.isOverflowing = content.scrollHeight > content.clientHeight + 1;
			}
		}
	}
};
</script>
