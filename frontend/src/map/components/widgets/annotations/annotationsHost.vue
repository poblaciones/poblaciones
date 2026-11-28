<template>
	<div class="annHost">
		<annotations-panel :mode="state.Mode" :lists="state.Lists" :items="panelItems" :focus="state.Focus"
											 :hiddenListIds="state.HiddenListIds" :canManageReceived="true" @changeStatus="changeStatus"
											 @close="closePanel" @toggleVisibility="toggleVisibility" @selectList="selectList"
											 @newList="newList" @configure="configure" @download="download" @import="importItems"
											 @delete="removeList" @stopViewing="stopViewing"
											 @pick="pick" @goTo="goTo" @goToView="goToView" @openView="openView" @edit="edit" @remove="removeItem" :editingShapeId="state.ShapeEditId"
											 @editShape="editShape" @acceptShape="acceptShape" @cancelShape="cancelShape"
											 @reply="reply" @editBlock="editBlock" @removeBlock="removeBlock" />
	</div>
</template>

<script>
	import AnnotationsPanel from '@/map/components/widgets/annotations/annotationsPanel';
	import ActiveAnnotations from '@/map/classes/ActiveAnnotations';
	import err from '@/common/framework/err';
	import EscapeCloseHandler from '@/map/classes/EscapeCloseHandler';

	// Conecta el panel de anotaciones con SegMap.Annotations: cada evento del panel se resuelve acá,
	// con los popups y las llamadas al servidor. El panel no guarda nada por su cuenta.
	export default {
		name: 'annotationsHost',
		components: {
			AnnotationsPanel
		},
		data() {
			return {
				state: window.SegMap.Annotations.State
			};
		},
		computed: {
			annotations() {
				return window.SegMap.Annotations;
			},
			isReceived() {
				return this.state.Mode === ActiveAnnotations.MODE_RECEIVED;
			},
			panelItems() {
				if (this.isReceived) {
					return this.state.Received;
				}
				return this.state.Items;
			}
		},
		// El menú «Anotaciones» de la barra se tilda mientras el panel está abierto.
		mounted() {
			window.SegMap.toolbarStates.annotationsPanelOpen = true;
		},
		beforeDestroy() {
			window.SegMap.toolbarStates.annotationsPanelOpen = false;
			this.state.Focus = { Id: null, Seq: this.state.Focus.Seq };
		},
		methods: {
			// Los errores del servidor se informan en un cuadro de diálogo.
			report(promise, code, action) {
				return promise.catch(function (error) {
					err.errDialog(code, action, error);
				});
			},
			// Pide confirmación antes de una acción destructiva y la ejecuta solo si se acepta.
			askConfirmation(confirmation, action) {
				return window.Popups.ConfirmAction.show(confirmation).then(function (confirmed) {
					if (confirmed) {
						return action();
					}
					return null;
				});
			},
			// Cerrar con la X oculta las anotaciones; colapsar el panel izquierdo las deja a la vista.
			closePanel() {
				this.annotations.HidePanel();
			},
			toggleVisibility(list) {
				this.annotations.ToggleListVisibility(list);
			},
			selectList(list) {
				this.annotations.Lists.Activate(list.Id);
				var current = window.SegMap.Work.Current;
				var currentId = null;
				if (current !== null) {
					currentId = current.Id;
				}
				var workId = this.annotations.Lists.WorkToOpen(list, currentId);
				if (workId !== null) {
					this.annotations.OpenWorkOfList(list, workId);
				}
			},
			newList() {
				var loc = this;
				return this.report(this.annotations.RequestNewList().then(function (created) {
					if (created !== null) {
						loc.annotations.Lists.Add(created);
						loc.annotations.Lists.Activate(created.Id);
					}
				}), 'CreateList', 'crear la lista');
			},
			configure(list) {
				var loc = this;
				return this.report(this.annotations.LoadList(list.Id).then(function (full) {
					return window.Popups.ListConfig.show(loc.annotations.ListConfigOptions(full, {}));
				}).then(function (result) {
					if (result === null) {
						return null;
					}
					return loc.annotations.UpdateList(Object.assign({ Id: list.Id }, result));
				}).then(function (updated) {
					if (updated !== null) {
						loc.annotations.Lists.Replace(updated);
						loc.annotations.Redraw();
					}
				}), 'UpdateList', 'guardar la configuración de la lista');
			},
			download(list) {
				var loc = this;
				var isReceived = this.isReceived;
				var name = 'Comentarios recibidos';
				if (isReceived === false) {
					name = list.Name;
				}
				return this.report(window.Popups.ExportItems.show({ Name: name }).then(function (format) {
					if (format === null) {
						return null;
					}
					if (isReceived) {
						return loc.annotations.ExportReceivedAndSave(format);
					}
					return loc.annotations.ExportAndSave(list.Id, format);
				}), 'ExportItems', 'descargar la lista');
			},
			importItems(list) {
				var loc = this;
				return this.report(this.annotations.ShowImport(list).then(function (imported) {
					if (imported > 0) {
						return loc.annotations.ReloadList(list.Id);
					}
					return null;
				}), 'ImportItems', 'importar los elementos');
			},
			removeList(list) {
				var loc = this;
				return this.askConfirmation({
					title: 'Eliminar lista',
					text: 'Se eliminará la lista «' + list.Name + '».',
					question: 'También se eliminan todos sus elementos. La acción no se puede deshacer.'
				}, function () {
					return loc.report(loc.annotations.DeleteList(list.Id).then(function () {
						loc.annotations.DropList(list.Id);
					}), 'DeleteList', 'eliminar la lista');
				});
			},
			stopViewing(list) {
				var loc = this;
				return this.askConfirmation({
					title: 'Dejar de ver la lista',
					text: 'La lista «' + list.Name + '» dejará de figurar entre las suyas.',
					question: 'Quien la comparte conserva su contenido.'
				}, function () {
					return loc.report(loc.annotations.StopViewingList(list.Id).then(function () {
						loc.annotations.DropList(list.Id);
					}), 'StopViewingList', 'dejar de ver la lista');
				});
			},
			pick(item) {
				var annotator = window.SegMap.MapsApi.Annotations;
				annotator.clearSelection();
				annotator.selectElement(item.Id);
			},
			// Un marcador o un comentario se centra; una línea o una zona se encuadran completas.
			goTo(item) {
				var envelope = item.Envelope;
				if (envelope.Min.Lat === envelope.Max.Lat && envelope.Min.Lon === envelope.Max.Lon) {
					window.SegMap.SetCenter({ Lat: envelope.Min.Lat, Lon: envelope.Min.Lon });
					return;
				}
				window.SegMap.MapsApi.FitEnvelope(envelope);
			},
			// Restituir una vista descarta los indicadores y la selección activos: se confirma antes de hacerlo.
			goToView(item) {
				var loc = this;
				return this.askConfirmation({
					title: 'Ir a la vista',
					text: 'Al ir a la vista «' + item.Name + '» se pierden los indicadores y la selección que están activos en el panel derecho.',
					question: '¿Desea continuar?',
					confirmText: 'Ir a la vista'
				}, function () {
					// Cerrar el popup retrocede una entrada de historial: se espera a que termine para no pisar la dirección.
					return EscapeCloseHandler.WhenIdle().then(function () {
						loc.annotations.RestoreView(item);
					});
				});
			},
			openView(item) {
				this.annotations.OpenView(item);
			},
			edit(item) {
				if (this.isReceived) {
					return this.editReceived(item);
				}
				var loc = this;
				var element = Object.assign({}, this.annotations.FindElement(item.Id));
				var requestNewList = function () {
					return loc.annotations.RequestNewList(element.Type);
				};
				return this.report(window.Popups.AnnotationItem.show(element, this.annotations.Lists, requestNewList).then(function (edited) {
					if (edited === null) {
						return null;
					}
					return loc.annotations.UpdateItem(edited);
				}).then(function (updated) {
					if (updated !== null) {
						loc.annotations.Repermission(updated);
						loc.annotations.Redraw();
					}
				}), 'UpdateItem', 'guardar el elemento');
			},
			// La ubicación y la forma se editan sobre el mapa; el panel queda bloqueado hasta aceptar o cancelar.
			editShape(item) {
				this.annotations.StartShapeEdit(item.Id);
			},
			acceptShape() {
				return this.report(this.annotations.AcceptShapeEdit(), 'UpdateItem', 'guardar la ubicación del elemento');
			},
			cancelShape() {
				this.annotations.CancelShapeEdit();
			},
			// Los recibidos no pertenecen a ninguna lista: el popup se abre sin ellas.
			editReceived(item) {
				var loc = this;
				var element = Object.assign({}, this.annotations.FindReceived(item.Id));
				return this.report(window.Popups.AnnotationItem.show(element, null, null).then(function (edited) {
					if (edited === null) {
						return null;
					}
					return loc.annotations.UpdateReceivedItem(edited);
				}).then(function (updated) {
					if (updated !== null) {
						loc.annotations.RepermissionReceived(updated);
						loc.annotations.Redraw();
					}
				}), 'UpdateReceivedItem', 'guardar el elemento recibido');
			},
			changeStatus(change) {
				var loc = this;
				return this.report(this.annotations.SetReceivedStatus(change.item.Id, change.status).then(function (updated) {
					loc.annotations.RepermissionReceived(updated);
				}), 'SetReceivedStatus', 'cambiar el estado del elemento');
			},
			removeItem(item) {
				if (this.isReceived) {
					return this.removeReceived(item);
				}
				var loc = this;
				return this.askConfirmation({
					title: 'Eliminar elemento',
					text: 'Se eliminará «' + item.Name + '».',
					question: 'La acción no se puede deshacer.'
				}, function () {
					return loc.report(loc.annotations.DeleteItem(item.Id).then(function () {
						loc.annotations.Forget(item.Id);
						loc.annotations.Redraw();
					}), 'DeleteItem', 'eliminar el elemento');
				});
			},
			// Responder suma un bloque al comentario; el título y la ubicación no cambian.
			reply(item) {
				var loc = this;
				return this.report(window.Popups.BlockEdit.show({ title: 'Responder', label: 'Respuesta' }).then(function (text) {
					if (text === null) {
						return null;
					}
					return loc.annotations.AddBlock(item.Id, text);
				}), 'AddItemBlock', 'guardar la respuesta');
			},
			editBlock(change) {
				var loc = this;
				var options = { title: 'Editar respuesta', label: 'Respuesta', text: change.block.Text };
				return this.report(window.Popups.BlockEdit.show(options).then(function (text) {
					if (text === null) {
						return null;
					}
					return loc.annotations.UpdateBlock(change.block.Id, text);
				}), 'UpdateItemBlock', 'guardar la respuesta');
			},
			removeBlock(change) {
				var loc = this;
				return this.askConfirmation({
					title: 'Eliminar respuesta',
					text: 'Se eliminará la respuesta de ' + change.block.Author + '.',
					question: 'La acción no se puede deshacer.'
				}, function () {
					return loc.report(loc.annotations.DeleteBlock(change.block.Id), 'DeleteItemBlock', 'eliminar la respuesta');
				});
			},
			removeReceived(item) {
				var loc = this;
				return this.askConfirmation({
					title: 'Eliminar elemento recibido',
					text: 'Se eliminará «' + item.Name + '».',
					question: 'La acción no se puede deshacer.'
				}, function () {
					return loc.report(loc.annotations.DeleteReceivedItem(item.Id).then(function () {
						loc.annotations.ForgetReceived(item.Id);
						loc.annotations.Redraw();
					}), 'DeleteReceivedItem', 'eliminar el elemento recibido');
				});
			}
		}
	};
</script>

<style scoped>
	/* El contenedor no participa del diseño: el panel se acomoda como hijo directo del panel izquierdo. */
	.annHost {
		display: contents;
	}
</style>
