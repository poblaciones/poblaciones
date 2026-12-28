import Vue from 'vue';
import Vuex from 'vuex';

export default Context;

function Context() {
	this.User = null;
	this.Configuration = null;
	this.CurrentWork = null;
	this.ErrorSignaled = { value: 0 };
}

// authentication.loadHeaderBar lo invoca en todos los sitios de administración; acá no hay catálogos que preparar.
Context.prototype.Initialize = function () {
};

Context.prototype.CreateStore = function () {
	Vue.use(Vuex);
	return new Vuex.Store({
		modules: {},
	});
};

Context.prototype.IsAdmin = function () {
	return this.User.Privileges === 'A';
};

Context.prototype.CanAccessAdminSite = function () {
	return this.User.Privileges === 'A' || this.User.Privileges === 'E' || this.User.Privileges === 'L';
};
