import arr from '@/common/framework/arr';
import MetricGroups from './MetricGroups';

export default MetricsList;

function MetricsList(selectedMetricCollection) {
	this.metrics = selectedMetricCollection;

	this.BaseGeoShapesSegment = [];
	this.BaseLocationsSegment = [];

	this.GeoShapesSegment = [];
	this.PatternsSegment = [];
	this.LocationsSegment = [];

	this.AnnotationsShapesSegment = [];
	this.AnnotationsLocationsSegment = [];

	this.LabelsSegment = [];
	this.ClippingSegment = [];

	this.segments = [
		this.LabelsSegment,
		this.BaseGeoShapesSegment,
		this.BaseLocationsSegment,

		this.GeoShapesSegment,
		this.PatternsSegment,

		this.AnnotationsShapesSegment,
		this.LocationsSegment,
		this.AnnotationsLocationsSegment,

		this.ClippingSegment
	];
};

MetricsList.prototype.AddStandardMetric = function (activeMetric) {
	var locked = this.GetLockedMetricsCount();
	this.InsertStandardMetric(activeMetric, locked);
	window.SegMap.SaveRoute.UpdateRoute();
};

MetricsList.prototype.GetLockedMetricsCount = function () {
	var ret = 0;
	for (var metric of this.metrics) {
		if (metric.IsLocked) {
			ret++;
		}
	}
	return ret;
};

MetricsList.prototype.AppendStandardMetric = function (activeMetric) {
	this.InsertStandardMetric(activeMetric, this.metrics.length);
	window.SegMap.SaveRoute.UpdateRoute();
};
MetricsList.prototype.InsertStandardMetric = function (activeMetric, i) {
	this.doInsert(activeMetric, i, true);
};
MetricsList.prototype.InsertBaseMetric = function (activeMetric, i) {
	this.doInsert(activeMetric, i, false);
};
MetricsList.prototype.AppendNonStandardMetric = function (activeMetric) {
	this.InsertNonStandardMetric(activeMetric, this.metrics.length);
};
MetricsList.prototype.InsertNonStandardMetric = function (activeMetric, i) {
	this.doInsert(activeMetric, i, false);
};

MetricsList.prototype.doInsert = function (activeMetric, i, insertInMetrics) {
	activeMetric.ResolveSegment();
	var segment = activeMetric.objs.Segment;
	if (i === -1) {
		i = segment.length;
	}
	// Los overlays se identifican solo por posición, así que una capa no puede
	// ocupar dos lugares del segmento: duplicarla desfasa las posiciones de
	// todas las siguientes. Move y UpdateMetric remueven antes de reinsertar,
	// así que este guard solo ataja altas repetidas.
	if (activeMetric.Visible() && segment.indexOf(activeMetric) === -1) {
		var segmentPos = this.CalculateSegmentPosition(segment, i);
		arr.InsertAt(segment, segmentPos, activeMetric);
		if (window.SegMap.MapsApi !== null) {
			var mapPos = this.CalculateMapPosition(segment, segmentPos);
			window.SegMap.MapsApi.InsertSelectedMetricOverlay(activeMetric, mapPos);
		}
	}
	if (insertInMetrics) {
		var keepObjs = activeMetric.objs;
		delete activeMetric.objs;
		arr.InsertAt(this.metrics, i, activeMetric);
		activeMetric.objs = keepObjs;

		this.updateMetricIndexes();
		activeMetric.UpdateSummary();
		activeMetric.UpdateRanking();
	}
};

// Devuelve la posición del segmento en la que va una capa cuyo orden en
// this.metrics será `index`. El segmento se mantiene ordenado de forma
// DESCENDENTE por ese orden: la métrica más nueva (índice 0, primera en el
// panel) queda última en el segmento, y por lo tanto con el mapPos más alto,
// que es el z-index más alto: se dibuja arriba de todo.
//
// Las capas que hoy tienen índice >= `index` van a correrse una posición al
// insertarse la nueva, así que quedan por delante de ella; las de índice
// menor, por detrás. Se busca de atrás hacia adelante la última con índice
// mayor o igual y se inserta justo después.
MetricsList.prototype.CalculateSegmentPosition = function (segment, index) {
	for (let i = segment.length - 1; i >= 0; i--) {
		if (segment[i].index >= index) {
			return i + 1;
		}
	}
	return 0;
};

MetricsList.prototype.CalculateMapPosition = function (segment, segmentPos) {
	var ret = 0;
	for (var i = 0; i < this.segments.length; i++) {
		if (this.segments[i] === segment) {
			break;
		}
		ret += this.segments[i].length;
	}
	return ret + segmentPos;
};

MetricsList.prototype.ClearSegment = function (segment) {
	for (var m = segment.length - 1; m >= 0; m--) {
		this.doRemove(segment[m]);
	}
};
MetricsList.prototype.ClearUserMetrics = function () {
	this.ClearSegment(this.GeoShapesSegment);
	this.ClearSegment(this.PatternsSegment);
	this.ClearSegment(this.LocationsSegment);
};


MetricsList.prototype.GetBoundaryById = function (boundaryId) {
	for (var i = 0; i < this.metrics.length; i++) {
		if (this.metrics[i].isBoundary
			&& !this.metrics[i].isBaseMetric && this.metrics[i].properties.Id == boundaryId) {
			return this.metrics[i];
		}
	}
	return null;
};

MetricsList.prototype.GetMetricById = function (metricId) {
	for (var i = 0; i < this.metrics.length; i++) {
		if (!this.metrics[i].isBoundary && !this.metrics[i].isBaseMetric
			&& this.metrics[i].properties.Metric.Id == metricId) {
			return this.metrics[i];
		}
	}
	return null;
};

MetricsList.prototype.GetMetricByVariableId = function (variableId) {
	for (var i = 0; i < this.metrics.length; i++) {
		if (!this.metrics[i].isBoundary) {
			var variable = this.metrics[i].GetVariableById(variableId);
			if (variable !== null) {
				return this.metrics[i];
			}
		}
	}
	return null;
};

MetricsList.prototype.updateMetricIndexes = function () {
	for (var i = 0; i < this.metrics.length; i++) {
		this.metrics[i].index = i;
	}
};

MetricsList.prototype.MoveFrom = function (oldIndex, newIndex) {
	var locked = this.GetLockedMetricsCount();
	oldIndex += locked;
	newIndex += locked;
	var activeMetric = this.metrics[oldIndex];
	this.Move(activeMetric, newIndex);
};

// Mueve un grupo entero (el principal y sus miembros) entre las posiciones de la lista del panel, que cuenta
// grupos y no capas, y omite las capas bloqueadas.
MetricsList.prototype.MoveGroup = function (fromIndex, toIndex) {
	var locked = this.GetLockedMetricsCount();
	var groups = MetricGroups.Build(this.metrics.slice(locked));
	var moved = groups.splice(fromIndex, 1)[0];
	groups.splice(toIndex, 0, moved);
	var order = MetricGroups.Flatten(groups);
	for (var n = 0; n < order.length; n++) {
		this.Move(order[n], locked + n);
	}
};

MetricsList.prototype.Groups = function () {
	return MetricGroups.Build(this.metrics);
};

MetricsList.prototype.GroupMembersOf = function (leader) {
	return MetricGroups.MembersOf(this.metrics, leader);
};

// Agrega como miembro del grupo la variable de ese nombre, a continuación del último miembro.
MetricsList.prototype.AddGroupMember = function (leader, variableName) {
	var members = this.GroupMembersOf(leader);
	var member = MetricGroups.CreateMember(leader, variableName);
	this.InsertStandardMetric(member, leader.index + members.length + 1);
	window.SegMap.SaveRoute.UpdateRoute();
	return member;
};

MetricsList.prototype.RemoveGroupMembers = function (leader, doNotUpdateRoute) {
	var members = this.GroupMembersOf(leader);
	for (var n = 0; n < members.length; n++) {
		this.doRemove(members[n]);
	}
	if (members.length > 0 && !doNotUpdateRoute) {
		window.SegMap.SaveRoute.UpdateRoute();
	}
};

// Apaga o vuelve a mostrar en el mapa la variable de un miembro, sin quitarla del panel.
MetricsList.prototype.ToggleMemberOff = function (member) {
	var groups = MetricGroups.Build(this.metrics);
	for (var n = 0; n < groups.length; n++) {
		if (groups[n].members.indexOf(member) !== -1) {
			member.IsOff = !member.IsOff;
			member.visible = groups[n].leader.visible && !member.IsOff;
			member.RefreshMap();
			window.SegMap.SaveRoute.UpdateRoute();
		}
	}
};

// Lleva a los miembros lo que cambió en el principal y quita los que dejaron de tener sentido (ver
// MetricGroups.IsMemberValid). Se llama después de cada cambio sobre el principal.
MetricsList.prototype.SyncGroup = function (leader) {
	var members = this.GroupMembersOf(leader);
	for (var n = 0; n < members.length; n++) {
		var member = members[n];
		var changes = MetricGroups.SyncMember(leader, member);
		if (MetricGroups.IsMemberValid(leader, member)) {
			this.applyMemberChanges(member, changes);
		} else {
			this.doRemove(member);
		}
	}
	if (members.length > 0) {
		window.SegMap.SaveRoute.UpdateRoute();
	}
};

MetricsList.prototype.applyMemberChanges = function (member, changes) {
	if (changes.summaryChanged) {
		member.UpdateSummary();
	}
	if (changes.rankingChanged) {
		member.UpdateRanking();
	}
	if (changes.mapChanged) {
		member.UpdateMap();
	}
};

MetricsList.prototype.Move = function (activeMetric, newIndex) {
	if (activeMetric.index === newIndex) {
		return;
	}
	this.doRemove(activeMetric);
	this.InsertStandardMetric(activeMetric, newIndex);
};
MetricsList.prototype.UpdateMetric = function (activeMetric) {
	var isStandard = (this.metrics).indexOf(activeMetric) !== -1;
	var index = activeMetric.index;
	this.doRemove(activeMetric);
	if (isStandard) {
		this.InsertStandardMetric(activeMetric, index);
	} else {
		this.InsertNonStandardMetric(activeMetric, index);
	}
};

MetricsList.prototype.Remove = function (activeMetric, doNotUpdateRoute) {
	this.doRemove(activeMetric);
	if (!doNotUpdateRoute) {
		window.SegMap.SaveRoute.UpdateRoute();
	}
};

MetricsList.prototype.doRemove = function (activeMetric) {
	activeMetric.index = -1;
	this.removeFromSegment(activeMetric);
	arr.Remove(this.metrics, activeMetric);
	this.updateMetricIndexes();
};

MetricsList.prototype.removeFromSegment = function (activeMetric) {
	if (activeMetric.objs.Segment == null) { return; }

	if (window.SegMap.MapsApi != null) {
		var segmentPos = activeMetric.objs.Segment.indexOf(activeMetric);
		if (segmentPos !== -1) {
			var mapPos = this.CalculateMapPosition(activeMetric.objs.Segment, segmentPos);
			window.SegMap.MapsApi.RemoveOverlay(mapPos);
		}
	}
	arr.Remove(activeMetric.objs.Segment, activeMetric);
	activeMetric.objs.Segment = null;
};

MetricsList.prototype.ZoomChanged = function () {
	for (var i = 0; i < this.metrics.length; i++) {
		if (this.metrics[i].UpdateLevel()) {
			this.metrics[i].UpdateMap();
		}
	}

};

