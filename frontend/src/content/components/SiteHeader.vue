<template>
	<header class="ct-header">
		<div class="ct-header-inner">
			<router-link class="ct-brand" to="/" aria-label="Poblaciones, inicio">
				<img v-if="logoAddress" :src="logoAddress" alt="Poblaciones">
				<template v-else>POBLACIONES</template>
			</router-link>
			<SearchBox />
			<nav class="ct-access">
				<a class="ct-button" :href="mapUrl" target="_blank" rel="noopener">Abrir el mapa</a>
				<router-link class="ct-button ct-light" to="/catalogo">Catálogo</router-link>
				<AccountMenu v-if="user" :user="user" />
				<a v-else-if="account" class="ct-button ct-light" :href="loginUrl" @click="rememberCurrentPage">Ingresar<span class="ct-wide-only"> / Registrarse</span></a>
			</nav>
			<MobileMenu :user="user" :shows-login="Boolean(account)" :login-url="loginUrl" :map-url="mapUrl" />
		</div>
	</header>
</template>

<script>
import site from '../classes/site';
import SearchBox from './SearchBox.vue';
import MobileMenu from './MobileMenu.vue';
import redirectLogin from '@/common/js/redirectLogin';

export default {
	name: 'SiteHeader',
	components: { SearchBox, MobileMenu, AccountMenu: () => import('./AccountMenu.vue') },
	data() {
		return { loginUrl: '#' };
	},
	computed: {
		logoAddress() {
			const logo = site.configuration.Links.find((link) => link.Block === 'header_logo');
			if (logo) {
				return site.media.url(logo.Icon);
			}
			return null;
		},
		account() {
			return site.account;
		},
		user() {
			if (this.account && this.account.User && this.account.User.Logged) {
				return this.account.User;
			}
			return null;
		},
		mapUrl() {
			return window.host + '/map/';
		}
	},
	watch: {
		account() {
			this.rememberCurrentPage();
		}
	},
	mounted() {
		if (this.account) {
			this.rememberCurrentPage();
		}
	},
	methods: {
		// El ingreso vuelve a la página en la que se estaba.
		rememberCurrentPage() {
			this.loginUrl = redirectLogin.loginUrl(window.location.href);
		}
	}
};
</script>
