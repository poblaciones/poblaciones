<template>
	<div>
		<invoker ref="invoker"></invoker>
		<div class="row">
			<mp-simple-text :label="label" v-model="text" @enter="search" />
			<md-button @click="search">Buscar</md-button>
		</div>
		<p v-if="selectedCaption" class="md-caption">Elegido: {{ selectedCaption }}</p>
		<md-list v-if="options.length > 0" class="options">
			<md-list-item v-for="option in options" :key="option.Id" @click="choose(option)">
				<span class="md-list-item-text">{{ option.Caption }} <small>{{ option[detailProperty] }}</small></span>
			</md-list-item>
		</md-list>
		<p v-else-if="hasSearched" class="md-caption">Sin resultados.</p>
	</div>
</template>

<script>
export default {
	name: 'SearchPicker',
	props: {
		label: { type: String, required: true },
		// Método de window.Db que recibe el texto y devuelve { Id, Caption }.
		searchMethod: { type: String, required: true },
		detailProperty: { type: String, default: '' },
		selectedCaption: { type: String, default: '' }
	},
	data() {
		return { text: '', options: [], hasSearched: false };
	},
	methods: {
		search() {
			var loc = this;
			this.$refs.invoker.doMessage('Buscando', window.Db, window.Db[this.searchMethod], this.text).then(function (options) {
				loc.options = options;
				loc.hasSearched = true;
			});
		},
		choose(option) {
			this.options = [];
			this.hasSearched = false;
			this.$emit('choose', option);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.row {
		display: flex;
		align-items: center;
		gap: 8px;
	}

	.options {
		max-height: 220px;
		overflow-y: auto;
		border: 1px solid #ddd;
	}
</style>
