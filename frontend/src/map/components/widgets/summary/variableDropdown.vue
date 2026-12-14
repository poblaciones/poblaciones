<template>
	<v-popover class="variableDropdown" popoverClass="tooltipInPopup tooltipNoBorder colorTooltip"
						 popoverArrowClass="noArrow" placement="bottom-end" :open="open"
						 @show="open = true" @hide="open = false" popoverInnerClass="tooltipNoBorder">
		<button type="button" class="variableDropdownTrigger" title="Otras variables" aria-label="Otras variables"
						aria-haspopup="true" :aria-expanded="String(open)">
			<i class="fas fa-caret-down" aria-hidden="true"></i>
		</button>
		<div slot="popover">
			<ul class="mp-menu dropFilter variableDropdownMenu">
				<li v-for="entry in entries" :key="entry.index" class="variableDropdownItem"
						:class="{ 'variableDropdownItem--unavailable': entry.showsCheckbox && !entry.checkable }"
						:title="entry.title">
					<input v-if="entry.showsCheckbox" type="checkbox" class="variableDropdownCheck"
								 :aria-label="'Mostrar también ' + entry.caption"
								 :checked="entry.isMain || entry.isMember" :disabled="!entry.checkable || entry.isMain"
								 @change="toggle(entry)" />
					<a class="variableDropdownName" :class="{ 'variableDropdownName--selected': entry.isMain }"
						 @click="select(entry)">{{ entry.caption }}</a>
				</li>
			</ul>
		</div>
	</v-popover>
</template>

<script>
// Menú de variables en la fila de la activa. El nombre elige la variable activa y cierra el menú; con trama
// múltiple, la casilla la agrega o la quita sin cerrarlo. Las que no admiten esa trama van atenuadas y sin
// casilla. Las entradas las arma metricVariables.
export default {
	name: 'variableDropdown',
	props: {
		// [{ index, caption, isMain, isMember, showsCheckbox, checkable, title }]
		entries: { type: Array, required: true },
	},
	data() {
		return {
			open: false,
		};
	},
	methods: {
		select(entry) {
			this.open = false;
			this.$emit('select', entry.index);
		},
		toggle(entry) {
			this.$emit('toggle', entry.index);
		},
	},
};
</script>

<style scoped>
.variableDropdown
{
	float: right;
	margin-right: 6px;
}
.variableDropdownTrigger
{
	border: none;
	background: transparent;
	color: inherit;
	width: 24px;
	height: 20px;
	padding: 0px;
	border-radius: 10px;
	cursor: pointer;
	line-height: 20px;
}
.variableDropdownTrigger:hover
{
	background-color: rgba(0, 0, 0, 0.08);
}
.variableDropdownMenu
{
	min-width: 220px;
	max-width: 340px;
}
.variableDropdownItem
{
	display: flex;
	align-items: center;
	padding-left: 12px;
}
.variableDropdownCheck
{
	margin: 0px 2px 0px 0px;
	flex-shrink: 0;
}
.variableDropdownName
{
	flex-grow: 1;
	padding-left: 8px !important;
	padding-right: 15px !important;
	cursor: pointer;
}
.variableDropdownName--selected
{
	font-weight: 600;
}
.variableDropdownItem--unavailable .variableDropdownName
{
	color: #a5a5a5;
}
</style>
