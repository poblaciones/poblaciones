<template>
	<md-menu md-size="auto" md-direction="bottom-end" md-align-trigger class="mp-row-menu">
		<md-button md-menu-trigger class="md-icon-button" :aria-label="label" @click.native.stop>
			<md-icon>{{ icon }}</md-icon>
		</md-button>
		<md-menu-content>
			<md-menu-item v-for="item in items" :key="item.caption" :disabled="item.disabled === true" @click="item.onClick()">{{ item.caption }}</md-menu-item>
		</md-menu-content>
	</md-menu>
</template>

<script>
/** Menú de tres puntos con las acciones de un elemento, por su nombre. items: [{ caption, onClick, disabled }]. */
export default {
	name: 'MpRowMenu',
	props: {
		items: { type: Array, required: true },
		label: { type: String, default: 'Acciones' },
		icon: { type: String, default: 'more_vert' }
	}
};
</script>

<style scoped>
.mp-row-menu .md-icon-button {
	margin: 0;
}
</style>
