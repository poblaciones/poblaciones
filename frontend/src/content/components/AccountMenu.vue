<template>
	<mp-dropdown-menu :items="items" @itemClick="selected" :floatRight="false" variant="float" :tooltip="tooltip">
		<template slot="trigger">
			<img v-if="user.Picture" :src="user.Picture" :alt="tooltip" class="ct-avatar">
			<span v-else class="ct-avatar">{{ initials }}</span>
		</template>
	</mp-dropdown-menu>
</template>

<script>
// Menú de cuenta del mapa. Se carga solo con sesión iniciada, para no sumar peso a la visita anónima.
import Vue from 'vue';
import VTooltip from 'v-tooltip';
import MpDropdownMenu from '@/map/components/controls/mpDropdownMenu';
import authentication from '@/common/js/authentication';
import '@/common/styles/tokens.css';
import '@/common/styles/popovers.css';
import '@/common/styles/buttons.css';
import '@/map/styles/menus.css';

Vue.use(VTooltip);

export default {
	name: 'AccountMenu',
	components: { MpDropdownMenu },
	props: {
		user: { type: Object, required: true }
	},
	computed: {
		items() {
			const items = [{ label: 'Mis cartografías', key: 'BACKOFFICE', href: window.mainHost + '/users' }];
			if (['A', 'E', 'L'].includes(this.user.Privileges)) {
				items.push({ label: 'Administración', key: 'ADMIN', href: window.mainHost + '/admins' });
			}
			items.push({ separator: true });
			items.push({ label: 'Cerrar sesión', key: 'LOGOFF' });
			return items;
		},
		fullName() {
			return ((this.user.Firstname || '') + ' ' + (this.user.Lastname || '')).trim();
		},
		tooltip() {
			if (this.fullName === '') {
				return this.user.User;
			}
			return this.fullName + '\n' + this.user.User;
		},
		initials() {
			const first = (this.user.Firstname || this.user.User || '?').trim();
			const last = (this.user.Lastname || '').trim();
			return (first.charAt(0) + last.charAt(0)).toUpperCase();
		}
	},
	methods: {
		selected(item) {
			if (item.key === 'BACKOFFICE') {
				authentication.redirectBackoffice();
			} else if (item.key === 'ADMIN') {
				authentication.redirectAdmin();
			} else if (item.key === 'LOGOFF') {
				authentication.logoff();
			}
		}
	}
};
</script>

<style>
	/* El menú se monta en body, fuera de .ct-site, y el sitio no carga la tipografía base del mapa. */
	.tooltipInPopup .mp-menu {
		font-family: Figtree, 'Segoe UI', sans-serif;
		color: #333333;
	}

	.tooltipInPopup .mp-menu > li > a {
		text-decoration: none;
	}
</style>

<style scoped>
	.ct-avatar {
		width: 40px;
		height: 40px;
		margin: -5px;
		border-radius: 50%;
		object-fit: cover;
		display: grid;
		place-items: center;
		background: #0b3b48;
		color: #ffffff;
		font-size: 15px;
		font-weight: 700;
	}
</style>
