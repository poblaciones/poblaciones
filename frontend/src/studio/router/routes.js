import Layout from '../views/Layout.vue';

export default [
	{ path: '', redirect: '/home' },
	{ path: '/home', alias: ['/videos', '/news', '/pages', '/links', '/redirects', '/statistics', '/places'], component: Layout },
	{ path: '*', redirect: '/home' }
];
