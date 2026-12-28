<template>
	<div ref="stage" class="stylePreview"></div>
</template>

<script>
import { loadPlayer } from '@/content/classes/videography';
import { sampleOfStyle } from '@/studio/classes/videographySample';

export default {
	name: 'StylePreview',
	props: {
		kind: { type: String, required: true },
		styleKey: { type: String, required: true }
	},
	mounted() {
		loadPlayer(window.host).then((player) => {
			// La solapa pudo cerrarse mientras se cargaba el reproductor.
			if (!this.isClosed) {
				this.player = player;
				const sample = sampleOfStyle(this.kind, this.styleKey);
				player.dibujarCuadro(this.$refs.stage, sample.script, sample.frame);
			}
		});
	},
	beforeDestroy() {
		this.isClosed = true;
		if (this.player) {
			this.player.desmontar(this.$refs.stage);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.stylePreview {
		width: 150px;
		min-height: 266px;
	}
</style>
