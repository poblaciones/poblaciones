<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="details" class="mp-dialog-md" :md-active.sync="activateEdit" :md-click-outside-to-close="false">
			<md-dialog-title>Cómo se dice «{{ details.VariableName || details.MetricName }}»</md-dialog-title>
			<md-dialog-content>
				<p v-if="!details.IsConfirmed">
					Todavía no está confirmado. Mientras tanto, la cartografía participa solo con su lámina de presentación.
				</p>
				<div class="md-layout md-gutter">
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Lo medido, en singular" :maxlength="120" v-model="text.UnitSingular"
							helper="Por ejemplo: hogar" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Lo medido, en plural" :maxlength="120" v-model="text.UnitPlural"
							helper="Por ejemplo: hogares" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Predicado en singular" :maxlength="120" v-model="text.PredicateSingular"
							helper="Por ejemplo: alquila su vivienda" />
					</div>
					<div class="md-layout-item md-size-50">
						<mp-simple-text label="Predicado en plural" :maxlength="120" v-model="text.PredicatePlural"
							helper="Por ejemplo: alquilan su vivienda" />
					</div>
					<div class="md-layout-item md-size-100">
						<mp-simple-text label="Alcance, si no cubre todo" :maxlength="160" v-model="text.Scope"
							helper="Por ejemplo: en los viajes pagados con tarjeta" />
					</div>
					<div class="md-layout-item md-size-100">
						<md-checkbox v-model="text.CountIsInformative">La cantidad de registros informa algo</md-checkbox>
						<md-checkbox v-model="text.IsWeighted">La cantidad está ponderada</md-checkbox>
					</div>
					<div v-if="details.Categories.length > 0" class="md-layout-item md-size-100">
						<p>Categorías que agrupan a otras:</p>
						<md-checkbox v-for="category in details.Categories" :key="category" v-model="text.GroupingLabels" :value="category">
							{{ category }}
						</md-checkbox>
					</div>
				</div>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateEdit = false">Cancelar</md-button>
				<md-button class="md-primary" @click="save">Confirmar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
export default {
	name: 'VariableTextPopup',
	data() {
		return { activateEdit: false, details: null, text: null, variableId: null };
	},
	methods: {
		show(variableId) {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo', window.Db, window.Db.GetVariableText, variableId).then(function (details) {
				loc.variableId = variableId;
				loc.details = details;
				loc.text = details.Text;
				loc.activateEdit = true;
			});
		},
		save() {
			var loc = this;
			if (!this.text.UnitPlural || this.text.UnitPlural.trim() === '') {
				alert('Debe indicar el nombre en plural de lo medido.');
				return;
			}
			const change = { variableId: this.variableId, text: this.text };
			this.$refs.invoker.doSave(window.Db, window.Db.SaveVariableText, change).then(function () {
				loc.activateEdit = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
