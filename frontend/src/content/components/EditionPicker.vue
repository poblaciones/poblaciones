<template>
	<PillStrip label="Año de los datos" :options="options" :value="edition" @choose="$emit('choose', $event)" />
</template>

<script>
import PillStrip from './PillStrip.vue';

export default {
	name: 'EditionPicker',
	components: { PillStrip },
	props: {
		editions: { type: Array, required: true },
		edition: { type: String, required: true }
	},
	computed: {
		options() {
			return this.editions.map((item) => ({ value: item.Edition, caption: item.Edition, disabled: !item.HasData }));
		}
	}
};
</script>
