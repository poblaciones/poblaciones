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
					<md-tabs md-sync-route>
						<md-tab class="transparentTab" id="home-tab" to="/home" :md-active="isPath('/home')" md-label="Inicio">
							<home v-if="isPath('/home')"></home>
						</md-tab>

						<md-tab class="transparentTab" id="videos-tab" to="/videos" :md-active="isPath('/videos')" md-label="Videos">
							<videos v-if="isPath('/videos')"></videos>
						</md-tab>

						<md-tab class="transparentTab" id="news-tab" to="/news" :md-active="isPath('/news')" md-label="Novedades">
							<pages v-if="isPath('/news')" key="news" content-type="N"></pages>
						</md-tab>

						<md-tab class="transparentTab" id="pages-tab" to="/pages" :md-active="isPath('/pages')" md-label="Páginas">
							<pages v-if="isPath('/pages')" key="pages" content-type="T"></pages>
						</md-tab>

						<md-tab class="transparentTab" id="links-tab" to="/links" :md-active="isPath('/links')" md-label="Enlaces">
							<links v-if="isPath('/links')"></links>
						</md-tab>

						<md-tab class="transparentTab" id="redirects-tab" to="/redirects" :md-active="isPath('/redirects')" md-label="Redirecciones">
							<redirects v-if="isPath('/redirects')"></redirects>
						</md-tab>

						<md-tab class="transparentTab" id="places-tab" to="/places" :md-active="isPath('/places')" md-label="Lugares">
							<places v-if="isPath('/places')"></places>
						</md-tab>

						<md-tab class="transparentTab" id="slides-tab" to="/slides" :md-active="isPath('/slides')" md-label="Láminas">
							<slides v-if="isPath('/slides')"></slides>
						</md-tab>

						<md-tab class="transparentTab" id="videographies-tab" to="/videographies" :md-active="isPath('/videographies')" md-label="Videografías">
							<videographies v-if="isPath('/videographies')"></videographies>
						</md-tab>

						<md-tab class="transparentTab" id="statistics-tab" to="/statistics" :md-active="isPath('/statistics')" md-label="Estadísticas">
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
			Videographies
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
