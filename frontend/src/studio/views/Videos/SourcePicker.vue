<template>
	<div>
		<div class="md-subheading">{{ title }}</div>
		<div class="sourceList">
			<p v-if="sources.length === 0" class="emptyList">Ninguna.</p>
			<ul v-else>
				<li v-for="(source, index) in sources" :key="sourceKey(source)">
					<span>{{ sourceLabel(source) }}</span>
					<md-button class="md-icon-button md-dense" title="Quitar" @click="remove(index)">
						<md-icon>close</md-icon>
					</md-button>
				</li>
			</ul>
		</div>
		<md-button class="md-raised" @click="$refs.searchPopup.show()">{{ addCaption }}</md-button>
		<source-search-popup ref="searchPopup" @chosen="add"></source-search-popup>
	</div>
</template>

<script>
import SourceSearchPopup from '../../components/SourceSearchPopup';
import { normalizeSource, sourceKey, sourceLabel } from '../../classes/sources';

export default {
	name: 'SourcePicker',
	components: { SourceSearchPopup },
	props: {
		// Con un máximo de uno, lo elegido reemplaza a lo anterior.
		maximum: { type: Number, default: null }
	},
	data() {
		return { sources: [] };
	},
	computed: {
		isSingle() {
			return this.maximum === 1;
		},
		title() {
			if (this.isSingle) {
				return 'Cartografía o delimitación que presenta';
			}
			return 'Cartografías y delimitaciones que presenta';
		},
		addCaption() {
			if (this.isSingle && this.sources.length > 0) {
				return 'Cambiar';
			}
			return 'Agregar';
		}
	},
	methods: {
		sourceKey,
		sourceLabel,
		load(sources) {
			this.sources = sources.map(normalizeSource);
		},
		add(source) {
			const key = sourceKey(source);
			const isAdded = this.sources.some((existing) => sourceKey(existing) === key);
			if (this.isSingle) {
				this.sources = [source];
			} else if (!isAdded) {
				this.sources.push(source);
			}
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
	.sourceList {
		border: 1px solid #c8c8c8;
		border-radius: 4px;
		max-height: 180px;
		overflow-y: auto;
		margin: 6px 0;
	}

	.sourceList ul {
		list-style: none;
		margin: 0;
		padding: 0;
	}

	.sourceList li {
		display: flex;
		align-items: center;
		justify-content: space-between;
		padding: 2px 4px 2px 10px;
	}

	.sourceList li + li {
		border-top: 1px solid #e8e8e8;
	}

	.emptyList {
		color: #777777;
		padding: 0 10px;
	}
</style>
