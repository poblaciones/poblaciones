<template>
	<md-dialog class="sourceSearchDialog" :md-active.sync="isActive">
		<md-dialog-title>Agregar cartografía o delimitación</md-dialog-title>
		<md-dialog-content>
			<div class="searchRow">
				<div class="searchField">
					<mp-simple-text ref="inputText" label="Buscar por nombre" v-model="text" @enter="search" />
				</div>
				<md-button class="md-raised md-primary" @click="search">Buscar</md-button>
			</div>
			<div class="resultsBox">
				<p v-if="results === null" class="emptyResults">Escribir al menos tres letras y presionar Buscar.</p>
				<p v-else-if="results.length === 0" class="emptyResults">No hay coincidencias.</p>
				<ul v-else class="results">
					<li v-for="result in results" :key="sourceKey(result)">
						<button type="button" @click="choose(result)">{{ sourceLabel(result) }}</button>
					</li>
				</ul>
			</div>
		</md-dialog-content>
		<md-dialog-actions>
			<md-button @click="isActive = false">Cerrar</md-button>
		</md-dialog-actions>
	</md-dialog>
</template>

<script>
import { normalizeSource, sourceKey, sourceLabel } from '../classes/sources';

const MINIMUM_LETTERS = 3;

export default {
	name: 'SourceSearchPopup',
	data() {
		return {
			isActive: false,
			text: '',
			results: null
		};
	},
	methods: {
		sourceKey,
		sourceLabel,
		show() {
			this.text = '';
			this.results = null;
			this.isActive = true;
		},
		search() {
			var loc = this;
			if (this.text.trim().length < MINIMUM_LETTERS) {
				alert('Indique al menos tres letras.');
				return;
			}
			window.Db.SearchSources(this.text).then(function (results) {
				loc.results = results.map(normalizeSource);
			});
		},
		choose(result) {
			this.isActive = false;
			this.$emit('chosen', result);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.searchRow {
		display: flex;
		align-items: center;
		gap: 12px;
	}

	.searchField {
		flex: 1;
	}

	// Alto fijo para siete filas: la ventana no cambia de tamaño al buscar.
	.resultsBox {
		height: 254px;
		overflow-y: auto;
		border: 1px solid #cccccc;
		border-radius: 4px;
	}

	.results {
		list-style: none;
		padding: 0;
		margin: 0;
	}

	.emptyResults {
		margin: 0;
		padding: 8px;
		color: #666666;
	}

	.results button {
		width: 100%;
		text-align: left;
		background: none;
		border: 0;
		min-height: 36px;
		padding: 6px 8px;
		cursor: pointer;
	}

	.results button:hover,
	.results button:focus {
		background-color: #e8e8e8;
	}
</style>

<!-- Sin «scoped»: el contenedor del diálogo lo genera Vue Material. -->
<style rel="stylesheet/scss" lang="scss">
	.sourceSearchDialog > .md-dialog-container {
		width: 1150px;
		max-width: calc(min(1150px, 95%)) !important;
	}
</style>
