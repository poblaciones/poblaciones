<template>
	<div class="ct-mobile-menu">
		<button type="button" class="ct-menu-button" :aria-expanded="String(isOpen)" aria-controls="ct-menu-panel"
			aria-label="Menú" @click="isOpen = !isOpen">
			<span></span><span></span><span></span>
		</button>
		<nav v-if="isOpen" id="ct-menu-panel" class="ct-menu-panel" aria-label="Menú" @click="closeOnLink">
			<a :href="mapUrl" target="_blank" rel="noopener">Abrir el mapa</a>
			<router-link to="/catalogo">Catálogo</router-link>
			<template v-if="user">
				<a :href="backofficeUrl">Mis cartografías</a>
				<a v-if="isAdministrator" :href="adminUrl">Administración</a>
				<a href="#" @click.prevent="logoff">Cerrar sesión</a>
			</template>
			<a v-else-if="showsLogin" :href="loginUrl">Ingresar / Registrarse</a>
			<hr>
			<SiteLink v-for="link in siteLinks" :key="link.Caption" :url="link.Url">{{ link.Caption }}</SiteLink>
		</nav>
	</div>
</template>

<script>
import site from '../classes/site';
import { isForPhones } from '../classes/siteLinks';
import SiteLink from './SiteLink.vue';

/** En pantallas angostas reemplaza a los botones del encabezado y suma los enlaces principales del pie. */
export default {
	name: 'MobileMenu',
	components: { SiteLink },
	props: {
		user: { type: Object, default: null },
		showsLogin: { type: Boolean, default: false },
		loginUrl: { type: String, required: true },
		mapUrl: { type: String, required: true }
	},
	data() {
		return { isOpen: false };
	},
	computed: {
		backofficeUrl() {
			return window.mainHost + '/users';
		},
		adminUrl() {
			return window.mainHost + '/admins';
		},
		isAdministrator() {
			return ['A', 'E', 'L'].includes(this.user.Privileges);
		},
		// «Catálogo» ya figura arriba.
		siteLinks() {
			return site.configuration.Links.filter((link) => ['footer_site', 'footer_data'].includes(link.Block)
				&& link.Url !== 'catalogo' && isForPhones(link));
		}
	},
	watch: {
		$route() {
			this.isOpen = false;
		}
	},
	mounted() {
		document.addEventListener('keydown', this.closeOnEscape);
	},
	beforeDestroy() {
		document.removeEventListener('keydown', this.closeOnEscape);
	},
	methods: {
		// Los enlaces externos no cambian la ruta.
		closeOnLink(event) {
			if (event.target.closest('a')) {
				this.isOpen = false;
			}
		},
		closeOnEscape(event) {
			if (event.key === 'Escape') {
				this.isOpen = false;
			}
		},
		logoff() {
			import('@/common/js/authentication').then((module) => module.default.logoff());
		}
	}
};
</script>
