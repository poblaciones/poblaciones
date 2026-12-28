<template>
	<div>
		<invoker ref="invoker"></invoker>
		<p>Las opciones deshabilitadas no se eligen en las videografías nuevas. Las guardadas no cambian.</p>
		<div v-for="group in groups" :key="group.Kind">
			<div class="md-subheading">{{ groupCaption(group.Kind) }}</div>
			<md-checkbox v-for="style in group.Styles" :key="style.Id" :model="Boolean(Number(style.IsEnabled))"
									 @change="setEnabled(style, $event)">{{ caption(style.Key) }}</md-checkbox>
		</div>
	</div>
</template>

<script>
import { STYLE_GROUP_CAPTIONS, styleCaption } from '@/studio/classes/videographyTexts';

export default {
	name: 'Styles',
	data() {
		return { styles: [] };
	},
	computed: {
		groups() {
			const groups = [];
			for (const style of this.styles) {
				let group = groups.find((item) => item.Kind === style.Kind);
				if (!group) {
					group = { Kind: style.Kind, Styles: [] };
					groups.push(group);
				}
				group.Styles.push(style);
			}
			return groups;
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		groupCaption(kind) {
			return STYLE_GROUP_CAPTIONS[kind];
		},
		caption(key) {
			return styleCaption(key);
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo estilos', window.Db, window.Db.GetVideographyTemplates).then(function (result) {
				loc.styles = result.Styles;
			});
		},
		setEnabled(style, isEnabled) {
			var loc = this;
			const change = { id: style.Id, enabled: isEnabled };
			// Si el cambio se rechaza, la lista vuelve a mostrar el estado guardado.
			this.$refs.invoker.doSave(window.Db, window.Db.SetVideographyStyleEnabled, change).finally(function () {
				loc.loadData();
			});
		}
	}
};
</script>
