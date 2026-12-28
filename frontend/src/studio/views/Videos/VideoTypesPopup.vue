<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog class="mp-dialog-lg" :md-active.sync="activateDialog" :md-click-outside-to-close="true">
			<md-dialog-title>Tipos de video</md-dialog-title>
			<md-dialog-content>
				<md-button @click="createNewType">
					<md-icon>add_circle_outline</md-icon>
					Nuevo tipo
				</md-button>
				<mp-grid :items="types"
								 :columns="columns"
								 :rowClick="onRowClick"
								 canDelete
								 :pageSize="null"
								 entityName="tipo"
								 @itemDelete="onDelete" />

				<div v-if="type" class="md-layout md-gutter editor">
					<div class="md-layout-item md-size-33">
						<mp-simple-text label="Nombre" :maxlength="60" v-model="type.Caption" />
					</div>
					<div class="md-layout-item md-size-33">
						<mp-simple-text label="Nombre en plural" :maxlength="60" v-model="type.CaptionPlural" />
					</div>
					<div class="md-layout-item md-size-33">
						<mp-simple-text label="Orden" type="number" v-model="type.Order" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Prefijo de los archivos" :maxlength="30" v-model="type.FilePrefix"
														helper="Al cambiarlo se renombran los archivos de sus videos" />
					</div>
					<div class="md-layout-item md-size-50">
						<md-radio v-model="type.Profile" class="md-primary" value="720p">720p</md-radio>
						<md-radio v-model="type.Profile" class="md-primary" value="1080p">1080p</md-radio>
					</div>
					<div class="md-layout-item md-size-100">
						<md-button @click="type = null">Descartar</md-button>
						<md-button class="md-primary" @click="save">Guardar tipo</md-button>
					</div>
				</div>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateDialog = false">Cerrar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';

export default {
	name: 'VideoTypesPopup',
	data() {
		return {
			activateDialog: false,
			types: [],
			type: null
		};
	},
	computed: {
		columns() {
			return [
				{ property: 'Caption', caption: 'Nombre' },
				{ property: 'FilePrefix', caption: 'Prefijo' },
				{ property: 'Profile', caption: 'Perfil' },
				{ property: 'Order', caption: 'Orden', sortType: 'number' }
			];
		}
	},
	methods: {
		show() {
			this.type = null;
			this.activateDialog = true;
			this.loadData();
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo tipos', window.Db, window.Db.GetVideoTypes).then(function (types) {
				loc.types = types;
			});
		},
		createNewType() {
			this.type = { Id: null, Caption: '', CaptionPlural: '', Slug: '', FilePrefix: '', Profile: '720p', Order: null };
		},
		onRowClick(grid, type) {
			this.type = f.clone(type);
		},
		save() {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateVideoType, this.type).then(function () {
				loc.type = null;
				loc.loadData();
				loc.$emit('completed');
			});
		},
		onDelete(type) {
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.DeleteVideoType, type).then(function () {
				loc.loadData();
				loc.$emit('completed');
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.editor {
		margin-top: 16px;
		border-top: 1px solid #ddd;
	}
</style>
