import Api from './Api';

// La misma institución firma muchas piezas: su imagen se pide una sola vez.
const requests = new Map();

/** «author»: WorkId e ImageId. */
export function loadInstitutionImage(author) {
	if (!requests.has(author.ImageId)) {
		const request = Api.getInstitutionImage(author.WorkId, author.ImageId);
		request.catch(() => requests.delete(author.ImageId));
		requests.set(author.ImageId, request);
	}
	return requests.get(author.ImageId);
}
