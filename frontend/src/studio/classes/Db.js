import axiosClient from '@/common/js/axiosClient';
import session from '@/common/framework/session';
import err from '@/common/framework/err';
import DbAdminBase from '@/common/classes/DbAdminBase';
import axios from 'axios';

export default Db;

function Db() {
	DbAdminBase.call(this);
}

Db.prototype = Object.create(DbAdminBase.prototype);
Db.prototype.constructor = Db;

function serviceUrl(service) {
	return window.host + '/services/studio/' + service;
}

function get(service, args, action) {
	return axiosClient.getPromise(serviceUrl(service), args, action);
}

function post(service, args, action) {
	return axiosClient.postPromise(serviceUrl(service), args, action);
}

Db.prototype.GetSummary = function () {
	return get('GetSummary', {}, 'obtener el resumen de contenidos');
};

Db.prototype.GetStatistics = function (month) {
	const args = {};
	if (month) {
		args.month = month;
	}
	return get('GetStatistics', args, 'obtener las estadísticas');
};

Db.prototype.GetHistory = function (table, id) {
	return get('GetHistory', { table: table, id: id }, 'obtener los cambios anteriores');
};

Db.prototype.RestoreHistory = function (entryId) {
	return post('RestoreHistory', { entryId: entryId }, 'restaurar el cambio');
};

Db.prototype.GetLinks = function () {
	return get('GetLinks', {}, 'obtener los enlaces');
};

Db.prototype.UpdateLink = function (link) {
	return post('UpdateLink', { link: link }, 'guardar el enlace');
};

Db.prototype.DeleteLink = function (link) {
	return post('DeleteLink', { id: link.Id }, 'eliminar el enlace');
};

Db.prototype.SetLinksOrder = function (linkIds) {
	return post('SetLinksOrder', { ids: linkIds }, 'guardar el orden de los enlaces');
};

Db.prototype.GetRedirects = function () {
	return get('GetRedirects', {}, 'obtener las redirecciones');
};

Db.prototype.UpdateRedirect = function (redirect) {
	return post('UpdateRedirect', { redirect: redirect }, 'guardar la redirección');
};

Db.prototype.DeleteRedirect = function (redirect) {
	return post('DeleteRedirect', { id: redirect.Id }, 'eliminar la redirección');
};

Db.prototype.GetPages = function (type) {
	return get('GetPages', { type: type }, 'obtener las páginas');
};

Db.prototype.GetPage = function (id) {
	return get('GetPage', { id: id }, 'obtener la página');
};

Db.prototype.UpdatePage = function (page, image, removeImage) {
	return post('UpdatePage', { page: page, image: image, removeImage: removeImage }, 'guardar la página');
};

Db.prototype.UploadPageImage = function (image, name) {
	return post('UploadPageImage', { image: image, name: name }, 'subir la imagen');
};

Db.prototype.DeletePage = function (page) {
	return post('DeletePage', { id: page.Id }, 'eliminar la página');
};

Db.prototype.GetVideos = function () {
	return get('GetVideos', {}, 'obtener los videos');
};

Db.prototype.GetVideo = function (id) {
	return get('GetVideo', { id: id }, 'obtener el video');
};

Db.prototype.UpdateVideo = function (video) {
	return post('UpdateVideo', { video: video }, 'guardar el video');
};

Db.prototype.PublishVideos = function (videoIds) {
	return post('PublishVideos', { ids: videoIds }, 'publicar los videos');
};

Db.prototype.DeleteVideo = function (video) {
	return post('DeleteVideo', { id: video.Id }, 'eliminar el video');
};

Db.prototype.StartUpload = function () {
	return post('StartUpload', {}, 'iniciar la subida');
};

/** El offset permite reintentar un fragmento sin duplicarlo. */
Db.prototype.UploadChunk = function (bucketId, offset, chunk) {
	const url = serviceUrl('UploadChunk') + '?b=' + encodeURIComponent(bucketId) + '&offset=' + offset;
	const data = new FormData();
	data.append('file', chunk, 'video.mp4');
	const config = { headers: { 'Full-Url': document.location.href } };
	return axios.post(url, data, session.AddSession(url, config)).then(function (response) {
		session.ReceiveSession(url, response);
		return response.data;
	}, function (error) {
		err.errDialog('Post', 'subir el video', error);
		throw error;
	});
};

Db.prototype.CompleteUpload = function (videoId, bucketId, cover, metadata) {
	const args = { videoId: videoId, metadata: metadata };
	if (bucketId) {
		args.bucketId = bucketId;
	}
	if (cover) {
		args.cover = cover;
	}
	return post('CompleteUpload', args, 'completar la subida');
};

Db.prototype.GetLinkableSources = function (workIds, boundaryIds) {
	return get('GetLinkableSources', { workIds: workIds, boundaryIds: boundaryIds }, 'verificar las cartografías');
};

/** bucketId nulo: el archivo de video no cambió. cover nulo: se conserva la carátula. */
Db.prototype.ImportVideo = function (video, bucketId, cover, metadata, publish) {
	const args = { video: video, publish: publish };
	if (bucketId) {
		args.bucketId = bucketId;
		args.metadata = metadata;
	}
	if (cover) {
		args.cover = cover;
	}
	return post('ImportVideo', args, 'importar el video');
};

Db.prototype.GetStorageUsage = function () {
	return get('GetStorageUsage', {}, 'obtener el espacio usado');
};

Db.prototype.GetTopics = function () {
	return get('GetTopics', {}, 'obtener los temas');
};

Db.prototype.SearchSources = function (text) {
	return get('SearchSources', { text: text }, 'buscar cartografías y delimitaciones');
};

Db.prototype.GetVideoTypes = function () {
	return get('GetVideoTypes', {}, 'obtener los tipos de video');
};

Db.prototype.UpdateVideoType = function (type) {
	return post('UpdateVideoType', { type: type }, 'guardar el tipo de video');
};

Db.prototype.DeleteVideoType = function (type) {
	return post('DeleteVideoType', { id: type.Id }, 'eliminar el tipo de video');
};

Db.prototype.GetPlaceLevels = function () {
	return get('GetPlaceLevels', {}, 'obtener los niveles');
};

Db.prototype.SearchRegionItems = function (text) {
	return get('SearchRegionItems', { q: text }, 'buscar el lugar');
};

Db.prototype.UpdatePlaceLevel = function (level) {
	return post('UpdatePlaceLevel', { level: JSON.stringify(level) }, 'guardar el nivel');
};

Db.prototype.UpdatePlaceException = function (exception) {
	return post('UpdatePlaceException', { exception: JSON.stringify(exception) }, 'guardar la excepción');
};

Db.prototype.DeletePlaceException = function (exception) {
	return post('DeletePlaceException', { id: exception.Id }, 'eliminar la excepción');
};

Db.prototype.GetEditions = function () {
	return get('GetEditions', {}, 'obtener las ediciones');
};

Db.prototype.UpdateEdition = function (edition) {
	return post('UpdateEdition', { edition: JSON.stringify(edition) }, 'guardar la edición');
};

Db.prototype.DeleteEdition = function (edition) {
	return post('DeleteEdition', { id: edition.Id }, 'eliminar la edición');
};

Db.prototype.GetMeasures = function () {
	return get('GetMeasures', {}, 'obtener las medidas');
};

Db.prototype.SearchMetrics = function (text) {
	return get('SearchMetrics', { q: text }, 'buscar el indicador');
};

Db.prototype.UpdateMeasure = function (measure) {
	return post('UpdateMeasure', { measure: JSON.stringify(measure) }, 'guardar la medida');
};

Db.prototype.DeleteMeasure = function (measure) {
	return post('DeleteMeasure', { id: measure.Id }, 'eliminar la medida');
};

Db.prototype.GetMeasureSources = function (measureId) {
	return get('GetMeasureSources', { id: measureId }, 'obtener las variables de la medida');
};

Db.prototype.UpdateMeasureSources = function (cell) {
	return post('UpdateMeasureSources', { categoryId: cell.categoryId, versionId: cell.versionId, terms: JSON.stringify(cell.terms) }, 'guardar las variables');
};

Db.prototype.ConfirmMeasureProposals = function (measureId) {
	return post('ConfirmMeasureProposals', { id: measureId }, 'confirmar las propuestas');
};

Db.prototype.SetMeasureExclusion = function (exclusion) {
	return post('SetMeasureExclusion', exclusion, 'guardar la exclusión');
};

Db.prototype.SearchPlacesToCheck = function (text) {
	return get('SearchPlacesToCheck', { q: text }, 'buscar el lugar');
};

Db.prototype.CheckPlace = function (itemId) {
	return get('CheckPlace', { id: itemId }, 'comprobar el lugar');
};

Db.prototype.GetSlides = function (status) {
	return get('GetSlides', { status: status }, 'obtener las láminas');
};

Db.prototype.ApproveSlides = function (slideIds) {
	return post('ApproveSlides', { ids: JSON.stringify(slideIds) }, 'aprobar las láminas');
};

Db.prototype.RejectSlide = function (rejection) {
	return post('RejectSlide', rejection, 'rechazar la lámina');
};

Db.prototype.UpdateSlideText = function (change) {
	return post('UpdateSlideText', change, 'guardar la frase');
};

Db.prototype.CreateManualSlide = function (slide) {
	return post('CreateManualSlide', slide, 'crear la lámina');
};

Db.prototype.GetVariableText = function (variableId) {
	return get('GetVariableText', { variableId: variableId }, 'obtener el texto de la variable');
};

Db.prototype.SaveVariableText = function (change) {
	return post('SaveVariableText', { variableId: change.variableId, text: JSON.stringify(change.text) }, 'guardar el texto');
};

Db.prototype.GetSlideTargets = function () {
	return get('GetSlideTargets', {}, 'obtener las cartografías');
};

Db.prototype.ProposeSlides = function (target) {
	return post('ProposeSlides', target, 'proponer las láminas');
};

Db.prototype.GetSlideCalendar = function () {
	return get('GetSlideCalendar', {}, 'obtener el calendario');
};

Db.prototype.FixSlide = function (entry) {
	return post('FixSlide', entry, 'fijar la lámina');
};

Db.prototype.ClearSlideDay = function (date) {
	return post('ClearSlideDay', { date: date }, 'sortear el día');
};

Db.prototype.GetPlaceCalculationStatus = function () {
	return get('GetPlaceCalculationStatus', {}, 'buscar lo desactualizado');
};

Db.prototype.GetVideographyOverview = function () {
	return get('GetVideographyOverview', {}, 'obtener el estado de las videografías');
};

Db.prototype.ImportVideographyDefinitions = function () {
	return post('ImportVideographyDefinitions', {}, 'cargar las definiciones iniciales');
};

Db.prototype.ImportVideographyProposals = function () {
	return post('ImportVideographyProposals', {}, 'incorporar los textos propuestos');
};

Db.prototype.GetVideographyTexts = function () {
	return get('GetVideographyTexts', {}, 'obtener los textos');
};

Db.prototype.UpdateVideographyText = function (change) {
	return post('UpdateVideographyText', { id: change.id, text: change.text }, 'guardar el texto');
};

Db.prototype.ProposeVideographyText = function (change) {
	return post('ProposeVideographyText', { id: change.id, text: change.text }, 'guardar la propuesta');
};

Db.prototype.SetVideographyTextStatus = function (change) {
	return post('SetVideographyTextStatus', { ids: JSON.stringify(change.ids), status: change.status }, 'cambiar el estado');
};

Db.prototype.GetVideographyIndicators = function () {
	return get('GetVideographyIndicators', {}, 'obtener los indicadores');
};

Db.prototype.UpdateVideographyIndicator = function (change) {
	return post('UpdateVideographyIndicator', { id: change.id, fields: JSON.stringify(change.fields) }, 'guardar el indicador');
};

Db.prototype.GetVideographyLevels = function () {
	return get('GetVideographyLevels', {}, 'obtener los niveles');
};

Db.prototype.UpdateVideographyLevel = function (change) {
	return post('UpdateVideographyLevel', { id: change.id, fields: JSON.stringify(change.fields) }, 'guardar el nivel');
};

Db.prototype.GetVideographyTemplates = function () {
	return get('GetVideographyTemplates', {}, 'obtener las plantillas');
};

Db.prototype.SetVideographyTemplateEnabled = function (change) {
	return post('SetVideographyTemplateEnabled', { id: change.id, enabled: Number(change.enabled) }, 'cambiar la plantilla');
};

Db.prototype.SetVideographyStyleEnabled = function (change) {
	return post('SetVideographyStyleEnabled', { id: change.id, enabled: Number(change.enabled) }, 'cambiar el estilo');
};

Db.prototype.SearchVideographyPlaces = function (text) {
	return get('SearchVideographyPlaces', { q: text }, 'buscar el lugar');
};

Db.prototype.PreviewVideography = function (args) {
	return get('PreviewVideography', args, 'componer la videografía');
};

Db.prototype.GetVideographyDiagnosis = function (args) {
	return get('GetVideographyDiagnosis', args, 'revisar la voz de la videografía');
};

Db.prototype.RedoVideography = function (args) {
	return post('RedoVideography', args, 'rehacer la videografía');
};

Db.prototype.CompleteVideographies = function (after) {
	return post('CompleteVideographies', { after: after }, 'actualizar las videografías');
};

Db.prototype.GetPendingVideographyCovers = function (after) {
	return get('GetPendingVideographyCovers', { after: after }, 'buscar las carátulas pendientes');
};

Db.prototype.GetStoredVideographyCovers = function (after) {
	return get('GetStoredVideographyCovers', { after: after }, 'obtener las carátulas guardadas');
};

Db.prototype.StoreVideographyCover = function (id, hash, image) {
	return post('StoreVideographyCover', { id: id, hash: hash, image: image }, 'guardar la carátula');
};

Db.prototype.ClearVideographyCovers = function () {
	return post('ClearVideographyCovers', {}, 'descartar las carátulas');
};

Db.prototype.RecalculateVideographies = function (report, apply) {
	const args = { apply: Number(apply) };
	if (report) {
		args.report = JSON.stringify(report);
	}
	return post('RecalculateVideographies', args, 'recalcular las videografías');
};
