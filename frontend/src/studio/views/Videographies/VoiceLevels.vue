<template>
	<div>
		<invoker ref="invoker"></invoker>
		<fields-popup ref="popup" :fields="fields" @accept="save"></fields-popup>
		<mp-grid :items="rows" :columns="columns" :actions="actions" :rowClick="onRowClick" :pageSize="null" emptyMessage="No hay etiquetas." />
	</div>
</template>

<script>
import FieldsPopup from './FieldsPopup';

export default {
	name: 'VoiceLevels',
	components: { FieldsPopup },
	data() {
		return {
			levels: [],
			fields: [
				{ key: 'Label', label: 'Etiqueta' },
				{ key: 'Gender', label: 'Género (m o f)' },
				{ key: 'VoicePlace', label: 'Voz: el lugar' },
				{ key: 'VoiceOfPlace', label: 'Voz: del lugar' },
				{ key: 'VoiceInPlace', label: 'Voz: en el lugar' },
				{ key: 'VoicePeers', label: 'Voz: sus pares' },
				{ key: 'TitleFormat', label: 'Formato del título' }
			],
			columns: [
				{ property: 'Name', caption: 'Nivel' },
				{ property: 'Label', caption: 'Etiqueta' },
				{ property: 'VoicePlace', caption: 'El lugar' },
				{ property: 'VoiceInPlace', caption: 'En el lugar' },
				{ property: 'VoicePeers', caption: 'Pares' }
			]
		};
	},
	computed: {
		actions() {
			return [{ icon: 'edit', caption: 'Editar', onClick: this.onRowClick }];
		},
		rows() {
			return this.levels.map((level) => {
				let name = level.Level;
				if (level.Exception) {
					name += ' de ' + level.Exception;
				}
				return Object.assign({ Name: name }, level);
			});
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo niveles', window.Db, window.Db.GetVideographyLevels).then(function (result) {
				loc.levels = result.Levels;
			});
		},
		onRowClick(grid, item) {
			this.$refs.popup.show(item, item.Name);
		},
		save(change) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateVideographyLevel, change).then(function () {
				loc.$refs.popup.close();
				loc.loadData();
			});
		}
	}
};
</script>
