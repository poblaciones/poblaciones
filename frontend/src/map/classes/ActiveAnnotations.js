import AnnotationLists from '@/map/classes/AnnotationLists';
import AnnotationTypes from '@/map/classes/AnnotationTypes';
import AnnotationTime from '@/map/classes/AnnotationTime';
import ViewUrl from '@/map/classes/ViewUrl';
import userSettings from '@/common/js/userSettings';
import PanelType from '@/map/enums/PanelType';

export default ActiveAnnotations;

// Anotaciones del usuario: listas y elementos guardados en el servidor (/services/annotations).
// Se cuelga de SegMap.Annotations. Los errores del servidor se propagan a quien llama.
// config: configuración del servidor (config.User trae la sesión).
function ActiveAnnotations(config) {
	this.config = config;
	this.Lists = new AnnotationLists([]);
	this.Lists.onActivated = this.RememberActiveList.bind(this);
	// Estado que muestra el panel. Se declara completo para que Vue lo observe donde se lo use.
	// Mode: 'annotations' (listas propias y compartidas) o 'received' (buzón de la cartografía).
	// PanelOpen: el panel está montado en el panel izquierdo. Focus: elemento a mostrar en la ficha (Seq cambia en cada pedido).
	this.State = {
		Lists: this.Lists, Items: [], Received: [], HiddenListIds: [], Visible: false, Mode: ActiveAnnotations.MODE_ANNOTATIONS,
		PanelOpen: false, Focus: { Id: null, Seq: 0 }, ShapeEditId: null
	};
	// Elementos con el modelo del cliente (los del popup y el mapa), por id. Items trae su versión para el panel.
	this.elements = {};
	this.receivedElements = {};
}

ActiveAnnotations.PANEL_KEY = 'annotations';
// Preferencia de usuario con la última lista elegida; se recuerda entre sesiones.
ActiveAnnotations.LAST_LIST_SETTING = 'annotations_last_list';
ActiveAnnotations.SETTINGS_URL = '/services/user/SetSetting';
ActiveAnnotations.MODE_ANNOTATIONS = 'annotations';
ActiveAnnotations.MODE_RECEIVED = 'received';
// Los elementos recibidos se dibujan de un solo color, el mismo que usa el panel.
ActiveAnnotations.RECEIVED_COLOR = '#0e7490';

// Color de una lista que no guardó uno: se asigna por id para que sea el mismo en cada sesión.
ActiveAnnotations.ColorForList = function (listId) {
	return AnnotationTypes.LIST_COLORS[listId % AnnotationTypes.LIST_COLORS.length];
};

// Una lista de comentarios sin color guardado se ve amarilla.
ActiveAnnotations.ListColor = function (list) {
	// El servidor guarda el color en minúsculas; la paleta del cliente está en mayúsculas.
	if (list.Color) {
		return list.Color.toUpperCase();
	}
	if (list.Type === AnnotationTypes.COMMENT) {
		return AnnotationTypes.COMMENT_COLOR;
	}
	return ActiveAnnotations.ColorForList(list.Id);
};

// «2026-11-24 10:30:00» pasa a «24/11/2026».
ActiveAnnotations.DateText = function (timestamp) {
	if (!timestamp) {
		return '';
	}
	return timestamp.substr(8, 2) + '/' + timestamp.substr(5, 2) + '/' + timestamp.substr(0, 4);
};

ActiveAnnotations.DateTimeText = function (timestamp) {
	if (!timestamp) {
		return '';
	}
	return ActiveAnnotations.DateText(timestamp) + ' ' + timestamp.substr(11, 5);
};

// Autor de un elemento cuya cuenta ya no existe.
ActiveAnnotations.DELETED_ACCOUNT = 'Cuenta eliminada';

// Versión para el panel de un elemento del cliente: Name es el título y Description, el comentario.
ActiveAnnotations.PanelItem = function (element) {
	return {
		Id: element.Id,
		ListId: element.AnnotationId,
		Type: element.Type,
		Name: element.Description,
		Description: element.DescriptionLong,
		Date: element.Date,
		CreatedAt: element.CreatedAt,
		UpdatedAt: element.UpdatedAt,
		Envelope: element.Envelope,
		Url: element.Url,
		Author: element.AuthorName || ActiveAnnotations.DELETED_ACCOUNT,
		AuthorEmail: element.AuthorEmail,
		Blocks: element.Blocks
	};
};

// Estado en el servidor: lista cargada con sus elementos.
ActiveAnnotations.prototype.Repermission = function (element) {
	this.elements[element.Id] = element;
	var panelItem = ActiveAnnotations.PanelItem(element);
	var position = this.IndexOfItem(element.Id);
	if (position === -1) {
		this.State.Items.push(panelItem);
	} else {
		this.State.Items.splice(position, 1, panelItem);
	}
};

ActiveAnnotations.prototype.Forget = function (itemId) {
	delete this.elements[itemId];
	var position = this.IndexOfItem(itemId);
	if (position !== -1) {
		this.State.Items.splice(position, 1);
	}
};

ActiveAnnotations.prototype.ForgetList = function (listId) {
	var ids = this.State.Items.filter(function (item) { return item.ListId === listId; }).map(function (item) { return item.Id; });
	for (var n = 0; n < ids.length; n++) {
		this.Forget(ids[n]);
	}
	this.State.HiddenListIds = this.State.HiddenListIds.filter(function (id) { return id !== listId; });
};

ActiveAnnotations.prototype.IndexOfItem = function (itemId) {
	for (var n = 0; n < this.State.Items.length; n++) {
		if (this.State.Items[n].Id === itemId) {
			return n;
		}
	}
	return -1;
};

ActiveAnnotations.prototype.FindElement = function (itemId) {
	return this.elements[itemId];
};

// Carga los elementos de todas las listas y reemplaza lo conocido.
ActiveAnnotations.prototype.LoadAllItems = function () {
	var loc = this;
	var requests = this.Lists.lists.map(function (list) { return loc.LoadItems(list.Id); });
	return Promise.all(requests).then(function (groups) {
		loc.State.Items.splice(0, loc.State.Items.length);
		loc.elements = {};
		groups.forEach(function (items) {
			items.forEach(function (element) { loc.Repermission(element); });
		});
		loc.Redraw();
	});
};

// Recarga los elementos de una lista, por ejemplo tras importar.
ActiveAnnotations.prototype.ReloadList = function (listId) {
	var loc = this;
	var old = this.State.Items.filter(function (item) { return item.ListId === listId; }).map(function (item) { return item.Id; });
	return this.LoadItems(listId).then(function (items) {
		old.forEach(function (id) { loc.Forget(id); });
		items.forEach(function (element) { loc.Repermission(element); });
		loc.Redraw();
	});
};

// Quita del cliente una lista que ya no existe o que se dejó de ver, con sus elementos.
ActiveAnnotations.prototype.DropList = function (listId) {
	this.ForgetList(listId);
	this.Lists.Remove(listId);
	this.Redraw();
};

ActiveAnnotations.prototype.IsListHidden = function (listId) {
	return this.State.HiddenListIds.indexOf(listId) !== -1;
};

ActiveAnnotations.prototype.ToggleListVisibility = function (list) {
	if (this.IsListHidden(list.Id)) {
		this.State.HiddenListIds = this.State.HiddenListIds.filter(function (id) { return id !== list.Id; });
	} else {
		this.State.HiddenListIds = this.State.HiddenListIds.concat([list.Id]);
	}
	this.Redraw();
};

ActiveAnnotations.prototype.SetVisible = function (visible) {
	this.State.Visible = visible;
	this.Redraw();
};

// Sincroniza el mapa con el estado: solo se dibujan los elementos de listas visibles, con el panel abierto o minimizado.
ActiveAnnotations.prototype.Redraw = function () {
	var annotator = window.SegMap.MapsApi.Annotations;
	annotator.clearElements();
	if (this.State.Visible === false) {
		return;
	}
	if (this.State.Mode === ActiveAnnotations.MODE_RECEIVED) {
		this.DrawReceived(annotator);
		return;
	}
	for (var id in this.elements) {
		if (this.elements.hasOwnProperty(id)) {
			this.DrawElement(annotator, this.elements[id]);
		}
	}
};

ActiveAnnotations.prototype.DrawReceived = function (annotator) {
	for (var id in this.receivedElements) {
		if (this.receivedElements.hasOwnProperty(id)) {
			var element = this.receivedElements[id];
			var color = ActiveAnnotations.RECEIVED_COLOR;
			if (element.Type === AnnotationTypes.COMMENT) {
				color = AnnotationTypes.COMMENT_COLOR;
			}
			annotator.addElement(Object.assign({}, element, { Color: color }));
		}
	}
};

ActiveAnnotations.prototype.DrawElement = function (annotator, element) {
	if (AnnotationTypes.HasGeometry(element.Type) === false || this.IsListHidden(element.AnnotationId)) {
		return;
	}
	var list = this.Lists.Find(element.AnnotationId);
	var color = null;
	if (list !== null) {
		color = list.Color;
	}
	annotator.addElement(Object.assign({}, element, { Color: color }));
};

ActiveAnnotations.REOPEN_KEY = 'mp-annotations-reopen-list';

// Al abrir el visor: si se llegó desde una lista con cartografía base, se reabre el panel en esa lista;
// si no, solo se cargan las listas, que hacen falta para dibujar.
ActiveAnnotations.prototype.Start = function () {
	var listId = sessionStorage.getItem(ActiveAnnotations.REOPEN_KEY);
	if (listId === null) {
		return this.LoadLists();
	}
	sessionStorage.removeItem(ActiveAnnotations.REOPEN_KEY);
	var loc = this;
	return this.ShowPanel().then(function () {
		loc.Lists.Activate(parseInt(listId, 10));
	});
};

// Abre otra cartografía; al cargarse, Start reabre el panel en la lista indicada.
ActiveAnnotations.prototype.OpenWorkOfList = function (list, workId) {
	sessionStorage.setItem(ActiveAnnotations.REOPEN_KEY, String(list.Id));
	window.location = '/map/' + workId;
};

// Muestra las anotaciones y abre el panel izquierdo con las listas y sus elementos.
// Quien todavía no tiene listas propias recibe una por tipo.
ActiveAnnotations.prototype.ShowPanel = function () {
	var loc = this;
	return this.LoadLists().then(function () {
		if (loc.Lists.Mine().length === 0) {
			return loc.CreateDefaultLists();
		}
		return null;
	}).then(function () {
		return loc.LoadAllItems();
	}).then(function () {
		loc.State.Mode = ActiveAnnotations.MODE_ANNOTATIONS;
		loc.SetVisible(true);
		loc.OpenLeftPanel();
	});
};

ActiveAnnotations.prototype.OpenLeftPanel = function () {
	window.Panels.Left.Add({ panelType: PanelType.AnnotationsPanel, Key: { Id: ActiveAnnotations.PANEL_KEY } });
};

// Cierra el panel y deja de mostrar las anotaciones en el mapa.
ActiveAnnotations.prototype.HidePanel = function () {
	this.SetVisible(false);
	window.Panels.Left.doClose(null, ActiveAnnotations.PANEL_KEY);
};

// Clic sobre un elemento del mapa: abre el panel, si estaba cerrado, con la ficha del elemento.
ActiveAnnotations.prototype.ShowElement = function (itemId) {
	if (this.State.Mode === ActiveAnnotations.MODE_ANNOTATIONS) {
		var element = this.elements[itemId];
		if (element === undefined) {
			return;
		}
		this.Lists.Activate(element.AnnotationId);
	} else if (this.receivedElements[itemId] === undefined) {
		return;
	}
	this.State.Focus = { Id: itemId, Seq: this.State.Focus.Seq + 1 };
	var annotator = window.SegMap.MapsApi.Annotations;
	annotator.clearSelection();
	annotator.selectElement(itemId);
	this.OpenLeftPanel();
};

// Crea, en orden, las listas propias por defecto de cada tipo.
ActiveAnnotations.prototype.CreateDefaultLists = function () {
	var loc = this;
	var chain = Promise.resolve();
	AnnotationTypes.ORDER.forEach(function (type) {
		chain = chain.then(function () {
			return loc.CreateDefaultList(type);
		});
	});
	return chain;
};

ActiveAnnotations.prototype.CreateDefaultList = function (type) {
	var loc = this;
	return this.CreateList(this.Lists.DefaultListFor(type)).then(function (created) {
		loc.Lists.Add(created);
		return created;
	});
};

// Antes del alta de un elemento: si ninguna lista editable admite su tipo, se crea la lista por defecto.
ActiveAnnotations.prototype.EnsureListForType = function (type) {
	if (this.Lists.Editable(type).length > 0) {
		return Promise.resolve(null);
	}
	return this.CreateDefaultList(type);
};

ActiveAnnotations.prototype.Url = function (method) {
	return window.host + '/services/annotations/' + method;
};

// Reemplaza las listas por las del servidor. Solo corresponde con sesión iniciada.
ActiveAnnotations.prototype.LoadLists = function () {
	var loc = this;
	return window.SegMap.Get(this.Url('GetLists')).then(function (res) {
		loc.Lists.lists = res.data.map(ActiveAnnotations.ListFromServer);
		loc.Lists.Restore(userSettings.Get(loc.config.User, ActiveAnnotations.LAST_LIST_SETTING, null));
		return loc.Lists.lists;
	});
};

// La última lista elegida queda en las preferencias del usuario para abrir en ella la próxima vez.
ActiveAnnotations.prototype.RememberActiveList = function (listId) {
	return userSettings.Set(this.config.User, ActiveAnnotations.SETTINGS_URL, ActiveAnnotations.LAST_LIST_SETTING, listId);
};

ActiveAnnotations.prototype.LoadList = function (listId) {
	return window.SegMap.Get(this.Url('GetList'), { params: { l: listId } }).then(function (res) {
		return ActiveAnnotations.ListFromServer(res.data);
	});
};

ActiveAnnotations.prototype.CreateList = function (list) {
	return window.SegMap.Post(this.Url('CreateList'), { d: ActiveAnnotations.ListToServer(list) }).then(function (res) {
		return ActiveAnnotations.ListFromServer(res.data);
	});
};

ActiveAnnotations.prototype.UpdateList = function (list) {
	return window.SegMap.Post(this.Url('UpdateList'), { l: list.Id, d: ActiveAnnotations.ListToServer(list) }).then(function (res) {
		return ActiveAnnotations.ListFromServer(res.data);
	});
};

ActiveAnnotations.prototype.DeleteList = function (listId) {
	return window.SegMap.Post(this.Url('DeleteList'), { l: listId });
};

ActiveAnnotations.prototype.StopViewingList = function (listId) {
	return window.SegMap.Post(this.Url('StopViewingList'), { l: listId });
};

ActiveAnnotations.prototype.LoadItems = function (listId) {
	return window.SegMap.Get(this.Url('GetListItems'), { params: { l: listId } }).then(function (res) {
		return res.data.map(ActiveAnnotations.ItemFromServer);
	});
};

ActiveAnnotations.prototype.CreateItem = function (listId, element) {
	return window.SegMap.Post(this.Url('CreateItem'), { l: listId, d: ActiveAnnotations.ItemToServer(element) }).then(function (res) {
		return ActiveAnnotations.ItemFromServer(res.data);
	});
};

ActiveAnnotations.prototype.UpdateItem = function (element) {
	return window.SegMap.Post(this.Url('UpdateItem'), { i: element.Id, d: ActiveAnnotations.ItemToServer(element) }).then(function (res) {
		return ActiveAnnotations.ItemFromServer(res.data);
	});
};

// Edición de la ubicación o la forma en el mapa. Mientras dura, State.ShapeEditId tiene el id del elemento.
ActiveAnnotations.prototype.StartShapeEdit = function (itemId) {
	var element = this.elements[itemId];
	var list = this.Lists.Find(element.AnnotationId);
	if (this.IsListHidden(list.Id)) {
		this.ToggleListVisibility(list);
	}
	var annotator = window.SegMap.MapsApi.Annotations;
	annotator.centerOnElement(element);
	var loc = this;
	var started = annotator.startShapeEdit(itemId, function () {
		loc.State.ShapeEditId = null;
	});
	if (started) {
		this.State.ShapeEditId = itemId;
	}
	return started;
};

// Guarda la geometría editada. Si el servidor falla, el mapa vuelve a la forma guardada.
ActiveAnnotations.prototype.AcceptShapeEdit = function () {
	var itemId = this.State.ShapeEditId;
	var points = window.SegMap.MapsApi.Annotations.finishShapeEdit(true);
	if (points === null) {
		return Promise.resolve(null);
	}
	var loc = this;
	return this.UpdateItem(Object.assign({}, this.elements[itemId], { Geometry: points })).then(function (updated) {
		loc.Repermission(updated);
		loc.Redraw();
		return updated;
	}).catch(function (error) {
		loc.Redraw();
		throw error;
	});
};

ActiveAnnotations.prototype.CancelShapeEdit = function () {
	window.SegMap.MapsApi.Annotations.finishShapeEdit(false);
};

ActiveAnnotations.prototype.DeleteItem = function (itemId) {
	return window.SegMap.Post(this.Url('DeleteItem'), { i: itemId });
};

// Responder un comentario suma un bloque a su contenido. Cada llamada devuelve el comentario completo.
ActiveAnnotations.prototype.AddBlock = function (itemId, text) {
	return this.SaveBlock('AddItemBlock', { i: itemId, t: text });
};

ActiveAnnotations.prototype.UpdateBlock = function (blockId, text) {
	return this.SaveBlock('UpdateItemBlock', { b: blockId, t: text });
};

ActiveAnnotations.prototype.DeleteBlock = function (blockId) {
	return this.SaveBlock('DeleteItemBlock', { b: blockId });
};

ActiveAnnotations.prototype.SaveBlock = function (method, params) {
	var loc = this;
	return window.SegMap.Post(this.Url(method), params).then(function (res) {
		var element = ActiveAnnotations.ItemFromServer(res.data);
		loc.Repermission(element);
		return element;
	});
};

// Opciones del popup de edición de una lista. La cartografía abierta es la única que se puede fijar como base.
// settings: opciones de AnnotationListSettings (para una lista nueva se completan tipo, color y propietaria).
ActiveAnnotations.prototype.ListConfigOptions = function (list, settings) {
	var options = { list: list, currentWork: null, settings: Object.assign({}, settings) };
	var work = window.SegMap.Work.Current;
	if (work !== null) {
		options.currentWork = { Id: work.Id, Name: work.Metadata.Name };
	}
	if (list === null) {
		var user = this.config.User;
		options.settings.Color = AnnotationTypes.DefaultColor(options.settings.LockedType || options.settings.Type);
		if (options.settings.Color !== AnnotationTypes.COMMENT_COLOR) {
			options.settings.Color = this.Lists.NextColor();
		}
		options.settings.Owner = { Identifier: user.User, Name: (user.Firstname + ' ' + user.Lastname).trim() };
	}
	return options;
};

// Alta de una lista: se configura en el popup y se guarda en el servidor.
// lockedType: tipo fijo cuando se crea desde el alta de un elemento; sin él, se propone un marcador.
ActiveAnnotations.prototype.RequestNewList = function (lockedType) {
	var loc = this;
	var settings = { Type: AnnotationTypes.MARKER };
	if (lockedType) {
		settings.LockedType = lockedType;
	}
	return window.Popups.ListConfig.show(this.ListConfigOptions(null, settings)).then(function (result) {
		if (result === null) {
			return null;
		}
		return loc.CreateList(result);
	});
};

// Elemento completado en el popup de alta: se guarda en la lista elegida y recién entonces se muestra.
// Dibujar muestra las anotaciones, para que se vea lo recién creado.
ActiveAnnotations.prototype.AddDrawn = function (element) {
	var loc = this;
	return this.CreateItem(element.AnnotationId, element).then(function (saved) {
		loc.Repermission(saved);
		loc.State.Visible = true;
		loc.Redraw();
	});
};

// Vistas: favoritos de navegación. Guardan la dirección del visor y no se dibujan en el mapa.

ActiveAnnotations.prototype.NewViewElement = function () {
	var work = window.SegMap.Work.Current;
	var workName = null;
	if (work && work.Metadata) {
		workName = work.Metadata.Name;
	}
	return {
		Id: 'temp-view',
		Type: AnnotationTypes.VIEW,
		Description: ViewUrl.SuggestedTitle(workName),
		DescriptionLong: '',
		Url: window.SegMap.SaveRoute.CurrentUrl(),
		Geometry: [],
		Envelope: null,
		Color: null
	};
};

// Guardar vista: toma la dirección actual y pide título, descripción y lista. Se resuelve al guardarse o cancelarse.
ActiveAnnotations.prototype.SaveView = function () {
	var loc = this;
	var element = this.NewViewElement();
	var requestNewList = function () {
		return loc.RequestNewList(AnnotationTypes.VIEW);
	};
	return this.EnsureListForType(AnnotationTypes.VIEW).then(function () {
		return window.Popups.AnnotationItem.show(element, loc.Lists, requestNewList);
	}).then(function (completed) {
		if (completed === null) {
			return null;
		}
		return loc.CreateItem(completed.AnnotationId, completed).then(function (saved) {
			loc.Repermission(saved);
			return saved;
		});
	});
};

// Con la ruta deshabilitada, nada reescribe la dirección mientras la página se recarga.
ActiveAnnotations.prototype.RestoreView = function (item) {
	window.SegMap.SaveRoute.Disabled = true;
	ViewUrl.Restore(item.Url, window.location, window.history);
};

ActiveAnnotations.prototype.OpenView = function (item) {
	ViewUrl.OpenInNewTab(item.Url, window.location, window);
};

// Importación y exportación de los elementos de una lista.

// Con preview en verdadero el servidor solo valida el archivo; si no, guarda las filas válidas.
ActiveAnnotations.prototype.ImportItems = function (listId, format, content, preview) {
	return window.SegMap.Post(this.Url('ImportItems'), { l: listId, f: format, t: content, p: preview }).then(function (res) {
		return res.data;
	});
};

// Devuelve { FileName, MimeType, Content } para guardar como archivo.
ActiveAnnotations.prototype.ExportItems = function (listId, format) {
	return window.SegMap.Get(this.Url('ExportItems'), { params: { l: listId, f: format } }).then(function (res) {
		return res.data;
	});
};

// Guarda un archivo { FileName, MimeType, Content } en el equipo de quien usa el visor.
ActiveAnnotations.SaveFile = function (file) {
	var blob = new Blob([file.Content], { type: file.MimeType + ';charset=utf-8;' });
	var url = URL.createObjectURL(blob);
	var link = document.createElement('a');
	link.href = url;
	link.download = file.FileName;
	document.body.appendChild(link);
	link.click();
	document.body.removeChild(link);
	setTimeout(function () { URL.revokeObjectURL(url); }, 1000);
};

// Abre el popup de importación de una lista. Se resuelve al cerrarlo, con la cantidad de elementos importados.
ActiveAnnotations.prototype.ShowImport = function (list) {
	var loc = this;
	return window.Popups.ImportItems.show({
		List: { Id: list.Id, Name: list.Name, Type: list.Type },
		preview: function (format, content) { return loc.ImportItems(list.Id, format, content, true); },
		import: function (format, content) { return loc.ImportItems(list.Id, format, content, false); },
		saveFile: ActiveAnnotations.SaveFile
	});
};

// Exporta una lista y descarga el archivo.
ActiveAnnotations.prototype.ExportAndSave = function (listId, format) {
	return this.ExportItems(listId, format).then(ActiveAnnotations.SaveFile);
};

// Buzón de la cartografía: comentarios de visitantes, con o sin sesión.

// Los recibidos se piden con el id publicado de la cartografía abierta; el servidor exige administrarla.
ActiveAnnotations.prototype.ReceivedParams = function (extra) {
	return Object.assign({ w: window.SegMap.Work.Current.Id }, extra);
};

ActiveAnnotations.prototype.LoadReceived = function () {
	return window.SegMap.Get(this.Url('GetReceivedItems'), { params: this.ReceivedParams({}) }).then(function (res) {
		return res.data.Items.map(ActiveAnnotations.ReceivedFromServer);
	});
};

ActiveAnnotations.prototype.SetReceivedStatus = function (itemId, status) {
	var args = this.ReceivedParams({ i: itemId, s: ActiveAnnotations.ReceivedStatusToServer(status) });
	return window.SegMap.Post(this.Url('SetReceivedStatus'), args).then(function (res) {
		return ActiveAnnotations.ReceivedFromServer(res.data);
	});
};

ActiveAnnotations.prototype.UpdateReceivedItem = function (element) {
	var args = this.ReceivedParams({ i: element.Id, d: ActiveAnnotations.ItemToServer(element) });
	return window.SegMap.Post(this.Url('UpdateReceivedItem'), args).then(function (res) {
		return ActiveAnnotations.ReceivedFromServer(res.data);
	});
};

ActiveAnnotations.prototype.DeleteReceivedItem = function (itemId) {
	return window.SegMap.Post(this.Url('DeleteReceivedItem'), this.ReceivedParams({ i: itemId }));
};

ActiveAnnotations.prototype.ExportReceivedAndSave = function (format) {
	var params = this.ReceivedParams({ f: format });
	return window.SegMap.Get(this.Url('ExportReceivedItems'), { params: params }).then(function (res) {
		ActiveAnnotations.SaveFile(res.data);
	});
};

ActiveAnnotations.prototype.RepermissionReceived = function (element) {
	this.receivedElements[element.Id] = element;
	var panelItem = ActiveAnnotations.ReceivedPanelItem(element);
	var position = this.IndexOfReceived(element.Id);
	if (position === -1) {
		this.State.Received.push(panelItem);
	} else {
		this.State.Received.splice(position, 1, panelItem);
	}
};

ActiveAnnotations.prototype.ForgetReceived = function (itemId) {
	delete this.receivedElements[itemId];
	var position = this.IndexOfReceived(itemId);
	if (position !== -1) {
		this.State.Received.splice(position, 1);
	}
};

ActiveAnnotations.prototype.IndexOfReceived = function (itemId) {
	for (var n = 0; n < this.State.Received.length; n++) {
		if (this.State.Received[n].Id === itemId) {
			return n;
		}
	}
	return -1;
};

ActiveAnnotations.prototype.FindReceived = function (itemId) {
	return this.receivedElements[itemId];
};

// Abre el buzón en el panel izquierdo y dibuja lo recibido en el mapa.
ActiveAnnotations.prototype.ShowReceived = function () {
	var loc = this;
	return this.LoadReceived().then(function (items) {
		loc.State.Received.splice(0, loc.State.Received.length);
		loc.receivedElements = {};
		items.forEach(function (element) { loc.RepermissionReceived(element); });
		loc.State.Mode = ActiveAnnotations.MODE_RECEIVED;
		loc.SetVisible(true);
		window.Panels.Left.Add({ panelType: PanelType.AnnotationsPanel, Key: { Id: ActiveAnnotations.PANEL_KEY } });
	});
};

ActiveAnnotations.DESTINATION_RECEPTION = 'RECEPTION';

ActiveAnnotations.prototype.IsReceptionDestination = function () {
	return window.SegMap.toolbarStates.annotationDestination === ActiveAnnotations.DESTINATION_RECEPTION;
};

ActiveAnnotations.prototype.LoadCommentCaptcha = function () {
	return window.SegMap.Get(this.Url('GetCommentCaptcha')).then(function (res) {
		return res.data;
	});
};

ActiveAnnotations.prototype.SolveCommentCaptcha = function (answer) {
	return window.SegMap.Post(this.Url('SolveCommentCaptcha'), { a: answer });
};

// payload: lo que arma el popup de envío (Type, Title, Description, Geometry, Contact, Anonymous).
ActiveAnnotations.prototype.SendComment = function (workId, payload) {
	var data = ActiveAnnotations.ItemToServer({
		Type: payload.Type,
		Description: payload.Title,
		DescriptionLong: payload.Description,
		Color: null,
		Geometry: payload.Geometry
	});
	return window.SegMap.Post(this.Url('SendComment'), { w: workId, d: data, c: payload.Contact, a: payload.Anonymous });
};

// Abre el popup de envío al buzón. Se resuelve al cerrarlo, con true si el comentario se envió.
ActiveAnnotations.prototype.ShowCommentSend = function (element) {
	var loc = this;
	var work = window.SegMap.Work.Current;
	var user = this.config.User;
	return window.Popups.CommentSend.show({
		Type: element.Type,
		WorkName: work.Metadata.Name,
		AuthorName: work.Metadata.Authors,
		UserName: (user.Firstname + ' ' + user.Lastname).trim(),
		Logged: user.Logged,
		CaptchaSolved: false,
		Geometry: element.Geometry,
		loadCaptcha: function () { return loc.LoadCommentCaptcha(); },
		solveCaptcha: function (answer) { return loc.SolveCommentCaptcha(answer); },
		send: function (payload) { return loc.SendComment(work.Id, payload); }
	});
};

// Conversión entre el modelo del servidor (Caption, Description, Geometry GeoJSON, color sin «#»)
// y el del cliente (Description = título, DescriptionLong = comentario, Geometry como lista de {lat, lng}).
ActiveAnnotations.TYPE_POINT = 'Point';
ActiveAnnotations.TYPE_LINE = 'LineString';
ActiveAnnotations.TYPE_POLYGON = 'Polygon';

ActiveAnnotations.ListFromServer = function (list) {
	var result = {
		Id: list.Id,
		Name: list.Name,
		Role: list.Role,
		Type: list.Type,
		WorkId: list.WorkId,
		WorkName: list.WorkName,
		OwnerName: list.OwnerName,
		ItemCount: list.ItemCount
	};
	result.Color = ActiveAnnotations.ListColor({ Id: list.Id, Type: list.Type, Color: list.Color });
	if (list.Permissions !== undefined) {
		result.Permissions = list.Permissions;
	}
	if (list.Owner !== undefined) {
		result.Owner = list.Owner;
	}
	return result;
};

ActiveAnnotations.ListToServer = function (list) {
	return {
		Name: list.Name,
		Type: list.Type,
		Color: list.Color,
		WorkId: list.WorkId,
		Permissions: list.Permissions
	};
};

ActiveAnnotations.ColorFromServer = function (color) {
	if (color === null || color === undefined || color === '') {
		return null;
	}
	return '#' + color;
};

ActiveAnnotations.ColorToServer = function (color) {
	if (color === null || color === undefined || color === '') {
		return null;
	}
	return String(color).replace('#', '');
};

ActiveAnnotations.GeometryFromServer = function (geometry) {
	var positions = [];
	if (geometry.type === ActiveAnnotations.TYPE_POINT) {
		positions = [geometry.coordinates];
	}
	if (geometry.type === ActiveAnnotations.TYPE_LINE) {
		positions = geometry.coordinates;
	}
	if (geometry.type === ActiveAnnotations.TYPE_POLYGON) {
		positions = ActiveAnnotations.OpenRing(geometry.coordinates[0]);
	}
	return positions.map(function (position) {
		return { lat: position[1], lng: position[0] };
	});
};

// El servidor guarda los anillos cerrados; el visor trabaja con el anillo abierto.
ActiveAnnotations.OpenRing = function (ring) {
	return ring.slice(0, ring.length - 1);
};

ActiveAnnotations.GeometryToServer = function (type, points) {
	var positions = points.map(function (point) {
		return [point.lng, point.lat];
	});
	if (type === 'MARKER' || type === 'COMMENT') {
		return { type: ActiveAnnotations.TYPE_POINT, coordinates: positions[0] };
	}
	if (type === 'LINE') {
		return { type: ActiveAnnotations.TYPE_LINE, coordinates: positions };
	}
	if (type === 'POLYGON') {
		return { type: ActiveAnnotations.TYPE_POLYGON, coordinates: [positions.concat([positions[0]])] };
	}
	throw new Error('Tipo de elemento desconocido: ' + type);
};

ActiveAnnotations.Envelope = function (points) {
	var min = { Lat: points[0].lat, Lon: points[0].lng };
	var max = { Lat: points[0].lat, Lon: points[0].lng };
	for (var n = 1; n < points.length; n++) {
		min.Lat = Math.min(min.Lat, points[n].lat);
		min.Lon = Math.min(min.Lon, points[n].lng);
		max.Lat = Math.max(max.Lat, points[n].lat);
		max.Lon = Math.max(max.Lon, points[n].lng);
	}
	return { Min: min, Max: max };
};

ActiveAnnotations.ItemFromServer = function (item) {
	var points = [];
	var envelope = null;
	if (item.Geometry) {
		points = ActiveAnnotations.GeometryFromServer(item.Geometry);
		envelope = ActiveAnnotations.Envelope(points);
	}
	return {
		Id: item.Id,
		AnnotationId: item.ListId,
		Type: item.Type,
		Name: item.Caption,
		Description: item.Caption,
		DescriptionLong: ActiveAnnotations.LongDescription(item),
		Color: ActiveAnnotations.ColorFromServer(item.Color),
		Geometry: points,
		Envelope: envelope,
		Url: item.Url,
		Date: ActiveAnnotations.DateText(item.Created),
		CreatedAt: item.Created,
		UpdatedAt: item.Updated,
		AuthorName: item.AuthorName,
		AuthorEmail: item.AuthorEmail,
		Blocks: ActiveAnnotations.BlocksFromServer(item.Blocks),
		LengthMeters: item.LengthMeters,
		AreaSquareMeters: item.AreaSquareMeters
	};
};

// El texto de un comentario con bloques es el del primero, que es el que resume el elemento en el mapa.
ActiveAnnotations.LongDescription = function (item) {
	if (item.Blocks && item.Blocks.length > 0) {
		return item.Blocks[0].Text;
	}
	return item.Description;
};

ActiveAnnotations.BlockWhenTitle = function (block) {
	var title = 'Escrito el ' + ActiveAnnotations.DateTimeText(block.Created);
	if (block.Updated !== block.Created) {
		title += '\nModificado el ' + ActiveAnnotations.DateTimeText(block.Updated);
	}
	return title;
};

// Solo los comentarios de listas tienen bloques; en el resto el servidor no envía la propiedad.
ActiveAnnotations.BlocksFromServer = function (blocks) {
	if (!blocks) {
		return undefined;
	}
	return blocks.map(function (block) {
		return {
			Id: block.Id,
			Text: block.Text,
			Author: block.AuthorName || ActiveAnnotations.DELETED_ACCOUNT,
			AuthorEmail: block.AuthorEmail,
			When: AnnotationTime.Ago('', block.Created),
			Edited: block.Updated !== block.Created,
			WhenTitle: ActiveAnnotations.BlockWhenTitle(block),
			Mine: block.Mine
		};
	});
};

ActiveAnnotations.RECEIVED_STATUS_FROM_SERVER = { N: 'new', V: 'seen', R: 'done' };

ActiveAnnotations.ReceivedStatusFromServer = function (status) {
	return ActiveAnnotations.RECEIVED_STATUS_FROM_SERVER[status];
};

ActiveAnnotations.ReceivedStatusToServer = function (status) {
	for (var code in ActiveAnnotations.RECEIVED_STATUS_FROM_SERVER) {
		if (ActiveAnnotations.RECEIVED_STATUS_FROM_SERVER[code] === status) {
			return code;
		}
	}
	throw new Error('Estado de elemento recibido desconocido: ' + status);
};

ActiveAnnotations.ReceivedFromServer = function (item) {
	var element = ActiveAnnotations.ItemFromServer(item);
	element.Status = ActiveAnnotations.ReceivedStatusFromServer(item.Status);
	return element;
};

// Versión para el panel de un recibido: suma autor y estado, y no pertenece a ninguna lista.
ActiveAnnotations.ReceivedPanelItem = function (element) {
	var author = element.AuthorName;
	if (!author) {
		author = 'Anónimo';
	}
	return {
		Id: element.Id,
		Type: element.Type,
		Name: element.Description,
		Description: element.DescriptionLong,
		Date: element.Date,
		CreatedAt: element.CreatedAt,
		UpdatedAt: element.UpdatedAt,
		Envelope: element.Envelope,
		Author: author,
		AuthorEmail: element.AuthorEmail,
		Status: element.Status
	};
};

ActiveAnnotations.ItemToServer = function (element) {
	var data = {
		Type: element.Type,
		Caption: element.Description,
		Description: element.DescriptionLong,
		Color: ActiveAnnotations.ColorToServer(element.Color)
	};
	if (AnnotationTypes.HasGeometry(element.Type)) {
		data.Geometry = ActiveAnnotations.GeometryToServer(element.Type, element.Geometry);
	} else {
		data.Url = element.Url;
	}
	return data;
};
