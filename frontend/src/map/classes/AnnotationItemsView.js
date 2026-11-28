export default AnnotationItemsView;

AnnotationItemsView.STATUS_NEW = 'new';
AnnotationItemsView.STATUS_SEEN = 'seen';
AnnotationItemsView.STATUS_DONE = 'done';
AnnotationItemsView.STATUS_ALL = 'all';

AnnotationItemsView.STATUS_LABELS = { new: 'Nuevo', seen: 'Visto', done: 'Resuelto' };
AnnotationItemsView.STATUS_FILTER_LABELS = { all: 'Todos', new: 'Nuevos', seen: 'Vistos', done: 'Resueltos' };
AnnotationItemsView.STATUS_ACTION_LABELS = { new: 'Marcar como nuevo', seen: 'Marcar como visto', done: 'Marcar como resuelto' };

// Cada elemento trae Name; los recibidos suman Status. Es el mismo componente para listas propias, compartidas y recibidos.
function AnnotationItemsView(items) {
	this.items = items || [];
}

AnnotationItemsView.Normalize = function (text) {
	return String(text).normalize('NFD').replace(/[̀-ͯ]/g, '').toLowerCase().trim();
};

AnnotationItemsView.StatusTargets = function (status) {
	var all = [AnnotationItemsView.STATUS_NEW, AnnotationItemsView.STATUS_SEEN, AnnotationItemsView.STATUS_DONE];
	return all.filter(function (candidate) { return candidate !== status; });
};

AnnotationItemsView.prototype.StatusCounts = function () {
	var counts = { all: this.items.length, new: 0, seen: 0, done: 0 };
	for (var n = 0; n < this.items.length; n++) {
		counts[this.items[n].Status]++;
	}
	return counts;
};

// options: Query y Status (solo recibidos). Se listan todos los elementos, estén o no en la vista del mapa.
// Una búsqueda recorre todos los elementos, sin filtro de estado.
AnnotationItemsView.prototype.Filter = function (options) {
	var query = AnnotationItemsView.Normalize(options.Query || '');
	if (query !== '') {
		var found = this.items.filter(function (item) {
			return AnnotationItemsView.Normalize(item.Name).indexOf(query) !== -1;
		});
		return { Items: found, Total: found.length, Searching: true };
	}
	var scoped = this.items;
	var status = options.Status || AnnotationItemsView.STATUS_ALL;
	if (status !== AnnotationItemsView.STATUS_ALL) {
		scoped = scoped.filter(function (item) { return item.Status === status; });
	}
	return { Items: scoped, Total: scoped.length, Searching: false };
};

AnnotationItemsView.prototype.FooterText = function (result) {
	if (result.Searching) {
		return AnnotationItemsView.Count(result.Items.length, 'resultado', 'resultados');
	}
	return AnnotationItemsView.Count(result.Items.length, 'elemento', 'elementos');
};

AnnotationItemsView.Count = function (n, singular, plural) {
	if (n === 1) {
		return n + ' ' + singular;
	}
	return n + ' ' + plural;
};
