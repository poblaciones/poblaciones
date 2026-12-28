import Layout from '../views/Layout.vue';

export default [
	{ path: '', redirect: '/home' },
	{ path: '/home', alias: ['/videos', '/news', '/pages', '/links', '/redirects', '/statistics', '/places', '/slides', '/videographies'], component: Layout },
	{ path: '*', redirect: '/home' }
];
