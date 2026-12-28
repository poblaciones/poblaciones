<template>
	<div>
		<div ref="content">
			<slot :visible="visibleItems"></slot>
		</div>
		<div v-if="visibleCount < items.length" class="ct-more">
			<button type="button" class="ct-button ct-light" @click="showMore">Ver más</button>
			<span class="ct-soft">{{ visibleCount }} de {{ items.length }}</span>
		</div>
	</div>
</template>

<script>
const ANIMATION = { duration: 400, easing: 'ease' };

/** Muestra el comienzo de una lista larga y despliega el resto a pedido. */
export default {
	name: 'ShowMore',
	props: {
		items: { type: Array, required: true },
		// Conviene subirlo cuando la lista es lo último de la página.
		initial: { type: Number, default: 10 },
		// Cuántos agrega cada pedido; 0 agrega todos.
		step: { type: Number, default: 0 }
	},
	data() {
		return { requestedCount: this.initial };
	},
	computed: {
		visibleCount() {
			return Math.min(this.requestedCount, this.items.length);
		},
		visibleItems() {
			return this.items.slice(0, this.visibleCount);
		}
	},
	methods: {
		showMore() {
			const content = this.$refs.content;
			const previousHeight = content.offsetHeight;
			if (this.step > 0) {
				this.requestedCount += this.step;
			} else {
				this.requestedCount = this.items.length;
			}
			this.$nextTick(() => this.grow(content, previousHeight));
		},
		grow(content, previousHeight) {
			if (!window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
				content.animate([
					{ height: previousHeight + 'px', overflow: 'hidden' },
					{ height: content.offsetHeight + 'px', overflow: 'hidden' }
				], ANIMATION);
			}
		}
	}
};
</script>
