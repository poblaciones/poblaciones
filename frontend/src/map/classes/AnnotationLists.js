import AnnotationTypes from '@/map/classes/AnnotationTypes';

export default AnnotationLists;

AnnotationLists.ROLE_OWNER = 'owner';
AnnotationLists.ROLE_ADMIN = 'admin';
AnnotationLists.ROLE_EDIT = 'edit';
AnnotationLists.ROLE_VIEW = 'view';

AnnotationLists.GROUP_MINE = 'mine';
AnnotationLists.GROUP_SHARED = 'shared';

AnnotationLists.ROLE_LABELS = {
	owner: 'Lista propia',
	admin: 'Puede administrar',
	edit: 'Puede editar',
	view: 'Puede ver'
};

// Cada lista trae: Id, Name, Color, Role (de quien consulta), Type (el único tipo que admite) y WorkId opcional (cartografía base).
function AnnotationLists(lists) {
	this.lists = lists || [];
	this.activeId = null;
	// Se invoca con el id cada vez que cambia la lista activa por una elección.
	this.onActivated = null;
}

AnnotationLists.prototype.Find = function (id) {
	for (var n = 0; n < this.lists.length; n++) {
		if (this.lists[n].Id === id) {
			return this.lists[n];
		}
	}
	return null;
};

AnnotationLists.prototype.IsMine = function (list) {
	return list.Role === AnnotationLists.ROLE_OWNER;
};

AnnotationLists.prototype.CanEdit = function (list) {
	return list.Role === AnnotationLists.ROLE_OWNER || list.Role === AnnotationLists.ROLE_ADMIN || list.Role === AnnotationLists.ROLE_EDIT;
};

AnnotationLists.prototype.CanAdminister = function (list) {
	return list.Role === AnnotationLists.ROLE_OWNER || list.Role === AnnotationLists.ROLE_ADMIN;
};

AnnotationLists.prototype.CanDelete = function (list) {
	return list.Role === AnnotationLists.ROLE_OWNER;
};

AnnotationLists.prototype.CanStopViewing = function (list) {
	return list.Role !== AnnotationLists.ROLE_OWNER;
};

AnnotationLists.prototype.RoleLabel = function (list) {
	return AnnotationLists.ROLE_LABELS[list.Role];
};

AnnotationLists.prototype.Mine = function () {
	return AnnotationLists.SortByType(this.lists.filter(function (list) { return list.Role === AnnotationLists.ROLE_OWNER; }));
};

AnnotationLists.prototype.Shared = function () {
	return AnnotationLists.SortByType(this.lists.filter(function (list) { return list.Role !== AnnotationLists.ROLE_OWNER; }));
};

// Ordena por tipo (comentarios primero) y conserva el orden original dentro de cada tipo.
AnnotationLists.SortByType = function (lists) {
	var sorted = [];
	for (var n = 0; n < AnnotationTypes.ORDER.length; n++) {
		var type = AnnotationTypes.ORDER[n];
		for (var i = 0; i < lists.length; i++) {
			if (lists[i].Type === type) {
				sorted.push(lists[i]);
			}
		}
	}
	return sorted;
};

AnnotationLists.prototype.Groups = function () {
	var groups = [];
	var mine = this.Mine();
	var shared = this.Shared();
	if (mine.length > 0) {
		groups.push({ Key: AnnotationLists.GROUP_MINE, Title: 'Mis listas', Lists: mine });
	}
	if (shared.length > 0) {
		groups.push({ Key: AnnotationLists.GROUP_SHARED, Title: 'Compartidas conmigo', Lists: shared });
	}
	return groups;
};

AnnotationLists.prototype.Add = function (list) {
	this.lists.push(list);
};

// Reemplaza una lista por su versión actualizada, conservando su lugar.
AnnotationLists.prototype.Replace = function (list) {
	for (var n = 0; n < this.lists.length; n++) {
		if (this.lists[n].Id === list.Id) {
			this.lists.splice(n, 1, list);
			return;
		}
	}
};

AnnotationLists.prototype.Remove = function (id) {
	this.lists = this.lists.filter(function (list) { return list.Id !== id; });
	if (this.activeId === id) {
		this.activeId = null;
	}
};

// Activar una lista inexistente no cambia la activa: la lista pudo ser eliminada desde otra sesión.
AnnotationLists.prototype.Activate = function (id) {
	var list = this.Find(id);
	if (list !== null && this.activeId !== id) {
		this.activeId = id;
		if (this.onActivated !== null) {
			this.onActivated(id);
		}
	}
	return list;
};

// Lista recordada de una sesión anterior: solo se usa si todavía no se eligió otra y sigue existiendo.
AnnotationLists.prototype.Restore = function (id) {
	if (this.activeId === null && this.Find(id) !== null) {
		this.activeId = id;
	}
};

AnnotationLists.prototype.Active = function () {
	var active = this.Find(this.activeId);
	if (active !== null) {
		return active;
	}
	var mine = this.Mine();
	if (mine.length > 0) {
		return mine[0];
	}
	if (this.lists.length > 0) {
		return this.lists[0];
	}
	return null;
};

AnnotationLists.prototype.Accepts = function (list, type) {
	return list.Type === type;
};

// Listas donde se puede guardar un elemento del tipo indicado; sin tipo, todas las editables.
AnnotationLists.prototype.Editable = function (type) {
	var self = this;
	var editable = this.lists.filter(function (list) {
		if (!self.CanEdit(list)) {
			return false;
		}
		if (type === undefined) {
			return true;
		}
		return self.Accepts(list, type);
	});
	var mine = editable.filter(function (list) { return self.IsMine(list); });
	var others = editable.filter(function (list) { return !self.IsMine(list); });
	return mine.concat(others);
};

// Los elementos nuevos se guardan en la última lista activa, haya o no un panel abierto.
// Si esa lista es de solo lectura o no admite el tipo, se usa la primera editable que lo admita.
AnnotationLists.prototype.ListForNewItem = function (type) {
	var active = this.Active();
	if (active !== null && this.Editable(type).indexOf(active) !== -1) {
		return active;
	}
	var editable = this.Editable(type);
	if (editable.length > 0) {
		return editable[0];
	}
	return null;
};

// Primer color de la paleta que no usa ninguna lista; si están todos en uso, se repiten en orden.
AnnotationLists.prototype.NextColor = function () {
	var used = this.lists.map(function (list) { return String(list.Color).toUpperCase(); });
	for (var n = 0; n < AnnotationTypes.LIST_COLORS.length; n++) {
		if (used.indexOf(AnnotationTypes.LIST_COLORS[n]) === -1) {
			return AnnotationTypes.LIST_COLORS[n];
		}
	}
	return AnnotationTypes.LIST_COLORS[this.lists.length % AnnotationTypes.LIST_COLORS.length];
};

// Lista propia que se crea cuando no hay ninguna donde guardar un elemento de ese tipo.
AnnotationLists.prototype.DefaultListFor = function (type) {
	var color = AnnotationTypes.COMMENT_COLOR;
	if (type !== AnnotationTypes.COMMENT) {
		color = AnnotationTypes.DEFAULT_LIST_COLORS[type];
	}
	return { Name: AnnotationTypes.DEFAULT_LIST_NAMES[type], Type: type, Color: color, WorkId: null, Permissions: [] };
};

// Devuelve la cartografía a abrir, o null si la lista no tiene base o ya es la que se está viendo.
AnnotationLists.prototype.WorkToOpen = function (list, currentWorkId) {
	if (!list.WorkId) {
		return null;
	}
	if (list.WorkId === currentWorkId) {
		return null;
	}
	return list.WorkId;
};
