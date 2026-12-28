<template>
	<div>
		<div class="md-subheading">Cartografías y delimitaciones que presenta</div>
		<ul v-if="sources.length > 0">
			<li v-for="(source, index) in sources" :key="keyOf(source)">
				{{ labelOf(source) }}
				<md-button class="md-icon-button md-dense" title="Quitar" @click="remove(index)">
					<md-icon>close</md-icon>
				</md-button>
			</li>
		</ul>
		<div class="searchRow">
			<div class="searchField">
				<mp-simple-text label="Buscar por nombre" v-model="text" @enter="search" />
			</div>
			<md-button @click="search">Buscar</md-button>
		</div>
		<p v-if="results !== null && results.length === 0">No hay coincidencias.</p>
		<ul v-if="results !== null" class="results">
			<li v-for="result in results" :key="keyOf(result)" @click="add(result)">{{ labelOf(result) }}</li>
		</ul>
	</div>
</template>

<script>
export default {
	name: 'SourcePicker',
	data() {
		return {
			sources: [],
			text: '',
			results: null
		};
	},
	methods: {
		load(sources) {
			this.sources = sources.map(this.normalize);
			this.text = '';
			this.results = null;
		},
		normalize(source) {
			if (source.WorkId) {
				return { WorkId: Number(source.WorkId), BoundaryId: null, Caption: source.WorkCaption || source.Caption };
			}
			return { WorkId: null, BoundaryId: Number(source.BoundaryId), Caption: source.BoundaryCaption || source.Caption };
		},
		keyOf(source) {
			if (source.WorkId) {
				return 'w' + source.WorkId;
			}
			return 'b' + source.BoundaryId;
		},
		labelOf(source) {
			var kind = 'Delimitación';
			if (source.WorkId) {
				kind = 'Cartografía';
			}
			if (!source.Caption) {
				return kind + ' que ya no está disponible';
			}
			return kind + ': ' + source.Caption;
		},
		search() {
			var loc = this;
			if (this.text.trim().length < 3) {
				alert('Indique al menos tres letras.');
				return;
			}
			window.Db.SearchSources(this.text).then(function (results) {
				loc.results = results.map(loc.normalize);
			});
		},
		add(result) {
			const key = this.keyOf(result);
			const isAdded = this.sources.some((source) => this.keyOf(source) === key);
			if (!isAdded) {
				this.sources.push(result);
			}
			this.results = null;
			this.text = '';
		},
		remove(index) {
			this.sources.splice(index, 1);
		},
		selected() {
			return this.sources.map(function (source) {
				return { WorkId: source.WorkId, BoundaryId: source.BoundaryId };
			});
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

	.results li {
		cursor: pointer;
		padding: 2px 4px;
	}

	.results li:hover {
		background-color: #e8e8e8;
	}
</style>
