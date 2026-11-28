// Doble de prueba de axiosClient: registra los envíos y permite simular una falla del servidor.
const double = {
	posts: [],
	failNext: false,
	postPromise(url, args, errorAction) {
		double.posts.push({ url: url, args: args, errorAction: errorAction });
		if (double.failNext) {
			double.failNext = false;
			return Promise.reject(new Error('falla simulada'));
		}
		return Promise.resolve('OK');
	},
	reset() {
		double.posts = [];
		double.failNext = false;
	}
};
module.exports = double;
