<template>
	<div>
		<div class="md-subheading">Carátulas</div>
		<p>
			Son las imágenes que muestra el sitio en lugar de cada videografía. Se dibujan en este navegador:
			la solapa debe permanecer abierta hasta que termine.
		</p>
		<md-button class="md-raised" :disabled="disabled || isRunning" @click="generate">Generar las que faltan</md-button>
		<md-button class="md-raised" :disabled="disabled || isRunning" @click="redo">Rehacer todas</md-button>
		<md-button class="md-raised" :disabled="disabled || isRunning || isListing" @click="showStored">Ver las guardadas</md-button>
		<p v-if="status" role="status">{{ status }}</p>

		<p v-if="isListing" role="status">Buscando carátulas guardadas…</p>
		<p v-else-if="hasListed && stored.length === 0">No hay carátulas guardadas.</p>
		<ul v-if="stored.length > 0" class="covers">
			<li v-for="cover in stored" :key="cover.Id">
				<a :href="placeAddress(cover)" target="_blank" rel="noopener">
					<img :src="cover.Image" :alt="'Carátula de ' + cover.Place">
					<strong>{{ cover.Place }}</strong>
				</a>
				<span>{{ cover.Context }}</span>
				<span>{{ cover.Title }}</span>
			</li>
		</ul>
		<md-button v-if="hasMore" class="md-raised" :disabled="isListing" @click="showMore">Ver más</md-button>
	</div>
</template>

<script>
import { loadPlayer } from '@/content/classes/videography';
import { createCoverPhotographer } from '@/studio/classes/coverPhotographer';
import { findStoredCovers, generateCovers } from '@/studio/classes/coverGeneration';

const COVERS_PER_PAGE = 24;

export default {
	name: 'Covers',
	props: {
		disabled: { type: Boolean, default: false }
	},
	data() {
		return { status: '', isRunning: false, stored: [], storedAfter: 0, hasMore: false, hasListed: false, isListing: false };
	},
	beforeDestroy() {
		this.isClosed = true;
	},
	methods: {
		showStored() {
			this.forgetStored();
			return this.showMore();
		},
		async showMore() {
			this.isListing = true;
			try {
				const found = await findStoredCovers(window.Db, this.storedAfter, COVERS_PER_PAGE);
				this.stored = this.stored.concat(found.covers);
				this.storedAfter = found.after;
				this.hasMore = !found.isDone;
				this.hasListed = true;
			} finally {
				this.isListing = false;
			}
		},
		forgetStored() {
			this.stored = [];
			this.storedAfter = 0;
			this.hasMore = false;
			this.hasListed = false;
		},
		placeAddress(cover) {
			return window.host + '/content/lugar/' + cover.PlaceId;
		},
		async generate() {
			this.forgetStored();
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

<style rel="stylesheet/scss" lang="scss" scoped>
	.covers {
		display: flex;
		flex-wrap: wrap;
		gap: 16px;
		padding: 0;
		list-style: none;
	}
	.covers li {
		display: flex;
		flex-direction: column;
		width: 135px;
	}
	.covers img {
		display: block;
		width: 135px;
		height: 240px;
		border-radius: 8px;
	}
</style>
