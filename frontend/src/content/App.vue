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
		</template>
		<p v-else-if="hasFailed" class="ct-message">No fue posible conectar con el servidor.</p>
	</div>
</template>

<script>
import site from './classes/site';
import Api from './classes/Api';
import { createMediaLocator } from './classes/media';
import { startAnalytics } from './classes/analytics';
import SiteHeader from './components/SiteHeader.vue';
import SiteFooter from './components/SiteFooter.vue';

export default {
	name: 'App',
	components: { SiteHeader, SiteFooter },
	data() {
		return { hasFailed: false };
	},
	computed: {
		isReady() {
			return site.configuration !== null;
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
		loadAccount() {
			window.mainHost = window.location.origin;
			Api.getAccount().then((account) => {
				if (account.MainServer) {
					window.mainHost = account.MainServer;
				}
				site.account = account;
			});
		}
	}
};
</script>
