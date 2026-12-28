import Vue from 'vue';
import Db from './classes/Db';
import Context from './classes/Context';
import App from './App';
import router from './router/router';

import CommonBootstrap from '@/common/classes/CommonBootstrap';

CommonBootstrap.Init(Vue);

window.Db = new Db();

const sharedObject = new Context();
const holder = new Vue({ data: { sharedObject } });
window.Context = holder.sharedObject;

new Vue({
	el: '#wrapper',
	router,
	store: window.Context.CreateStore(),
	template: '<App/>',
	components: { App }
});
