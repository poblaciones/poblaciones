<template>
	<footer class="ct-footer">
		<div class="ct-wrap ct-footer-columns">
			<div>
				<strong>Poblaciones</strong>
				<p>Plataforma abierta de datos espaciales</p>
				<div class="ct-logos">
					<template v-for="logo in block('footer_logo')">
						<SiteLink v-if="logo.Url" :key="logo.Caption" :url="logo.Url">
							<img :src="logoAddress(logo)" :alt="logo.Caption">
						</SiteLink>
						<img v-else :key="logo.Caption" :src="logoAddress(logo)" :alt="logo.Caption">
					</template>
				</div>
			</div>
			<div v-for="name in columns" :key="name">
				<SiteLink v-for="link in block(name)" :key="link.Caption" :url="link.Url"
					:class="{ 'ct-wide-only': !isForPhones(link) }">{{ link.Caption }}</SiteLink>
			</div>
		</div>
		<div class="ct-wrap ct-footer-legal">
			Datos: Creative Commons BY 4.0. Código: GNU GPL v3.0.
			<router-link to="/terminos">Términos y condiciones</router-link>
			<router-link to="/privacidad">Privacidad</router-link>
		</div>
	</footer>
</template>

<script>
import site from '../classes/site';
import { isForPhones } from '../classes/siteLinks';
import SiteLink from './SiteLink.vue';

export default {
	name: 'SiteFooter',
	components: { SiteLink },
	data() {
		return { columns: ['footer_site', 'footer_data', 'footer_social'] };
	},
	methods: {
		block(name) {
			return site.configuration.Links.filter((link) => link.Block === name);
		},
		isForPhones(link) {
			return isForPhones(link);
		},
		logoAddress(logo) {
			return site.media.url(logo.Icon);
		}
	}
};
</script>
