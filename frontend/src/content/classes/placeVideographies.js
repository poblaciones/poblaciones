import Api from './Api';

// No dependen del año de los datos: al cambiarlo en la ficha se muestran sin pedirlas de nuevo.
const requestsByPlace = new Map();

/** Videografías del lugar, con la general primero. Varios componentes comparten un mismo pedido. */
export function loadPlaceVideographies(placeId) {
	if (!requestsByPlace.has(placeId)) {
		const request = Api.getPlaceVideographies(placeId).then((result) => generalFirst(result.Videographies));
		request.catch(() => requestsByPlace.delete(placeId));
		requestsByPlace.set(placeId, request);
	}
	return requestsByPlace.get(placeId);
}

function generalFirst(videographies) {
	const general = videographies.filter((videography) => videography.IsGeneral);
	const byTopic = videographies.filter((videography) => !videography.IsGeneral);
	return general.concat(byTopic);
}
