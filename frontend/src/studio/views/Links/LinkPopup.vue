<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="link" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Enlace</md-dialog-title>
			<md-dialog-content>
				<div class="md-layout md-gutter">
					<div class="md-layout-item md-size-100">
						<mp-select :key="editionNumber" label="Bloque" :list="blocks" :modelKey="true" v-model="link.Block"></mp-select>
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Texto" :maxlength="120" v-model="link.Caption" @enter="save" />
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Destino" :maxlength="500" v-model="link.Url" @enter="save"
														helper="Ruta del sitio o dirección completa. Si queda vacío, el texto no es un enlace." />
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Ícono" :maxlength="100" v-model="link.Icon" @enter="save"
														helper="En logos, el archivo dentro de la carpeta de medios: logos/nombre.png" />
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Texto de apoyo" :multiline="true" :rows="2" v-model="link.Summary" />
					</div>
				</div>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import f from '@/backoffice/classes/Formatter';

export default {
	name: 'LinkPopup',
	props: {
		blocks: { type: Array, required: true }
	},
	data() {
		return {
			activateEdit: false,
			link: null,
			editionNumber: 0
		};
	},
	methods: {
		show(link) {
			this.link = f.clone(link);
			this.editionNumber++;
			this.activateEdit = true;
		},
		save() {
			var loc = this;
			if (!this.link.Caption || this.link.Caption.trim() === '') {
				alert('Debe indicar un valor para \'Texto\'.');
				return;
			}
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateLink, this.link).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
