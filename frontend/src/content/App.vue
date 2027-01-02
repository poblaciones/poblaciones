<template>
	<div class="ct-site">
		<template v-if="isReady">
			<SiteHeader />
			<main>
				<keep-alive :max="8">
					<router-view :key="$route.path" />
				</keep-alive>
			</main>
			<SiteFooter />
			<VerticalViewer v-if="viewer.isOpen" />
			<button v-if="viewer.isAway && !viewer.isOpen" type="button" class="ct-resume" @click="resume">▶ Volver al video</button>
		</template>
		<RestrictedAccess v-else-if="isForbidden" :account="account" />
		<p v-else-if="hasFailed" class="ct-message">No fue posible conectar con el servidor.</p>
	</div>
</template>

<script>
import { syncWithAccount } from './classes/seen';
import site from './classes/site';
import Api from './classes/Api';
import { createMediaLocator } from './classes/media';
import { startAnalytics } from './classes/analytics';
import { watchMediaElements } from './classes/playback';
import { viewer, followRoute, resumeViewer } from './classes/viewer';
import SiteHeader from './components/SiteHeader.vue';
import SiteFooter from './components/SiteFooter.vue';
import RestrictedAccess from './components/RestrictedAccess.vue';

export default {
	name: 'App',
	components: { SiteHeader, SiteFooter, RestrictedAccess, VerticalViewer: () => import('./components/VerticalViewer.vue') },
	data() {
		return { hasFailed: false, isForbidden: false, viewer: viewer };
	},
	computed: {
		isReady() {
			return site.configuration !== null;
		},
		account() {
			return site.account;
		}
	},
	watch: {
		$route(route) {
			followRoute(route);
		}
	},
	created() {
		watchMediaElements(document);
		if (Api.isRestricted) {
			// Primero la sesión, que puede renovarse al consultarla, y después los datos que la exigen.
			this.loadAccount().finally(this.loadConfiguration);
		} else {
			this.loadConfiguration();
			this.loadAccount();
		}
	},
	methods: {
		loadConfiguration() {
			Api.getConfiguration().then((configuration) => {
				// Sin firma las respuestas no se guardan en caché: el permiso se verifica en cada pedido.
				if (!Api.isRestricted) {
					Api.signature = configuration.Signature;
				}
				site.media = createMediaLocator(window.host, configuration.MediaUrl, configuration.MediaMirrorUrls);
				site.configuration = configuration;
				startAnalytics(configuration.GoogleAnalyticsKey, this.$router);
			}).catch((error) => {
				if (error.response && error.response.status === 403) {
					this.isForbidden = true;
				} else {
					this.hasFailed = true;
					throw error;
				}
			});
		},
		resume() {
			resumeViewer(this.$router);
		},
		loadAccount() {
			window.mainHost = window.location.origin;
			return Api.getAccount().then((account) => {
				if (account.MainServer) {
					window.mainHost = account.MainServer;
				}
				site.account = account;
				syncWithAccount();
			});
		}
	}
};
</script>
