<template>
	<nav class="ct-pills" aria-label="Año de los datos">
		<button v-for="item in editions" :key="item.Edition" type="button" class="ct-pill" :disabled="!item.HasData"
			:class="{ 'ct-current': item.Edition === edition }" :aria-pressed="String(item.Edition === edition)"
			@click="$emit('choose', item.Edition)">{{ item.Edition }}</button>
	</nav>
</template>

<script>
export default {
	name: 'EditionPicker',
	props: {
		editions: { type: Array, required: true },
		edition: { type: String, required: true }
	}
};
</script>
