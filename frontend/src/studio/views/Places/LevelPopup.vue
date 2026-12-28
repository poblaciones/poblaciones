<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="level" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Nivel de lugar</md-dialog-title>
			<md-dialog-content>
				<div class="md-layout md-gutter">
					<div v-if="!isCountry" class="md-layout-item md-size-100">
						<mp-select :key="editionNumber" label="Delimitación" :list="boundaries" :modelKey="true" v-model="level.BoundaryId"></mp-select>
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre en singular" :maxlength="60" v-model="level.Caption" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre en plural" :maxlength="60" v-model="level.CaptionPlural" />
					</div>
					<div class="md-layout-item md-size-70">
						<mp-simple-text label="Parte de la dirección" :maxlength="60" v-model="level.Slug" helper="/content/lugares/…" />
					</div>
					<div class="md-layout-item md-size-30">
						<mp-simple-text label="Orden" v-model="level.SortOrder" />
					</div>
					<div class="md-layout-item md-size-100">
						<md-checkbox v-model="isEnabled" class="md-primary">Tiene fichas</md-checkbox>
						<md-checkbox v-model="isCountry" class="md-primary">Es el país</md-checkbox>
						<md-checkbox v-model="isGrouping" class="md-primary">Reúne lugares de otros niveles</md-checkbox>
					</div>
					<div class="md-layout-item md-size-100">
						<div class="md-caption">Se desagrega en (el primero marcado es el que listan las tarjetas)</div>
						<md-checkbox v-for="child in childOptions" :key="child.Id" v-model="level.ChildLevelIds" :value="child.Id" class="md-primary">
							{{ child.Caption }}
						</md-checkbox>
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
	name: 'LevelPopup',
	props: {
		levels: { type: Array, required: true },
		boundaries: { type: Array, required: true }
	},
	data() {
		return { activateEdit: false, level: null, isEnabled: true, isCountry: false, isGrouping: false, editionNumber: 0 };
	},
	computed: {
		childOptions() {
			return this.levels.filter((item) => item.Id !== this.level.Id);
		}
	},
	methods: {
		show(level) {
			this.level = f.clone(level);
			this.isEnabled = !!Number(level.IsEnabled);
			this.isCountry = !!Number(level.IsCountry);
			this.isGrouping = !!Number(level.IsGrouping);
			this.editionNumber++;
			this.activateEdit = true;
		},
		save() {
			var loc = this;
			const level = Object.assign({}, this.level, { IsEnabled: this.isEnabled, IsCountry: this.isCountry, IsGrouping: this.isGrouping });
			this.$refs.invoker.doSave(window.Db, window.Db.UpdatePlaceLevel, level).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
