<template>
	<div>
		<invoker ref="invoker"></invoker>
		<fields-popup ref="popup" :fields="fields" @accept="save"></fields-popup>
		<p>
			Los indicadores sin fuente no tienen todavía una medida publicada de la que tomar los valores.
		</p>
		<mp-grid :items="rows" :columns="columns" :actions="actions" :rowClick="onRowClick" :pageSize="null"
						 emptyMessage="No hay indicadores. Cargue las definiciones en «Estado»." />
	</div>
</template>

<script>
import FieldsPopup from './FieldsPopup';

export default {
	name: 'Indicators',
	components: { FieldsPopup },
	data() {
		return {
			indicators: [],
			fields: [
				{ key: 'Caption', label: 'Nombre' },
				{ key: 'ShortCaption', label: 'Nombre corto' },
				{ key: 'MinimumChange', label: 'Cambio mínimo que se menciona' },
				{ key: 'Highlight', label: 'Valor que se destaca' },
				{ key: 'VoiceUnit', label: 'Voz: unidad' },
				{ key: 'VoiceSingular', label: 'Voz: singular' },
				{ key: 'VoicePlural', label: 'Voz: plural' },
				{ key: 'VoiceSubject', label: 'Voz: sujeto' },
				{ key: 'IsSensitive', label: 'Tema sensible', isFlag: true }
			],
			columns: [
				{ property: 'Topic', caption: 'Tema' },
				{ property: 'Caption', caption: 'Indicador' },
				{ property: 'Unit', caption: 'Unidad' },
				{ property: 'Source', caption: 'Fuente' }
			]
		};
	},
	computed: {
		actions() {
			return [{ icon: 'edit', caption: 'Editar', onClick: this.onRowClick }];
		},
		rows() {
			return this.indicators.map((indicator) => {
				let source = 'Sin fuente';
				if (Number(indicator.HasSource)) {
					source = 'Con fuente';
				}
				let topic = 'Varios temas';
				if (indicator.Topic) {
					topic = indicator.Topic;
				}
				return Object.assign({}, indicator, { Source: source, Topic: topic });
			});
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo indicadores', window.Db, window.Db.GetVideographyIndicators).then(function (result) {
				loc.indicators = result.Indicators;
			});
		},
		onRowClick(grid, item) {
			this.$refs.popup.show(item, item.Caption);
		},
		save(change) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateVideographyIndicator, change).then(function () {
				loc.$refs.popup.close();
				loc.loadData();
			});
		}
	}
};
</script>
