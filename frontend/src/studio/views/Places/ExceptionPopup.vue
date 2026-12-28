<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="exception" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>Excepción</md-dialog-title>
			<md-dialog-content>
				<mp-select :key="editionNumber" label="Nivel" :list="levels" :modelKey="true" v-model="exception.LevelId"></mp-select>
				<search-picker :key="'picker' + editionNumber" label="Lugar que contiene a los exceptuados, o el propio lugar"
											 searchMethod="SearchRegionItems" detailProperty="RegionCaption" :selectedCaption="exception.ItemCaption"
											 @choose="chooseItem" />
				<md-checkbox v-model="isHidden" class="md-primary">Ahí no se ofrecen fichas de este nivel porque repiten otro</md-checkbox>
				<div v-if="!isHidden" class="md-layout md-gutter">
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre en singular" :maxlength="60" v-model="exception.Caption" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Nombre en plural" :maxlength="60" v-model="exception.CaptionPlural" />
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
import SearchPicker from './SearchPicker';

export default {
	name: 'ExceptionPopup',
	components: { SearchPicker },
	props: {
		levels: { type: Array, required: true }
	},
	data() {
		return { activateEdit: false, exception: null, isHidden: false, editionNumber: 0 };
	},
	methods: {
		show(exception) {
			this.exception = f.clone(exception);
			this.isHidden = !!Number(exception.IsHidden);
			this.editionNumber++;
			this.activateEdit = true;
		},
		chooseItem(item) {
			this.exception.ItemId = item.Id;
			this.exception.ItemCaption = item.Caption;
		},
		save() {
			var loc = this;
			const exception = Object.assign({}, this.exception, { IsHidden: this.isHidden });
			this.$refs.invoker.doSave(window.Db, window.Db.UpdatePlaceException, exception).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
