import date from '@/common/framework/date';
import ActiveDataset from '@/backoffice/classes/ActiveDataset';
import axiosClient from '@/common/js/axiosClient';
import arr from '@/common/framework/arr';
import AsyncCatalog from './AsyncCatalog';
import ActiveMetadata from './ActiveMetadata';
import Vue from 'vue';
import f from '@/backoffice/classes/Formatter';
export default ActiveWork;

function ActiveWork(workInfo, workListMetadata) {
	this.properties = workInfo.Work;
	this.Datasets = [];
	this.Bounded = false;
	window.Context.BooleanKeys.WorkTopBarPublish = 0;
	this.MetricVersions = new AsyncCatalog(window.host + '/services/backoffice/GetWorkMetricVersions?w=' + workInfo.Work.Id);
	this.MetricVersions.Refresh();
	this.Metadata = new ActiveMetadata(this, this.properties.Metadata, workInfo);
	this.Permissions = workInfo.Permissions;
	this.StatsMonths = workInfo.StatsMonths;
	this.StatsQuarters = workInfo.StatsQuarters;
	this.PendingReviewSince = workInfo.PendingReviewSince;
	this.ArkUrl = workInfo.ArkUrl;
	this.Startup = workInfo.Startup;
	this.ExtraMetrics = workInfo.ExtraMetrics;
	this.BasemapLayers = workInfo.BasemapLayers;
	this.Icons = workInfo.Icons;
	this.Onboarding = workInfo.Onboarding;
	this.workListMetadata = workListMetadata;
	if (workInfo.Datasets) {
		for (var i = 0; i < workInfo.Datasets.length; i++) {
			this.Datasets[i] = new ActiveDataset(this, workInfo.Datasets[i]);
		}
	} else {
		this.Datasets[i] = [];
	}

	this.SelectedDatasetIndex = -1;
	if (workInfo.Datasets !== undefined) {
		this.SelectedDatasetIndex = (workInfo.Datasets.length === 0 ? -1 : 0);
	}
};

ActiveWork.prototype.CreateNewDataset = function (caption) {
	let url = window.host + '/services/backoffice/CreateDataset';
	this.WorkChanged();
	return axiosClient.getPromise(url, { 'w': this.properties.Id, 't': caption },
		'crear el dataset').then(function (data) {
			window.Db.LoadWorks();
			return data;
		});
};

ActiveWork.prototype.IsPublicData = function () {
	return (this.properties ? this.properties.Type === 'P' : false);
};

ActiveWork.prototype.ThisWorkLabel = function () {
	if (this.IsPublicData()) {
		return 'estos datos públicos';
	} else {
		return 'esta cartografía';
	}
};

ActiveWork.prototype.GetActiveDatasetById = function (id) {
	for (var i = 0; i < this.Datasets.length; i++) {
		if (id === this.Datasets[i].properties.Id) {
			return this.Datasets[i];
		}
	}
	return null;
};

ActiveWork.prototype.ReadOnlyCausedByIndexing = function () {
	if (window.Context.User.Privileges === 'A' ||
		(this.IsPublicData() && window.Context.User.Privileges === 'E')) {
		return false;
	}
	return this.properties.IsIndexed;
};

ActiveWork.prototype.CanEdit = function () {
	if (window.Context.User.Privileges === 'A' ||
		(this.IsPublicData() && window.Context.User.Privileges === 'E')) {
		return true;
	}
	if (this.properties.IsIndexed || window.Context.Configuration.ReadonlyForMaintenance) {
		return false;
	}
	for (var i = 0; i < this.Permissions.length; i++) {
		if (this.Permissions[i].User.Email === window.Context.User.User
			&& this.Permissions[i].Permission !== 'V') {
			return true;
		}
	}
	return false;
};

ActiveWork.prototype.HasChanges = function () {
	return window.Context.BooleanKeys.WorkTopBarPublish || this.properties.Metadata.LastOnline === null ||
		this.properties.MetadataChanged || this.properties.DatasetLabelsChanged ||
		this.properties.DatasetDataChanged || this.properties.MetricLabelsChanged ||
		this.properties.MetricDataChanged;
};

ActiveWork.prototype.GetMetricsList = function () {
	// Trae sus variables
	var args = { 'w': this.properties.Id };
	return axiosClient.getPromise(window.host + '/services/backoffice/GetWorkMetricsList', args,
		'obtener la lista de métricas');
};

ActiveWork.prototype.PublicUrl = function () {
	var ret = this.properties.Metadata.Url;
	if (ret == null) {
		return null;
	}
	if (this.properties.AccessLink) {
		ret += '/' + this.properties.AccessLink;
	}
	return ret;
};

ActiveWork.prototype.PublicTableUrl = function () {
	var ret = this.PublicUrl();
	return ret.replace(/^\/map\//, "/table/");
};

ActiveWork.prototype.GetGridExportUrl = function () {
	return window.host + '/services/backoffice/ExportGridService?w=' + this.properties.Id;
};

ActiveWork.prototype.GetWorkStatistics = function (month) {
	// Trae sus variables
	var args = { 'w': this.properties.Id, 'm': month };
	return axiosClient.getPromise(window.host + '/services/backoffice/GetWorkStatistics', args,
		'obtener las estadísticas');
};

ActiveWork.prototype.CanAdmin = function () {
	if (window.Context.User.Privileges === 'A') {
		return true;
	}
	for (var i = 0; i < this.Permissions.length; i++) {
		if (this.Permissions[i].User.Email === window.Context.User.User && this.Permissions[i].Permission === 'A') {
			return true;
		}
	}
	return false;
};


ActiveWork.prototype.IsLastAdministrator = function (item) {
	if (item.Permission !== 'A') {
		return false;
	}
	for (var i = 0; i < this.Permissions.length; i++) {
		if (this.Permissions[i] !== item && this.Permissions[i].Permission === 'A') {
			return false;
		}
	}
	return true;
};

ActiveWork.prototype.SelectedDataset = function () {
	if (this.SelectedDatasetIndex !== -1) {
		return this.Datasets[this.SelectedDatasetIndex];
	} else {
		return null;
	}
};

ActiveWork.prototype.GetStartWorkTestUrl = function () {
	return window.host + '/services/backoffice/StartTestWork?w=' + this.properties.Id;
};

ActiveWork.prototype.GetStepWorkTestUrl = function () {
	return window.host + '/services/backoffice/StepTestWork';
};

ActiveWork.prototype.GetUploadUrl = function () {
	return window.host + '/services/backoffice/UploadFile';
};


ActiveWork.prototype.GetDatasetFileImportUrl = function (keepLabels) {
	return window.host + '/services/backoffice/Dataset/CreateMultiImportFile?k=' + (keepLabels ? '1' : 0);
};

ActiveWork.prototype.VerifyDatasetsImportFile = function (bucketId, fileExtension) {
	var args = { 'b': bucketId, 'fe': fileExtension };
	return axiosClient.getPromise(window.host + '/services/backoffice/Dataset/VerifyDatasetsImportFile', args,
		'verificar si el archivo tiene múltiple datasets');
};

ActiveWork.prototype.GetMetricVersionsByMetric = function (metric) {
	return axiosClient.getPromise(window.host + '/services/backoffice/GetMetricVersionsByMetric',
		{ 'm': metric.Id, 'w': this.properties.Id }, 'obtener información del indicador');
};

// Diagnóstico de comparabilidad entre series del indicador publicado; sin filas si no hay otra serie.
ActiveWork.prototype.GetMetricComparabilityReport = function (metric) {
	return axiosClient.getPromise(window.host + '/services/backoffice/GetMetricComparabilityReport',
		{ 'm': metric.Id, 'w': this.properties.Id }, 'obtener el diagnóstico de comparación del indicador');
};

ActiveWork.prototype.GetStepDatasetFileImportUrl = function () {
	return window.host + '/services/backoffice/Dataset/StepMultiImportFile';
};

ActiveWork.prototype.GetHighestLevelForVersion = function(metricVersion) {
	// Encuentra el level
	var loc = this;
	return this.MetricVersions.GetAllPromise().then(
		function (allVersions) {
			var level = loc.GetLevelToUse(allVersions, metricVersion);
			// Trae sus variables
			var args = { 'w': loc.properties.Id, l: level.Id };
			return axiosClient.getPromise(window.host + '/services/backoffice/GetMetricVersionLevelVariables', args,
				'obtener variables del nivel').then(function (data) {
					level.Variables = data;
					return level;
				});
		});
};

ActiveWork.prototype.GetLevelToUse = function (allVersions, metricVersion) {
	// de MetricVersions
	var ret = null;
	for (var v = 0; v < allVersions.length; v++) {
		var mv = allVersions[v];
		// Todo es del work actual
		for (var l = 0; l < mv.Levels.length; l++) {
			var lv = mv.Levels[l];
			if (lv.MetricVersion.Id === metricVersion.Id) {
				// Es uno de los posibles
				ret = lv;
			}
		}
	}
	if (ret !== null) {
		return ret;
	} else {
		throw new Error('No se ha encontrado el nivel para este indicador.');
	}
};

ActiveWork.prototype.CreateIcon = function (iconName, image) {
	var args = { 'w': this.properties.Id, 'n': iconName, 'iwm': image };
	this.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/CreateWorkIcon', args,
		'guardar el ícono');
};


ActiveWork.prototype.UpdateOnboarding = function () {
	var args = { 'w': this.properties.Id, 'o': this.Onboarding, 's': this.Onboarding.Steps};
	this.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateOnboarding', args,
		'guardar la bienvenida');
};

ActiveWork.prototype.UpdateOnboardingStep = function (step, imageToSend) {
	var args = { 'w': this.properties.Id, 's': step, 'i': imageToSend };
	this.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateOnboardingStep', args,
		'guardar el paso de la bienvenida');
};

ActiveWork.prototype.UpdateIcon = function (iconId, name) {
	var args = { 'w': this.properties.Id, 'i': iconId, 'n': name };
	this.WorkChanged();
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateWorkIcon', args,
		'guardar el ícono');
};

ActiveWork.prototype.DeleteIcon = function (iconId) {
	var args = { 'w': this.properties.Id, 'i': iconId };
	this.WorkChanged();
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/DeleteWorkIcon', args,
		'eliminar el ícono').then(function () {
			arr.RemoveById(loc.Icons, iconId);
			});
};


ActiveWork.prototype.AppendExtraMetric = function (metric) {
	var args = { 'w': this.properties.Id, 'm': metric.Id };
	this.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/AppendExtraMetric', args,
		'agregar el indicador adicional');
};

ActiveWork.prototype.UpdateExtraMetricStart = function (metric) {
	var args = { 'w': this.properties.Id, 'm': metric.Id, 'a': (metric.StartActive ? 1 : 0) };
	this.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/UpdateExtraMetricStart', args,
		'actualizar el indicador adicional');
};

ActiveWork.prototype.UpdateBasemapLayerStart = function (layer) {
	var args = { 'w': this.properties.Id, 'l': layer.Id, 'a': (layer.StartActive ? 1 : 0) };
	this.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/UpdateBasemapLayerStart', args,
		'actualizar la capa base predeterminada');
};

// La política de recepción rige de inmediato en el visor: no forma parte del ciclo de publicación.
ActiveWork.prototype.GetReception = function () {
	return axiosClient.getPromise(window.host + '/services/backoffice/GetWorkReception', { 'w': this.properties.Id },
		'consultar la recepción de comentarios');
};

ActiveWork.prototype.UpdateReception = function (policy) {
	var args = { 'w': this.properties.Id, 'd': { Enabled: policy.Enabled, Types: policy.Types, NotifyByEmail: policy.NotifyByEmail } };
	return axiosClient.postPromise(window.host + '/services/backoffice/SaveWorkReception', args,
		'guardar la recepción de comentarios');
};

ActiveWork.prototype.RemoveExtraMetric = function (metric) {
	var args = { 'w': this.properties.Id, 'm': metric.Id };
	this.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/RemoveExtraMetric', args,
		'remover el indicador adicional');
};

ActiveWork.prototype.PreviewMapTarget = function () {
	return '_mapPbl' + this.properties.Id;
};

ActiveWork.prototype.PreviewTableTarget = function () {
	return '_tablePbl' + this.properties.Id;
};

ActiveWork.prototype.UpdateStartup = function () {
	var args = { 'w': this.properties.Id, 's': this.properties.Startup };
	this.WorkChanged();
	// Guarda en el servidor lo que esté en this.properties.Startup
	return axiosClient.postPromise(window.host + '/services/backoffice/UpdateStartup', args,
		'actualizar los atributos de inicio');
};

ActiveWork.prototype.GetGeographyItems = function (geographyId) {
	return axiosClient.getPromise(window.host + '/services/backoffice/GetGeographyItems',
		{ 'g': geographyId }, 'obtener los ítems de la geografía');
};

ActiveWork.prototype.GetStepImage = function (step) {
	var args = { 'w': this.properties.Id, 's': step };
	return axiosClient.getPromise(window.host + '/services/backoffice/GetStepImage', args,
		'obtener la imagen del paso');
};

ActiveWork.prototype.UpdateMultilevelMatrix = function () {
	var datasetMatrix = {};
	for (var n = 0; n < this.Datasets.length; n++) {
		datasetMatrix[this.Datasets[n].properties.Id] = this.Datasets[n].properties.MultilevelMatrix;
	}
	this.WorkChanged();
	return axiosClient.getPromise(window.host + '/services/backoffice/UpdateMultilevelMatrix',
		{ 'w': this.properties.Id, 'd': datasetMatrix }, 'actualizar las relaciones de multinivel');
};

ActiveWork.prototype.AddPermission = function (user, permission, sendEmail) {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/AddWorkPermission',
		{ 'u': user, 'w': this.properties.Id, 'p': permission, 'n': sendEmail }, 'agregar el permiso')
		.then(function (data) {
			loc.Permissions.push(data);
		});
};

ActiveWork.prototype.RequestReview = function () {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/RequestReview',
		{ 'w': this.properties.Id }, 'solicitar la revisión');
};

ActiveWork.prototype.UpdateVisibility = function () {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/UpdateWorkVisibility',
		{ 'w': this.properties.Id, 'l': this.properties.AccessLink, 'p': (this.properties.IsPrivate ? '1' : '0') }, 'actualizar la visibilidad').then(
		function (data) {
			window.Context.UpdatePrivacy(loc.properties.Id, loc.properties.IsPrivate);
			return data;
		});
};

ActiveWork.prototype.DeletePermission = function (permission) {
	var loc = this;
	return axiosClient.getPromise(window.host + '/services/backoffice/RemoveWorkPermission',
		{ 'p': permission.Id, 'w': this.properties.Id }, 'quitar el permiso').then(function (data) {
			arr.Remove(loc.Permissions, permission);
		});
};



ActiveWork.prototype.WorkChanged = function () {
	this.UpdateHasChanges(1);
};

ActiveWork.prototype.WorkPublished = function () {
	this.UpdateHasChanges(0);
	this.properties.Metadata.LastOnline = Date.now();
};

ActiveWork.CalculateListItemStatus = function (item) {
	var privacy = (item.IsPrivate ? ' - Visiblidad: Privada' : '');
	if (item.Unfinished) {
		return { label: 'Clonación fallida', tag: 'unfinished', icon: 'error', color: '#ff0000' };
	} else if (item.Metadata === null || item.MetadataLastOnline === null) {
		return { label: 'Sin publicar' + privacy, tag: 'unpublished', icon: 'error_outline', color: '#ff7936' };
	} else if (item.HasChanges !== 0) {
		return { label: 'Existen cambios sin publicar' + privacy, tag: 'published_changes', icon: 'border_color', color: '#969696' };
	}	else {
		return { label: 'Publicada' + privacy, tag: 'published', icon: 'check_circle_outline', color: '#44b10f' };
}
};


ActiveWork.prototype.UpdateDatasetGeorreferencedCount = function () {
	// Cuenta...
	var DatasetCount = this.Datasets.length;
	var GeorreferencedCount = 0;
	for (var n = 0; n < this.Datasets.length; n++) {
		if (this.Datasets[n].properties.Geocoded) GeorreferencedCount++;
	}
	// Actualiza
	for (var n = 0; n < this.workListMetadata.length; n++) {
		if (this.workListMetadata[n].Id === this.properties.Id) {
			this.workListMetadata[n].DatasetCount = DatasetCount;
			this.workListMetadata[n].GeorreferencedCount = GeorreferencedCount;
			break;
		}
	}
	// Devuelve
	return { DatasetCount: DatasetCount, GeorreferencedCount: GeorreferencedCount };
};

ActiveWork.prototype.UpdateHasChanges = function (value) {
	window.Context.BooleanKeys.WorkTopBarPublish = value;
	for (var n = 0; n < this.workListMetadata.length; n++) {
		if (this.workListMetadata[n].Id === this.properties.Id) {
			this.workListMetadata[n].HasChanges = value;
			this.workListMetadata[n].Updated = date.FormateDateTime(new Date());
			this.workListMetadata[n].UpdateUser = f.formatFullName(window.Context.User);
			if (value == 0) {
				this.workListMetadata[n].MetadataLastOnline = date.FormateDateTime(new Date());
				this.workListMetadata[n].PreviewId = null;
				this.workListMetadata[n].LastOnlineUser = f.formatFullName(window.Context.User);
			}
			break;
		}
	}
};
