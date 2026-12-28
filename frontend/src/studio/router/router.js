import VueRouter from 'vue-router';
import routes from './routes';

export default new VueRouter({
	scrollBehavior: () => ({ y: 0 }),
	routes: routes
});
