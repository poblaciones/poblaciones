<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="version" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="true">
			<md-dialog-title>{{ title }}</md-dialog-title>
			<md-dialog-content>
				<div v-for="(term, index) in terms" :key="term.Key" class="term">
					<mp-select label="Variable" :list="version.Variables" :modelKey="true" v-model="term.VariableId"></mp-select>
					<md-radio v-model="term.Factor" :value="1" class="md-primary">Suma</md-radio>
					<md-radio v-model="term.Factor" :value="-1" class="md-primary">Resta</md-radio>
					<md-button class="md-icon-button" title="Quitar" @click="terms.splice(index, 1)">
						<md-icon>delete</md-icon>
					</md-button>
				</div>
				<md-button @click="addTerm">
					<md-icon>add_circle_outline</md-icon>
					Agregar variable
				</md-button>
				<md-checkbox v-model="isComplement" class="md-primary">Tomar el total menos lo anterior</md-checkbox>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
export default {
	name: 'CellPopup',
	data() {
		return { activateEdit: false, version: null, categoryId: null, title: '', terms: [], isComplement: false, lastKey: 0 };
	},
	methods: {
		show(measure, category, version, sources) {
			this.version = version;
			this.categoryId = category.Id;
			this.title = (category.Caption || measure.Caption) + ', ' + version.Edition;
			this.terms = sources.map((source) => this.newTerm(source.VariableId, Number(source.Factor)));
			this.isComplement = sources.length > 0 && !!Number(sources[0].IsComplement);
			if (this.terms.length === 0) {
				this.addTerm();
			}
			this.activateEdit = true;
		},
		newTerm(variableId, factor) {
			this.lastKey++;
			return { Key: this.lastKey, VariableId: variableId, Factor: factor };
		},
		addTerm() {
			this.terms.push(this.newTerm(null, 1));
		},
		save() {
			var loc = this;
			// Una casilla sin variables queda vacía.
			const terms = this.terms.filter((term) => term.VariableId).map((term) => ({
				VariableId: term.VariableId, Factor: term.Factor, IsComplement: this.isComplement
			}));
			const cell = { categoryId: this.categoryId, versionId: this.version.Id, terms: terms };
			this.$refs.invoker.doSave(window.Db, window.Db.UpdateMeasureSources, cell).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.term {
		display: flex;
		align-items: center;
		gap: 8px;
	}
</style>
