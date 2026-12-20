export default GeographyOrder;

function GeographyOrder() {
};

// Ordena las geografías para un combo: cada nivel raíz seguido de sus descendientes,
// y al final los que tienen padre pero su propia etiqueta de raíz. Modifica los ítems recibidos.
GeographyOrder.ResolveRootCaptions = function (list) {
	var ret = [];
	// Marca a los que tienen padres y etiqueta de root
	for (var n = 0; n < list.length; n++) {
		if (list[n].RootCaption !== null && list[n].ParentId !== null) {
			list[n].ParentId = 0;
		}
	}
	// Pone a los de nivel cero
	for (var n = 0; n < list.length; n++) {
		if (list[n].ParentId === null) {
			GeographyOrder.ClassifyChildrenRecursive(ret, list[n], list, list[n]);
		}
	}
	// Pone al final a los que tienen padres y etiqueta de root
	for (var n = 0; n < list.length; n++) {
		if (list[n].ParentId === 0) {
			GeographyOrder.ClassifyChildrenRecursive(ret, list[n], list, list[n]);
		}
	}
	return ret;
};

// Igual que ResolveRootCaptions, pero sobre copias: el catálogo de geografías es compartido
// y modificarlo rompe la jerarquía (ParentId) para los demás que lo leen.
GeographyOrder.SortCopies = function (list) {
	var copies = [];
	for (var n = 0; n < list.length; n++) {
		copies.push(Object.assign({}, list[n]));
	}
	return GeographyOrder.ResolveRootCaptions(copies);
};

GeographyOrder.ClassifyChildrenRecursive = function (ret, root, list, promotedParent) {
	ret.push(promotedParent);
	for (var n = 0; n < list.length; n++) {
		if (list[n].ParentId === promotedParent.Id) {
			// Se fija si hay un grupo donde ponerse...
			list[n].RootCaption = root.RootCaption;
			GeographyOrder.ClassifyChildrenRecursive(ret, root, list, list[n]);
		}
	}
};
