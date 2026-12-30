<template>
	<div class="ct-wrap ct-message ct-restricted">
		<p>Este sitio todavía no está abierto al público: solo pueden verlo quienes lo administran.</p>
		<p v-if="userName">La cuenta {{ userName }} no tiene esos permisos.</p>
		<p>
			<a v-if="!userName" class="ct-button" :href="loginUrl">Ingresar</a>
			<a class="ct-button ct-light" :href="mapUrl">Abrir el mapa</a>
		</p>
	</div>
</template>

<script>
import redirectLogin from '@/common/js/redirectLogin';

export default {
	name: 'RestrictedAccess',
	props: {
		/** La cuenta de la sesión, o nula si no se pudo consultar. */
		account: { type: Object, default: null }
	},
	computed: {
		userName() {
			if (this.account && this.account.User && this.account.User.Logged) {
				return this.account.User.User;
			}
			return null;
		},
		loginUrl() {
			return redirectLogin.loginUrl(window.location.href);
		},
		mapUrl() {
			return window.host + '/map/';
		}
	}
};
</script>
