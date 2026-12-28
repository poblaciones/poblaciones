// Debe coincidir con services/src/services/content/ContentRoutes.php.
import NotFoundPage from '../pages/NotFoundPage.vue';
import HomePage from '../pages/HomePage.vue';
import ListingPage from '../pages/ListingPage.vue';
import VideoPage from '../pages/VideoPage.vue';
import NewsRoute from '../pages/NewsRoute.vue';
import TextPage from '../pages/TextPage.vue';
import PlacePage from '../pages/PlacePage.vue';
import PlaceListPage from '../pages/PlaceListPage.vue';
import WorkPage from '../pages/WorkPage.vue';
import BoundaryPage from '../pages/BoundaryPage.vue';
import PersonPage from '../pages/PersonPage.vue';
import SearchPage from '../pages/SearchPage.vue';
import CatalogPage from '../pages/CatalogPage.vue';
import TimelinePage from '../pages/TimelinePage.vue';
import ContactPage from '../pages/ContactPage.vue';
import SubscribePage from '../pages/SubscribePage.vue';
import PreviewPage from '../pages/PreviewPage.vue';

function page(name, path, title, component) {
	return {
		name: name,
		path: path,
		component: component,
		meta: { title: title },
		pathToRegexpOptions: { sensitive: true }
	};
}

export default [
	page('home', '/', 'Inicio', HomePage),
	page('work', '/cartografia/:id(\\d+)', 'Cartografía', WorkPage),
	page('boundary', '/delimitacion/:id(\\d+)', 'Delimitación', BoundaryPage),
	page('place', '/lugar/:id(\\d+)/:first?/:second?', 'Lugar', PlacePage),
	page('placeList', '/lugares/:level/:id(\\d+)/:edition?', 'Lugares', PlaceListPage),
	page('video', '/video/:slug', 'Video', VideoPage),
	page('topic', '/tema/:slug', 'Tema', ListingPage),
	page('collection', '/explorar/:collection', 'Explorar', ListingPage),
	page('author', '/autor/:slug', 'Autor', PersonPage),
	page('institution', '/institucion/:slug', 'Institución', PersonPage),
	page('search', '/buscar', 'Resultados', SearchPage),
	page('catalog', '/catalogo/:section(delimitaciones)?', 'Catálogo', CatalogPage),
	page('timeline', '/linea-de-tiempo', 'Línea de tiempo', TimelinePage),
	page('news', '/novedades/:slug?', 'Novedades', NewsRoute),
	// La institucional es una página de texto cuya dirección no lleva parámetro.
	{ ...page('institutional', '/institucional', 'Institucional', TextPage), meta: { title: 'Institucional', slug: 'institucional' } },
	page('contact', '/contacto', 'Contacto', ContactPage),
	page('subscribe', '/suscribirse', 'Suscribirse', SubscribePage),
	page('preview', '/vista-previa', 'Vista previa', PreviewPage),
	// Va última: toma cualquier segmento que no haya coincidido antes.
	page('textPage', '/:slug([a-z0-9-]+)', 'Página', TextPage),
	{ name: 'notFound', path: '*', component: NotFoundPage, meta: { title: 'Página no encontrada' } }
];
