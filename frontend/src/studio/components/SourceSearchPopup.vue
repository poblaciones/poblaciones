<template>
	<md-dialog class="mp-dialog-md" :md-active.sync="isActive">
		<md-dialog-title>Agregar cartografía o delimitación</md-dialog-title>
		<md-dialog-content>
			<div class="searchRow">
				<div class="searchField">
					<mp-simple-text ref="inputText" label="Buscar por nombre" v-model="text" @enter="search" />
				</div>
				<md-button @click="search">Buscar</md-button>
			</div>
			<p v-if="results !== null && results.length === 0">No hay coincidencias.</p>
			<ul v-if="results !== null && results.length > 0" class="results">
				<li v-for="result in results" :key="sourceKey(result)">
					<button type="button" @click="choose(result)">{{ sourceLabel(result) }}</button>
				</li>
			</ul>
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

	.results {
		list-style: none;
		padding: 0;
		max-height: 320px;
		overflow-y: auto;
	}

	.results button {
		width: 100%;
		text-align: left;
		background: none;
		border: 0;
		padding: 6px 8px;
		cursor: pointer;
	}

	.results button:hover,
	.results button:focus {
		background-color: #e8e8e8;
	}
</style>
