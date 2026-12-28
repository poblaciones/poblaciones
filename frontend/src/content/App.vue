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
		<p v-else-if="hasFailed" class="ct-message">No fue posible conectar con el servidor.</p>
	</div>
</template>

<script>
import { syncWithAccount } from './classes/seen';
import site from './classes/site';
import Api from './classes/Api';
import { createMediaLocator } from './classes/media';
import { startAnalytics } from './classes/analytics';
import { viewer, followRoute, resumeViewer } from './classes/viewer';
import SiteHeader from './components/SiteHeader.vue';
import SiteFooter from './components/SiteFooter.vue';

export default {
	name: 'App',
	components: { SiteHeader, SiteFooter, VerticalViewer: () => import('./components/VerticalViewer.vue') },
	data() {
		return { hasFailed: false, viewer: viewer };
	},
	computed: {
		isReady() {
			return site.configuration !== null;
		}
	},
	watch: {
		$route(route) {
			followRoute(route);
		}
	},
	created() {
		Api.getConfiguration().then((configuration) => {
			Api.signature = configuration.Signature;
			site.media = createMediaLocator(window.host, configuration.MediaUrl, configuration.MediaMirrorUrls);
			site.configuration = configuration;
			startAnalytics(configuration.GoogleAnalyticsKey, this.$router);
		}).catch((error) => {
			this.hasFailed = true;
			throw error;
		});
		this.loadAccount();
	},
	methods: {
		resume() {
			resumeViewer(this.$router);
		},
		loadAccount() {
			window.mainHost = window.location.origin;
			Api.getAccount().then((account) => {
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
