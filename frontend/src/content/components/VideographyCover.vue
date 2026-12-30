<template>
	<div class="ct-videography-cover">
		<img v-if="image" :src="image" alt="">
		<div v-else ref="stage"></div>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { loadCoverImage, loadPlayer } from '../classes/videography';

// Se muestra un poco antes de entrar en pantalla.
const MARGIN = '200px';

export default {
	name: 'VideographyCover',
	props: {
		videography: { type: Object, required: true }
	},
	data() {
		return { image: null };
	},
	mounted() {
		this.isVisible = false;
		// Los datos para dibujarla. Las que tienen imagen generada llegan sin ellos.
		this.drawing = null;
		if (!this.videography.HasImage) {
			this.drawing = this.videography;
		}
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
		if (this.drawing !== null) {
			this.update();
		}
	},
	methods: {
		update() {
			if (this.drawing !== null) {
				this.draw();
			} else if (this.isVisible && this.image === null) {
				this.showImage();
			}
		},
		showImage() {
			loadCoverImage(this.videography.Hash).then((image) => {
				if (image !== null) {
					this.image = image;
				} else {
					this.requestDrawing();
				}
			});
		},
		/** La imagen anunciada ya no está en el servidor: se piden los datos para dibujarla. */
		requestDrawing() {
			Api.getVideographyDrawing(this.videography.PlaceId, this.videography.Topic).then((result) => {
				if (result.Covers.length > 0) {
					this.drawing = result.Covers[0];
					if (this.isVisible) {
						this.draw();
					}
				}
			});
		},
		draw() {
			const stage = this.$refs.stage;
			loadPlayer().then((player) => {
				// Mientras cargaba el reproductor pudo haber salido de la pantalla.
				if (this.isVisible) {
					player.dibujarPortada(stage, this.drawing);
				} else {
					player.desmontar(stage);
				}
			});
		}
	}
};
</script>
