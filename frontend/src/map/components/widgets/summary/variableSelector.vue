<template>
	<div v-if="visible" class="variableSelector">
		<mp-dropdown-menu variant="pill" :items="items" :label="label" :floatRight="false" align="start" :wrapItems="true"
											icon="fas fa-caret-down exp-hiddable-visiblity" tooltip="Variable" @itemClick="itemClicked"
											@itemToggle="itemToggled">
			<div v-if="showsMultipleSelection" slot="footer" class="multipleFooter">
				<label class="mp-switch">
					<input type="checkbox" :checked="multipleOn" @change="toggleMultipleSelection" />
					<span class="mp-switch-track"><span class="mp-switch-thumb"></span></span>
					<span>Selección múltiple</span>
				</label>
				<div v-if="multipleOn" class="mp-btn-group">
					<button v-for="kind in kinds" :key="kind.Key" type="button" class="mp-btn mp-btn--sm"
									:class="{ 'is-selected': kind.Key === currentKind }" :aria-pressed="$ariaPressed(kind.Key === currentKind)"
									@click="setKind(kind.Key)">
						{{ kind.Caption }}
					</button>
				</div>
			</div>
		</mp-dropdown-menu>
	</div>
</template>

<script>
import VariableCaption from './variableCaption';
import MetricGroups from '@/map/classes/MetricGroups';
import MultipleSelection from '@/map/classes/MultipleSelection';
import VariableChoice from '@/map/classes/VariableChoice';

// Menú para elegir la variable de un indicador con varias en un mismo nivel. Con el modo de selección múltiple
// (ver MultipleSelection), un interruptor en cada variable que lo admite permite mostrar varias a la vez con
// Densidad o Semáforo. Va junto al filtro de partición y con su misma presentación.
export default {
	name: 'variableSelector',
	props: {
		metric: { type: Object, required: true },
		// Capas de las otras variables mostradas con una trama múltiple.
		members: { type: Array, default: function () { return []; } },
	},
	data() {
		return {
			kinds: MultipleSelection.KINDS,
		};
	},
	computed: {
		level() {
			return VariableChoice.LevelOf(this.metric, null);
		},
		visible() {
			return !window.Embedded.Readonly && VariableChoice.UsesMenu(this.metric, null, this.level);
		},
		shownIndexes() {
			return VariableChoice.ShownIndexes(this.metric, null, this.level);
		},
		label() {
			return 'Variables (' + this.shownIndexes.length + ')';
		},
		hasActiveVariable() {
			return VariableChoice.HasActive(this.metric, this.level);
		},
		multipleOn() {
			return MultipleSelection.IsOn(this.metric, this.members);
		},
		showsMultipleSelection() {
			return this.multipleOn || MultipleSelection.IsViable(this.metric, this.level);
		},
		// Densidad o Semáforo, según la trama vigente en las variables que admiten selección múltiple.
		currentKind() {
			return MultipleSelection.CurrentKind(this.metric, this.level);
		},
		// El modo está en efecto cuando la variable activa lo admite (la activa puede ser otra, sin interruptor).
		activeSupportsMembers() {
			return this.hasActiveVariable && this.supportsMembers(this.level.SelectedVariableIndex);
		},
		memberVariableNames() {
			var ret = [];
			for (var n = 0; n < this.members.length; n++) {
				ret.push(MetricGroups.VariableNameOf(this.members[n]));
			}
			return ret;
		},
		// Primero las variables que no admiten selección múltiple, luego una línea y las que sí.
		items() {
			var plain = [];
			var multiple = [];
			for (var n = 0; n < this.shownIndexes.length; n++) {
				if (this.showsMultipleSelection && this.supportsMembers(this.shownIndexes[n])) {
					multiple.push(this.item(this.shownIndexes[n]));
				} else {
					plain.push(this.item(this.shownIndexes[n]));
				}
			}
			if (plain.length > 0 && multiple.length > 0) {
				multiple[0].liClass = 'mp-menu__item--ruled';
			}
			return plain.concat(multiple);
		},
	},
	methods: {
		caption(index) {
			var variable = this.level.Variables[index];
			return (VariableCaption.Name(variable) + ' ' + VariableCaption.Divider(variable)).trim();
		},
		isActive(index) {
			return this.hasActiveVariable && index === this.level.SelectedVariableIndex;
		},
		supportsMembers(index) {
			return this.metric.SupportsMultiplePatterns(this.level.Variables[index], this.level);
		},
		canBeChecked(index) {
			return this.multipleOn && this.supportsMembers(index);
		},
		item(index) {
			var variable = this.level.Variables[index];
			var ret = { key: index, label: this.caption(index), title: '' };
			if (this.canBeChecked(index)) {
				ret.toggle = this.isActive(index) || this.memberVariableNames.indexOf(variable.Name) !== -1;
			}
			if (this.multipleOn && ret.toggle === undefined) {
				ret.title = 'No admite selección múltiple';
			}
			// Con selección simple se marca la elegida; con la múltiple lo hacen los interruptores.
			if (this.isActive(index) && ret.toggle === undefined) {
				ret.aClass = 'mp-menu__item--active';
			}
			return ret;
		},
		itemClicked(item) {
			if (item.toggle !== undefined) {
				this.itemToggled(item);
			} else {
				this.choose(item.key);
			}
		},
		itemToggled(item) {
			if (this.isActive(item.key)) {
				this.removeActiveVariable();
				return;
			}
			var name = this.level.Variables[item.key].Name;
			var position = this.memberVariableNames.indexOf(name);
			if (position !== -1) {
				this.members[position].Remove();
			} else if (this.activeSupportsMembers) {
				window.SegMap.Metrics.AddGroupMember(this.metric, name);
			} else {
				this.choose(item.key);
			}
		},
		toggleMultipleSelection() {
			if (this.multipleOn) {
				MultipleSelection.Disable(this.metric);
			} else {
				MultipleSelection.Enable(this.metric);
			}
		},
		setKind(key) {
			MultipleSelection.SetKind(this.metric, key);
		},
		// Elegir en el menú es siempre afirmativo: la variable pasa a ser la activa y, si ya lo era, no cambia nada.
		// Elegir una que no admite varias a la vez, con el modo en efecto, termina el modo.
		choose(index) {
			if (this.isActive(index)) {
				return;
			}
			if (this.multipleOn && this.activeSupportsMembers && !this.supportsMembers(index)) {
				MultipleSelection.Disable(this.metric);
			}
			VariableChoice.Click(this.metric, null, this.level, index, this.members.length > 0);
			this.$emit('variableChanged');
		},
		// Al apagar el interruptor de la variable activa, pasa a ocupar su lugar la primera de las agregadas que
		// tiene datos en este nivel. Sin agregadas, queda deseleccionada, como al presionar su fila.
		removeActiveVariable() {
			var promoted = this.firstPromotableMember();
			if (promoted !== null) {
				var index = MetricGroups.indexOfVariable(this.level, MetricGroups.VariableNameOf(promoted));
				promoted.Remove();
				this.choose(index);
			} else {
				VariableChoice.Click(this.metric, null, this.level, this.level.SelectedVariableIndex, this.members.length > 0);
				this.$emit('variableChanged');
			}
		},
		firstPromotableMember() {
			for (var n = 0; n < this.members.length; n++) {
				var name = MetricGroups.VariableNameOf(this.members[n]);
				if (MetricGroups.indexOfVariable(this.level, name) !== -1) {
					return this.members[n];
				}
			}
			return null;
		},
	},
};
</script>

<style scoped>
.multipleFooter,
.multipleFooter .mp-switch
{
	font-weight: normal;
	display: flex;
	flex-wrap: wrap;
	align-items: center;
	gap: 8px 14px;
}
.variableSelector
{
	min-width: 0;
	max-width: 100%;
	padding-top: 8px;
}
</style>
