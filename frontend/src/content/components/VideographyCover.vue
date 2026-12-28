<template>
	<div class="ct-videography-cover">
		<div ref="stage"></div>
	</div>
</template>

<script>
import { loadPlayer } from '../classes/videography';

// Se dibuja un poco antes de entrar en pantalla.
const MARGIN = '200px';

export default {
	name: 'VideographyCover',
	props: {
		videography: { type: Object, required: true }
	},
	mounted() {
		this.isVisible = false;
		this.observer = new IntersectionObserver((entries) => {
			const isVisible = entries[entries.length - 1].isIntersecting;
			if (isVisible !== this.isVisible) {
				this.isVisible = isVisible;
				this.update();
			}
		}, { rootMargin: MARGIN });
		this.observer.observe(this.$el);
	},
	beforeDestroy() {
		this.observer.disconnect();
		this.isVisible = false;
		this.update();
	},
	methods: {
		update() {
			const stage = this.$refs.stage;
			loadPlayer().then((player) => {
				// Mientras cargaba el reproductor pudo haber salido de la pantalla.
				if (this.isVisible) {
					player.dibujarPortada(stage, this.videography);
				} else {
					player.desmontar(stage);
				}
			});
		}
	}
};
</script>
