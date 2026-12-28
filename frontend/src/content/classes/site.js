// Estado compartido del sitio. Alcanza con Vue.observable: no hace falta Vuex.
import Vue from 'vue';

export default Vue.observable({
	configuration: null,
	media: null,
	account: null,
	// Al pasar de un lugar a otro desde una tarjeta, la página no vuelve arriba.
	keepScroll: false
});
