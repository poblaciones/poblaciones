<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="redirect" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Redirección</md-dialog-title>
			<md-dialog-content>
				<mp-simple-text label="Dirección anterior" :maxlength="255" v-model="redirect.Source" @enter="save"
												helper="Se guarda sin dominio ni barras en los extremos" />
				<mp-simple-text label="Destino" :maxlength="500" v-model="redirect.Target" @enter="save" />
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
	name: 'RedirectPopup',
	data() {
		return {
			activateEdit: false,
			redirect: null
		};
	},
	methods: {
		show(redirect) {
			this.redirect = f.clone(redirect);
			this.activateEdit = true;
		},
		save() {
			var loc = this;
			if (this.redirect.Source.trim() === '' || this.redirect.Target.trim() === '') {
				alert('Debe indicar la dirección anterior y el destino.');
				return;
			}
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateRedirect, this.redirect).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
