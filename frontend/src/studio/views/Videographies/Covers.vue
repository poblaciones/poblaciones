<template>
	<div>
		<div class="md-subheading">Carátulas</div>
		<p>
			Son las imágenes que muestra el sitio en lugar de cada videografía. Se dibujan en este navegador:
			la solapa debe permanecer abierta hasta que termine.
		</p>
		<md-button class="md-raised" :disabled="disabled || isRunning" @click="generate">Generar las que faltan</md-button>
		<md-button class="md-raised" :disabled="disabled || isRunning" @click="redo">Rehacer todas</md-button>
		<p v-if="status" role="status">{{ status }}</p>
	</div>
</template>

<script>
import { loadPlayer } from '@/content/classes/videography';
import { createCoverPhotographer } from '@/studio/classes/coverPhotographer';
import { generateCovers } from '@/studio/classes/coverGeneration';

export default {
	name: 'Covers',
	props: {
		disabled: { type: Boolean, default: false }
	},
	data() {
		return { status: '', isRunning: false };
	},
	beforeDestroy() {
		this.isClosed = true;
	},
	methods: {
		async generate() {
			this.isRunning = true;
			this.status = 'Buscando carátulas pendientes…';
			let photographer = null;
			try {
				const player = await loadPlayer(window.host);
				photographer = await createCoverPhotographer(player);
				const result = await generateCovers(window.Db, photographer,
					(progress) => {
						this.status = 'Videografías revisadas: ' + progress.reviewed + ' de ' + progress.total +
							'. Carátulas generadas: ' + progress.generated + '.';
					},
					() => this.isClosed);
				this.status = 'Carátulas al día. Generadas: ' + result.generated + '.';
			} finally {
				this.isRunning = false;
				if (photographer !== null) {
					photographer.close();
				}
			}
		},
		async redo() {
			if (window.confirm('¿Descartar las carátulas guardadas y generarlas de nuevo?')) {
				await window.Db.ClearVideographyCovers();
				await this.generate();
			}
		}
	}
};
</script>
