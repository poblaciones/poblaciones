<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="edition" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Edición</md-dialog-title>
			<md-dialog-content>
				<mp-simple-text label="Año o rótulo" :maxlength="20" v-model="edition.Edition" helper="Como figura en la cartografía" />
				<mp-simple-text label="Nombre" :maxlength="80" v-model="edition.Caption" helper="Nombre con el que se muestra la edición" />
				<mp-simple-text label="Alcance" :maxlength="120" v-model="edition.Note" helper="viviendas particulares" />
				<mp-simple-text label="Fecha del relevamiento" :maxlength="10" v-model="edition.Date" helper="AAAA-MM-DD" />
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>

		<md-button @click="createNew">
			<md-icon>add_circle_outline</md-icon>
			Nueva edición
		</md-button>
		<mp-grid :items="editions" :columns="columns" :rowClick="onClick" :pageSize="null" canDelete
						 entityName="edición" emptyMessage="No hay ediciones." @itemDelete="onDelete" />
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';

export default {
	name: 'Editions',
	data() {
		return { editions: [], edition: null, activateEdit: false };
	},
	computed: {
		columns() {
			return [
				{ property: 'Edition', caption: 'Año o rótulo' },
				{ property: 'Caption', caption: 'Nombre' },
				{ property: 'Date', caption: 'Fecha' }
			];
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo ediciones', window.Db, window.Db.GetEditions).then(function (editions) {
				loc.editions = editions;
			});
		},
		createNew() {
			this.edition = { Id: 0, Edition: '', Caption: '', Note: '', Date: '' };
			this.activateEdit = true;
		},
		onClick(grid, edition) {
			this.edition = f.clone(edition);
			this.activateEdit = true;
		},
		save() {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateEdition, this.edition).then(function () {
				loc.activateEdit = false;
				loc.loadData();
			});
		},
		onDelete(edition) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeleteEdition, edition).then(function () {
				loc.loadData();
			});
		}
	}
};
</script>
