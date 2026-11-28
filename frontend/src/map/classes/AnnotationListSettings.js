import AnnotationTypes from '@/map/classes/AnnotationTypes';

export default AnnotationListSettings;

AnnotationListSettings.INVITE_ROLES = ['view', 'edit', 'admin'];

// El servidor identifica a cada persona por su correo; acá solo se descartan los que no tienen forma de correo.
AnnotationListSettings.EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

AnnotationListSettings.INVITE_ROLE_LABELS = {
	view: 'Puede ver',
	edit: 'Puede editar',
	admin: 'Puede administrar'
};

AnnotationListSettings.INVITE_ROLE_DESCRIPTIONS = {
	view: 'Consulta los elementos.',
	edit: 'Agrega, modifica y elimina elementos, pero no agrega a otras personas.',
	admin: 'Además agrega personas, configura la lista y puede cambiar su cartografía base.'
};

// Borrador de la configuración de una lista, para el popup de alta y edición.
// source: lista existente o null para una nueva. options: Type, Color, Owner y LockedType (tipo fijo al crearla desde el alta).
// Permissions: { Identifier (correo), Name, Role }; Owner va aparte.
function AnnotationListSettings(source, options) {
	var base = source || {};
	var settings = options || {};
	this.isNew = !source;
	this.Name = base.Name || '';
	this.Type = base.Type || settings.LockedType || settings.Type || AnnotationTypes.MARKER;
	this.Color = base.Color || settings.Color || AnnotationTypes.DefaultColor(this.Type);
	this.WorkId = base.WorkId || null;
	this.WorkName = base.WorkName || '';
	this.Owner = base.Owner || settings.Owner || null;
	this.typeLocked = !!settings.LockedType || !this.isNew;
	this.Permissions = (base.Permissions || []).map(function (permission) {
		return { Identifier: permission.Identifier, Name: permission.Name, Role: permission.Role };
	});
}

AnnotationListSettings.prototype.SetType = function (type) {
	if (this.typeLocked || AnnotationTypes.ORDER.indexOf(type) === -1) {
		return;
	}
	var wasComment = this.Type === AnnotationTypes.COMMENT;
	this.Type = type;
	// El amarillo es el color propio de los comentarios: al pasar de uno a otro tipo se cambia al color por defecto del nuevo.
	if (wasComment !== (type === AnnotationTypes.COMMENT)) {
		this.Color = AnnotationTypes.DefaultColor(type);
	}
};

AnnotationListSettings.prototype.SetColor = function (color) {
	if (AnnotationTypes.COLOR_CHOICES.indexOf(color) !== -1) {
		this.Color = color;
	}
};

AnnotationListSettings.prototype.ClearWork = function () {
	this.WorkId = null;
	this.WorkName = '';
};

AnnotationListSettings.prototype.SetWork = function (work) {
	this.WorkId = work.Id;
	this.WorkName = work.Name;
};

AnnotationListSettings.prototype.Errors = function () {
	var errors = [];
	if (this.Name.trim() === '') {
		errors.push('El nombre es obligatorio.');
	}
	return errors;
};

AnnotationListSettings.prototype.IsValid = function () {
	return this.Errors().length === 0;
};

AnnotationListSettings.prototype.FindPermission = function (identifier) {
	var wanted = identifier.trim().toLowerCase();
	for (var n = 0; n < this.Permissions.length; n++) {
		if (this.Permissions[n].Identifier.toLowerCase() === wanted) {
			return this.Permissions[n];
		}
	}
	return null;
};

AnnotationListSettings.prototype.IsOwner = function (identifier) {
	return this.Owner !== null && this.Owner.Identifier.toLowerCase() === identifier.trim().toLowerCase();
};

// Devuelve { Ok, Error }. No se agrega dos veces a la misma persona.
AnnotationListSettings.prototype.AddPermission = function (identifier, role) {
	var clean = String(identifier).trim();
	if (clean === '') {
		return { Ok: false, Error: 'Indicar un correo electrónico.' };
	}
	if (AnnotationListSettings.EMAIL_PATTERN.test(clean) === false) {
		return { Ok: false, Error: 'El correo electrónico indicado no es válido.' };
	}
	if (AnnotationListSettings.INVITE_ROLES.indexOf(role) === -1) {
		return { Ok: false, Error: 'Elegir un nivel de acceso.' };
	}
	if (this.IsOwner(clean)) {
		return { Ok: false, Error: 'La persona propietaria ya administra la lista.' };
	}
	if (this.FindPermission(clean) !== null) {
		return { Ok: false, Error: 'La persona ya tiene acceso a la lista.' };
	}
	this.Permissions.push({ Identifier: clean, Name: clean, Role: role });
	return { Ok: true, Error: '' };
};

AnnotationListSettings.prototype.SetRole = function (identifier, role) {
	var permission = this.FindPermission(identifier);
	if (permission !== null && AnnotationListSettings.INVITE_ROLES.indexOf(role) !== -1) {
		permission.Role = role;
	}
};

AnnotationListSettings.prototype.RemovePermission = function (identifier) {
	var wanted = identifier.trim().toLowerCase();
	this.Permissions = this.Permissions.filter(function (permission) {
		return permission.Identifier.toLowerCase() !== wanted;
	});
};

AnnotationListSettings.prototype.Result = function () {
	return {
		Name: this.Name.trim(),
		Type: this.Type,
		Color: this.Color,
		WorkId: this.WorkId,
		Permissions: this.Permissions.map(function (permission) {
			return { Identifier: permission.Identifier, Name: permission.Name, Role: permission.Role };
		})
	};
};
