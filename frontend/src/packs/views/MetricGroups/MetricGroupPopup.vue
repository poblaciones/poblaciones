<template>
  <div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="metricGroup" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Categoría de indicador</md-dialog-title>
			<md-dialog-content>
				<div class="md-layout md-gutter">
					<div class="md-layout-item md-size-70">
						<mp-simple-text label="Nombre" ref="inputName" :canEdit="canEdit"
														v-model="metricGroup.Caption" @enter="save" />
					</div>
					<div class="md-layout-item md-size-30">
						<mp-simple-text label="Orden" type="number" :canEdit="canEdit" helper="Orden en que se muestran las categorías"
														v-model="metricGroup.Order" @enter="save" />
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Ícono" :canEdit="canEdit" helper="Clase de FontAwesome, ej. fas fa-users"
														v-model="metricGroup.Icon" @enter="save" />
					</div>
					<template v-if="showSiteFields">
						<div class="md-layout-item md-size-50">
							<mp-simple-text label="Nombre corto" :canEdit="canEdit" :maxlength="60" helper="Si queda vacío se usa el nombre"
															v-model="metricGroup.ShortCaption" @enter="save" />
						</div>
						<div class="md-layout-item md-size-50">
							<mp-select label="Color en el sitio" :list="paletteOptions" :canEdit="canEdit" :allowNull="true"
												 :modelKey="true" v-model="metricGroup.Palette" />
						</div>
						<div class="md-layout-item md-size-100">
							<mp-simple-text label="Dirección" :canEdit="canEdit" :maxlength="60"
															helper="Parte final de /content/tema/. Si queda vacía, el tema no se muestra en el sitio"
															v-model="metricGroup.Slug" @enter="save" />
						</div>
					</template>
				</div>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">{{ cancelCaption }}</md-button>
				<md-button v-if="canEdit" class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>

import f from '@/backoffice/classes/Formatter';
import { PALETTE_OPTIONS } from '@/content/classes/palette';

export default {
  name: "MetricGroupPopup",
  data() {
    return {
			activateEdit: false,
			metricGroup: null,
    };
  },
  computed: {
		showSiteFields() {
			const configuration = window.Context.Configuration;
			return Boolean(configuration && configuration.ContentEnabled);
		},
		paletteOptions() {
			return PALETTE_OPTIONS;
		},
		canEdit() {
			return window.Context.IsAdmin();
		},
		cancelCaption() {
			if (this.canEdit) {
				return 'Cancelar';
			}
			return 'Cerrar';
		},
  },
  methods: {
		show(metricGroup) {
			this.metricGroup = f.clone(metricGroup);
			this.activateEdit = true;
			var loc = this;
			setTimeout(() => {
				loc.$refs.inputName.focus();
			}, 100);
		},
		save() {
			if (this.metricGroup.Caption.trim() === '') {
				alert('Debe indicar un valor para \'Nombre\'.');
				return;
			}
			var loc = this;
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateMetricGroup,
							this.metricGroup).then(function(data) {
								loc.activateEdit = false;
								loc.$emit('completed', loc.metricGroup);
			});
		}
  },
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>

</style>
