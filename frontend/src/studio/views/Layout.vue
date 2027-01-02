<template>
	<div>
		<TopWelcome current="studio" :offerAdminLink="true" />
		<invoker ref="invoker">
		</invoker>

		<div class="app-singlebar app-container">
			<p v-if="!isAdmin" class="noPermission">
				El usuario actual no posee los permisos suficientes para administrar los contenidos.
			</p>
			<div v-else class="md-layout">
				<div class="md-layout-item md-size-90 md-small-size-100">
					<md-tabs v-scrollable-tabs md-sync-route>
						<md-tab class="transparentTab" id="home-tab" to="/home" :md-active="isPath('/home')" md-label="Inicio">
							<section-help v-if="isPath('/home')">Espacio que ocupan los videos y las imágenes, y elementos que esperan revisión.</section-help>
							<home v-if="isPath('/home')"></home>
						</md-tab>

						<md-tab class="transparentTab" id="videos-tab" to="/videos" :md-active="isPath('/videos')" md-label="Videos">
							<section-help v-if="isPath('/videos')">Videos tutoriales y de difusión que publica el sitio. Aquí se cargan, se clasifican por tipo y tema y se publican.</section-help>
							<videos v-if="isPath('/videos')"></videos>
						</md-tab>

						<md-tab class="transparentTab" id="news-tab" to="/news" :md-active="isPath('/news')" md-label="Novedades">
							<section-help v-if="isPath('/news')">Notas que el sitio publica en su sección de novedades. Pueden presentar una cartografía, que se abre desde la nota.</section-help>
							<pages v-if="isPath('/news')" key="news" content-type="N"></pages>
						</md-tab>

						<md-tab class="transparentTab" id="pages-tab" to="/pages" :md-active="isPath('/pages')" md-label="Páginas">
							<section-help v-if="isPath('/pages')">Páginas de texto del sitio, como las de privacidad o términos y condiciones.</section-help>
							<pages v-if="isPath('/pages')" key="pages" content-type="T"></pages>
						</md-tab>

						<md-tab class="transparentTab" id="links-tab" to="/links" :md-active="isPath('/links')" md-label="Enlaces">
							<section-help v-if="isPath('/links')">Enlaces del encabezado, del pie y de los bloques del sitio. Elija el bloque para ver y editar los suyos.</section-help>
							<links v-if="isPath('/links')"></links>
						</md-tab>

						<md-tab class="transparentTab" id="redirects-tab" to="/redirects" :md-active="isPath('/redirects')" md-label="Redirecciones">
							<section-help v-if="isPath('/redirects')">Direcciones anteriores y la dirección a la que hoy deben llevar, para que los enlaces ya publicados sigan funcionando.</section-help>
							<redirects v-if="isPath('/redirects')"></redirects>
						</md-tab>

						<md-tab class="transparentTab" id="places-tab" to="/places" :md-active="isPath('/places')" md-label="Lugares">
							<places v-if="isPath('/places')"></places>
						</md-tab>

						<md-tab class="transparentTab" id="slides-tab" to="/slides" :md-active="isPath('/slides')" md-label="Láminas">
							<section-help v-if="isPath('/slides')">Cifras destacadas, propuestas a partir de las cartografías, que se muestran en la portada del sitio. Solo se publican las aprobadas.</section-help>
							<slides v-if="isPath('/slides')"></slides>
						</md-tab>

						<md-tab class="transparentTab" id="videographies-tab" to="/videographies" :md-active="isPath('/videographies')" md-label="Videografías">
							<videographies v-if="isPath('/videographies')"></videographies>
						</md-tab>

						<md-tab class="transparentTab" id="statistics-tab" to="/statistics" :md-active="isPath('/statistics')" md-label="Estadísticas">
							<section-help v-if="isPath('/statistics')">Uso del sitio en cada mes: lo más visto y lo más buscado. Es información de consulta.</section-help>
							<statistics v-if="isPath('/statistics')"></statistics>
						</md-tab>
					</md-tabs>
				</div>
			</div>
		</div>
	</div>
</template>

<script>
	import TopWelcome from '@/common/widgets/TopWelcome';
	import Home from './Home/Home';
	import Videos from './Videos/Videos';
	import Pages from './Pages/Pages';
	import Links from './Links/Links';
	import Redirects from './Links/Redirects';
	import Statistics from './Statistics/Statistics';
	import Places from './Places/Places';
	import Slides from './Slides/Slides';
	import Videographies from './Videographies/Videographies';
	import SectionHelp from '../components/SectionHelp';

	export default {
		name: 'Layout',
		components: {
			TopWelcome,
			Home,
			Videos,
			Pages,
			Links,
			Redirects,
			Statistics,
			Places,
			Slides,
			Videographies,
			SectionHelp
		},
		computed: {
			isAdmin() {
				return window.Context.IsAdmin();
			}
		},
		mounted() {
			document.title = 'Poblaciones - Contenidos';
		},
		methods: {
			isPath(path) {
				return this.$route.path === path;
			}
		}
	};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.transparentTab {
		background-color: #fafafa;
		padding: 4px;
	}

	.noPermission {
		padding: 24px;
	}
</style>
