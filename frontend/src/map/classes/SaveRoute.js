import h from '@/map/js/helper';
import str from '@/common/framework/str';

import FrameRouter from '@/map/router/FrameRouter';
import ClippingRouter from '@/map/router/ClippingRouter';
import SelectedInfoRouter from '@/map/router/SelectedInfoRouter';
import LeftPanelRouter from '@/map/router/LeftPanelRouter';
import FeatureInfoRouter from '@/map/router/FeatureInfoRouter';
import ZoomFeatureRouter from '@/map/router/ZoomFeatureRouter';
import BasemapRouter from '../router/BasemapRouter';


export default SaveRoute;

// clase que administra la ruta. el formato es:
//    #/@<lat>,<long>,<zoom>z&l<summaryClippingLevel>!r<clippingRegionId>!f<clippingFeatureId>!c<clippingCircle>/l=<metricsInfo>
// donde:
// - clippingCircle: <centerLat>,<centerLong>,<radiusLat>,<radiusLong>
// - metricsInfo: <metric>;<metric>;...<metricN>
// - metric: <metricId>!v<versionIndex>!a<levelIndex>!i<variableIndex>!c<labelsCollapsed>!m<summaryMetric>!u<urbanity>!d<showDescriptions>!s<showValues>!t<showTotals>!r<variablesStates>!j<groupMember>
//          Defaults para ausentes: c: false, m: N, u: N, d:0, s:0, t: 1
// - variablesStates: <varState>,<varState>,...<varState>
// - varState: <varVisible><valueVisible><valueVisible>...<valueVisibleN> (todos en 0 o 1)
//          Defaults: si todos los valueVisible están en 1, se omiten.

function SaveRoute() {
	this.Disabled = false;
	this.DisableOnce = false;
	this.lastState = null;

	this.subscribersByName = {
		frame: new FrameRouter(),
		basemap: new BasemapRouter(),
		clipping: new ClippingRouter(),
		infos: new SelectedInfoRouter(),
		leftPanel: new LeftPanelRouter(),
		featureInfo: new FeatureInfoRouter(),
		zoomFeature: new ZoomFeatureRouter()
	};
	this.subscribers = Object.values(this.subscribersByName);
};

SaveRoute.prototype.UpdateRoute = function (coord) {
	if (this.Disabled) {
		return;
	}
	if (this.DisableOnce) {
		this.DisableOnce = false;
		return;
	}

	var args = this.calculateState(coord);
	if (this.lastState === args || str.StartsWith(args, "@0.0000000,0.0000000,0z")) {
		return;
	}
	this.lastState = args;
	var urlPath = document.location.pathname;
	urlPath = h.ensureFinalBar(urlPath);
	urlPath += '#' + args;
	window.history.pushState({ 'route': args }, '', urlPath);
	window.SegMap.History.OnRouteChanged();
};

// Dirección con el estado actual del visor, tal como queda en la barra del navegador: ruta y fragmento.
SaveRoute.prototype.CurrentUrl = function () {
	return h.ensureFinalBar(document.location.pathname) + '#' + this.calculateState();
};

// Reconcilia la URL con el estado actual del mapa después de que
// EscapeCloseHandler consumió su entrada fantasma con history.back(). Si en el
// medio se agregó algo a la ruta (pushState sobre la entrada fantasma), el
// retroceso deja una URL desactualizada. Si la entrada actual es la fantasma
// se la reemplaza, para no dejar una entrada muerta en el historial.
SaveRoute.prototype.ResyncRoute = function () {
	if (this.Disabled) {
		return;
	}
	var args = this.calculateState();
	if (window.location.hash === '#' + args) {
		this.lastState = args;
		return;
	}
	if (window.history.state && window.history.state.escapeCloseHandler) {
		var urlPath = h.ensureFinalBar(document.location.pathname) + '#' + args;
		this.lastState = args;
		window.history.replaceState({ 'route': args }, '', urlPath);
	} else {
		this.lastState = null;
		this.UpdateRoute();
	}
};

SaveRoute.prototype.RemoveWork = function () {
	var args = this.calculateState();
	var pathArray = window.location.pathname.split('/');
	if (pathArray.length > 0 && pathArray[pathArray.length - 1] === '') {
		pathArray.pop();
	}
	if (pathArray.length > 0 && str.isNumeric(pathArray[pathArray.length - 1])) {
		pathArray.pop();
	}
	var urlPath = pathArray.join('/');
	urlPath += '/#' + args;

	window.history.pushState({ 'route': args }, '', urlPath);
};

// Análoga a RemoveWork, para cuando se cierra el zócalo de una delimitación
// (ruta /map/b<id>). Mismo criterio que StartMap.ParseBoundarySegment para
// reconocer el segmento de la ruta.
SaveRoute.prototype.RemoveBoundary = function () {
	var args = this.calculateState();
	var pathArray = window.location.pathname.split('/');
	if (pathArray.length > 0 && pathArray[pathArray.length - 1] === '') {
		pathArray.pop();
	}
	if (pathArray.length > 0 && this.isBoundarySegment(pathArray[pathArray.length - 1])) {
		pathArray.pop();
	}
	var urlPath = pathArray.join('/');
	urlPath += '/#' + args;

	window.history.pushState({ 'route': args }, '', urlPath);
};

SaveRoute.prototype.isBoundarySegment = function (segment) {
	if (!segment || segment.length < 2 || segment[0] !== 'b') {
		return false;
	}
	return str.isNumeric(segment.substr(1));
};

SaveRoute.prototype.calculateState = function (coord) {
	var blocks = {};
	for (var n = 0; n < this.subscribers.length; n++) {
		var subscriber = this.subscribers[n];
		var value = this.callSubscriber(subscriber, coord);
		if (value !== '') {
			// Lo pone en el bloque que le corresponde
			var blockSignature = this.getFirstSignature(subscriber);
			var existing = blocks[blockSignature];
			var ele = { subscriber: subscriber, value: value };
			if (existing) {
				existing.push(ele);
			} else {
				blocks[blockSignature] = [ele];
			}
		}
	}
	// Lo pasa de bloques a string;
	var ret = '';
	for (var key in blocks) {
    // check if the property/key is defined in the object itself, not in parent
    if (blocks.hasOwnProperty(key)) {
			var block = blocks[key];
			var blockSignature = this.getFirstSignature(block[0].subscriber);
			ret += '/' + blockSignature;
			ret += this.addRecursive(block, null);
		 }
	}
	return ret;
};

SaveRoute.prototype.getFirstSignature = function (subscriber) {
	var config = subscriber.GetSettings();
	var blockSignature = (Array.isArray(config.blockSignature) ? config.blockSignature[0] : config.blockSignature);
	return blockSignature;
};

SaveRoute.prototype.addRecursive = function(valueList, startChar) {
	for (var n = 0; n < valueList.length; n++) {
		var config = valueList[n].subscriber.GetSettings();
		if (config.startChar === startChar) {
			var ret = valueList[n].value;
			if (config.endChar) {
				var continuation = this.addRecursive(valueList, config.endChar);
				if (continuation !== '') {
					ret += config.endChar + continuation;
					return ret;
				}
			}
			return ret;
		}
	}
	return '';
};

SaveRoute.prototype.callSubscriber = function (subscriber, coord) {
	var value = '';
	var res = subscriber.ToRoute(coord);
	if (res !== null) {
		// Lo formatea
		var config = subscriber.GetSettings();
		if (!config.groupSeparator) {
			res = [res];
		}
		for (var g = 0; g < res.length; g++) {
			if (value.length > 0 && !value.endsWith(config.groupSeparator)) {
				value += config.groupSeparator;
			}
			var group = res[g];
			var groupValue = '';
			for (var i = 0; i < group.length; i++) {
				var nextValue = this.appendValue(group[i]);
				if (groupValue.length > 0 && !groupValue.endsWith(config.itemSeparator)
					&& nextValue) {
					groupValue += config.itemSeparator;
				}
				groupValue += nextValue;
			}
			value += groupValue;
		}
	}
	return value;
};

SaveRoute.prototype.appendValue = function (val) {
	if (!Array.isArray(val)) {
		return '' + val;
	}
	if (val.length === 3 && val[1] === val[2]) {
		return '';
	}
	if (val.length === 1) {
		return '' + val[0];
	}
	if (val.length === 2 || val.length === 3) {
		return '' + val[0] + val[1];
	}
	return '';
};

