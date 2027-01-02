import axios from 'axios';
import session from '@/common/framework/session';

export default {
	// Con la firma en la dirección, la respuesta se guarda en caché hasta la próxima edición.
	signature: 0,
	// El sitio solo lo ven quienes lo administran: todos los pedidos van con la sesión.
	isRestricted: false,

	getConfiguration() {
		return this.get('/services/content/GetConfiguration', {});
	},
	getVideos(filters, offset) {
		const params = { offset: offset, w: this.signature };
		if (filters.type) {
			params.type = filters.type;
		}
		if (filters.topic) {
			params.topic = filters.topic;
		}
		if (filters.vertical !== undefined) {
			params.vertical = Number(filters.vertical);
		}
		return this.get('/services/content/GetVideos', params);
	},
	getTopicWorks(topicSlug, offset) {
		return this.get('/services/content/GetTopicWorks', { topic: topicSlug, offset: offset, w: this.signature });
	},
	getVideo(slug) {
		return this.get('/services/content/GetVideo', { slug: slug, w: this.signature });
	},
	getNews() {
		return this.get('/services/content/GetPages', { w: this.signature });
	},
	getPage(type, slug) {
		return this.get('/services/content/GetPage', { type: type, slug: slug, w: this.signature });
	},
	getSlides(isNextDay, today) {
		// El día en la dirección evita que quede en caché la selección del anterior.
		const params = { w: this.signature, d: today };
		if (isNextDay) {
			params.next = 1;
		}
		return this.get('/services/content/GetSlides', params);
	},
	getSlide(id) {
		return this.get('/services/content/GetSlide', { id: id, w: this.signature });
	},
	getTimeline() {
		return this.get('/services/content/GetTimeline', { w: this.signature });
	},
	getViewerQueue(kind, id) {
		return this.get('/services/content/GetViewerQueue', { kind: kind, id: id });
	},
	/** «piece»: kind, id y, en las videografías, topic. */
	getReelInfo(piece) {
		return this.get('/services/content/GetReelInfo', piece);
	},
	/** El servicio entrega el texto de una dirección «data:», que se usa como origen de la imagen. */
	getInstitutionImage(workId, imageId) {
		return this.get('/services/works/GetInstitutionWatermark', { w: workId, iwmid: imageId });
	},
	setLike(piece, visitor, liked) {
		const url = window.host + '/services/content/SetLike';
		const body = new URLSearchParams({ ...piece, visitor: visitor, liked: Number(liked) });
		return axios.post(url, body, session.AddSession(url, {})).then(function (response) {
			session.ReceiveSession(url, response);
			session.ReceiveErrorHeader(response);
			return response.data;
		});
	},
	getDailyVideographies() {
		return this.get('/services/content/GetDailyVideographies', {});
	},
	getPlaceVideographies(placeId) {
		return this.get('/services/content/GetPlaceVideographies', { id: placeId });
	},
	getCoverImages(hashes) {
		return this.get('/services/content/GetCoverImages', { items: '[' + hashes.join(',') + ']', w: this.signature });
	},
	/** Los datos para dibujar una carátula en el navegador. */
	getVideographyDrawing(placeId, topic) {
		return this.get('/services/content/GetVideographyCovers', { items: placeId + ':' + topic, draw: 1 });
	},
	getVideographyScript(placeId, topic, hash) {
		const params = { id: placeId, topic: topic, w: this.signature };
		// Con la huella en la dirección, el guion se guarda en caché del navegador.
		if (hash) {
			params.h = hash;
		}
		return this.get('/services/content/GetVideographyScript', params);
	},
	getSuggestions(page, id) {
		return this.get('/services/content/GetSuggestions', { p: page, id: id, w: this.signature });
	},
	getRecent() {
		return this.get('/services/content/GetRecent', { w: this.signature });
	},
	getPlace(id, edition) {
		const params = { id: id, w: this.signature };
		if (edition) {
			params.edition = edition;
		}
		return this.get('/services/content/GetPlace', params);
	},
	getPlaceList(level, id, edition) {
		const params = { level: level, id: id, w: this.signature };
		if (edition) {
			params.edition = edition;
		}
		return this.get('/services/content/GetPlaceList', params);
	},
	getCountryShapes() {
		return this.get('/services/content/GetCountryShapes', { w: this.signature });
	},
	getWork(id) {
		return this.getWithSession('/services/content/GetWork', { id: id });
	},
	getWorkMetricTable(id, metricId, choice) {
		return this.getWithSession('/services/content/GetWorkMetricTable', { id: id, metric: metricId, ...choice });
	},
	getBoundary(id, versionId) {
		const params = { id: id };
		if (versionId) {
			params.version = versionId;
		}
		return this.getWithSession('/services/content/GetBoundary', params);
	},
	getAuthor(slug) {
		return this.get('/services/content/GetAuthor', { slug: slug, w: this.signature });
	},
	getInstitution(slug) {
		return this.get('/services/content/GetInstitution', { slug: slug, w: this.signature });
	},
	search(text, isSuggestion) {
		const params = { q: text };
		if (isSuggestion) {
			params.suggest = 1;
		}
		return this.get('/services/content/Search', params);
	},
	getCatalogIndicators() {
		// «w» con un valor distinto de -1 permite guardar la respuesta en caché.
		return this.get('/services/metrics/GetFabIndicators', { w: 1 });
	},
	getCatalogBoundaries() {
		return this.get('/services/metrics/GetFabBoundaryVersions', { w: 1 });
	},
	getSelectedMetric(metricId) {
		return this.getWithSession('/services/metrics/GetSelectedMetric', { l: metricId });
	},
	// Las cartografías privadas solo se entregan a quien inició sesión.
	getWithSession(service, params) {
		const url = window.host + service;
		return axios.get(url, session.AddSession(url, { params: params })).then(function (response) {
			session.ReceiveSession(url, response);
			session.ReceiveErrorHeader(response);
			return response.data;
		});
	},
	getAccount() {
		const url = window.host + '/services/backoffice/GetConfiguration';
		return axios.get(url, session.AddSession(url, {})).then(function (response) {
			session.ReceiveSession(url, response);
			return response.data;
		});
	},
	getContactForm() {
		return this.getWithSession('/services/content/GetContactForm', {});
	},
	sendContactMessage(fields) {
		const url = window.host + '/services/content/SendContactMessage';
		return axios.post(url, new URLSearchParams(fields), session.AddSession(url, {})).then(function (response) {
			session.ReceiveSession(url, response);
			return response.data;
		});
	},
	/** El texto que el servidor destinó a la persona, o null si la falla es de otra clase. */
	publicMessage(failure) {
		if (!failure.response || !failure.response.headers['error-header']) {
			return null;
		}
		// En desarrollo el texto llega en la cabecera; en producción, en el cuerpo.
		const header = decodeURIComponent(failure.response.headers['error-header']);
		if (header.startsWith('[PD-E]:')) {
			return header.substring(7);
		}
		return failure.response.data;
	},
	syncSeen(items) {
		const url = window.host + '/services/content/SyncSeen';
		const body = new URLSearchParams({ items: JSON.stringify(items) });
		return axios.post(url, body, session.AddSession(url, {})).then(function (response) {
			session.ReceiveSession(url, response);
			session.ReceiveErrorHeader(response);
			return response.data;
		});
	},
	registerUse(videoId, event, fraction) {
		const url = window.host + '/services/content/RegisterUse';
		return axios.post(url, useBody(videoId, event, fraction), session.AddSession(url, {}));
	},
	// Al abandonar la página un pedido común se cancela.
	registerUseOnExit(videoId, event, fraction) {
		navigator.sendBeacon(window.host + '/services/content/RegisterUse', useBody(videoId, event, fraction));
	},
	get(service, params) {
		const url = window.host + service;
		let options = { params: params };
		if (this.isRestricted) {
			// No se llama a ReceiveSession: una respuesta en caché repondría una sesión anterior.
			options = session.AddSession(url, options);
		}
		return axios.get(url, options).then(function (response) {
			session.ReceiveErrorHeader(response);
			return response.data;
		});
	}
};

function useBody(videoId, event, fraction) {
	return new URLSearchParams({ videoId: videoId, event: event, fraction: fraction });
}
