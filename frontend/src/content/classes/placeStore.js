// Las fichas ya pedidas se dibujan sin espera: la transición entre lugares necesita que la
// página de destino esté completa en el momento en que se muestra.
import Api from './Api';

const places = new Map();
const MAX_KEPT = 30;

function keyOf(id, edition) {
	return id + '/' + (edition || '');
}

export default {
	get(id, edition) {
		return places.get(keyOf(id, edition)) || null;
	},
	load(id, edition) {
		const stored = this.get(id, edition);
		if (stored) {
			return Promise.resolve(stored);
		}
		return Api.getPlace(id, edition).then(function (place) {
			places.set(keyOf(id, edition), place);
			if (places.size > MAX_KEPT) {
				places.delete(places.keys().next().value);
			}
			return place;
		});
	}
};
