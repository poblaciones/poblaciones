const axiosClient = require('@/common/js/axiosClient');

// Preferencias del usuario autenticado, guardadas en el servidor (user_setting) y recibidas en user.Settings al abrir la página.
// Las usan el BackOffice y el visor; cada uno indica su ruta de escritura.
module.exports = {
	Get(user, key, defaultValue) {
		var value = user.Settings[key];
		if (value !== undefined) {
			return value;
		}
		return defaultValue;
	},

	// Actualiza el valor local de inmediato y lo guarda; si el servidor falla, vuelve al anterior y propaga el error.
	// Sin cambios no hace nada. Devuelve la promesa de guardado, o undefined si no hubo nada que guardar.
	Set(user, url, key, value) {
		var previous = user.Settings[key];
		if (previous === value) {
			return undefined;
		}
		user.Settings[key] = value;
		return axiosClient.postPromise(window.host + url, { k: key, v: JSON.stringify(value) },
			'guardar la preferencia de usuario').catch(function (error) {
			user.Settings[key] = previous;
			throw error;
		});
	}
};
