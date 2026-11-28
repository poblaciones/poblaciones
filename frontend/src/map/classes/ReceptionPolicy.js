import AnnotationTypes from '@/map/classes/AnnotationTypes';

export default ReceptionPolicy;

ReceptionPolicy.TYPE_ORDER = AnnotationTypes.MENU_ORDER;
ReceptionPolicy.DEFAULT_TYPES = ['MARKER', 'COMMENT'];

// Política de recepción de la cartografía, configurada en el BackOffice.
// Enabled: interruptor general. Types: tipos habilitados. NotifyByEmail: un correo por elemento recibido.
function ReceptionPolicy(data) {
	var source = data || {};
	this.Enabled = !!source.Enabled;
	this.Types = ReceptionPolicy.DEFAULT_TYPES.slice();
	if (source.Types) {
		this.Types = source.Types.slice();
	}
	this.NotifyByEmail = !!source.NotifyByEmail;
}

ReceptionPolicy.prototype.AllowsType = function (type) {
	return this.Enabled && this.Types.indexOf(type) !== -1;
};

// Los tipos se ofrecen siempre en el mismo orden del menú de anotaciones.
ReceptionPolicy.prototype.MenuTypes = function () {
	var self = this;
	return ReceptionPolicy.TYPE_ORDER.filter(function (type) { return self.AllowsType(type); });
};

ReceptionPolicy.prototype.ButtonVisible = function () {
	return this.MenuTypes().length > 0;
};

ReceptionPolicy.prototype.CanSeeReceived = function (isOwnerOrAdministrator) {
	return this.Enabled && !!isOwnerOrAdministrator;
};
