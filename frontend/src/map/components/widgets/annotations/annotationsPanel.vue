<template>
	<section class="annPanel" :aria-label="title">
		<div class="mp-surface mp-surface--padded annHead">
			<h5 class="titleDialog">
				<mp-close-button title="Cerrar el panel (las anotaciones dejan de verse)" class="exp-hiddable-block" @click="$emit('close')" />
				{{ title }}
			</h5>
			<div class="stats annStats">{{ subtitle }}</div>
		</div>

		<div class="annBody">
			<label class="annSearch">
				<i class="fas fa-search" aria-hidden="true" />
				<input type="text" v-model="query" aria-label="Buscar en las anotaciones" placeholder="Buscar" />
			</label>

			<div class="annListRow" v-on-clickaway="closeListMenu">
				<template v-if="isReceived">
					<div class="annStatusFilters">
						<button v-for="filter in statusFilters" :key="filter.key" type="button" class="annFilter"
										:class="{ 'is-on': filter.on }" :aria-pressed="$ariaPressed(filter.on)" @click="statusFilter = filter.key">
							{{ filter.label }} {{ filter.count }}
						</button>
					</div>
				</template>
				<template v-else>
					<button ref="listButton" type="button" class="annListButton" aria-haspopup="listbox" :aria-expanded="$ariaPressed(listMenuOpen)" @click="toggleListMenu">
						<span class="annDot" :style="dotStyle(activeList)" />
						<span class="annListName">{{ activeListName }}</span>
						<i class="fas fa-caret-down" aria-hidden="true" />
					</button>
					<!-- Fijo a la ventana: el panel izquierdo recorta lo que sobresale de su borde. -->
					<div v-if="listMenuOpen" class="annListMenu" role="listbox" :style="listMenuStyle">
						<template v-for="group in listGroups">
							<div :key="'h' + group.Key" class="annGroupTitle">{{ group.Title }}</div>
							<div v-for="list in group.Lists" :key="list.Id" class="annListOption" role="option"
									 :class="{ 'is-selected': activeList && list.Id === activeList.Id }" :aria-selected="$ariaPressed(activeList && list.Id === activeList.Id)">
								<button type="button" class="annVisibility" :class="{ 'is-hidden': isHidden(list) }"
												:title="visibilityTitle(list)" :aria-label="visibilityTitle(list)" :aria-pressed="$ariaPressed(!isHidden(list))"
												:disabled="!reflectsOnMap(list)" @click="toggleVisibility(list)">
									<span class="annDot" :style="dotStyle(list)" />
								</button>
								<button type="button" class="annOptionButton" @click="selectList(list)">
									<span class="annOptionText">
										<span class="annOptionName">{{ list.Name }}</span>
										<span v-if="listSubtitle(list)" class="annOptionSub">{{ listSubtitle(list) }}</span>
									</span>
									<span class="annOptionCount">{{ listCount(list) }}</span>
								</button>
							</div>
						</template>
						<div class="annMenuSeparator" />
						<button type="button" class="annListOption annNewList" @click="newList">+ Nueva lista</button>
					</div>
				</template>
				<mp-dropdown-menu :items="moreItems" @itemClick="moreSelected" :floatRight="false" variant="icon" icon="fas fa-ellipsis-v" tooltip="Opciones" />
			</div>

			<div class="annSectionTitle">
				<span>Elementos</span>
				<span class="annSectionCount">{{ footerText }}</span>
			</div>
			<div class="annItems thinScroll" :class="{ 'is-locked': isLocked }">
				<div v-for="row in rows" :key="row.item.Id" class="annItem" :class="{ 'is-selected': row.selected }">
					<button type="button" class="annItemButton" @click="pick(row.item)" @dblclick="editRow(row.item)">
						<i v-if="row.iconClass" :class="row.iconClass + ' annGlyphIcon'" :style="{ color: row.color }" aria-hidden="true" />
						<span v-else class="annGlyph" :style="row.glyphStyle" aria-hidden="true" />
						<span class="annItemText">
							<span class="annItemName">{{ row.item.Name }}</span>
							<span v-if="row.subtitle" class="annItemSub">
								<span class="annItemSubText" :title="row.subtitleTitle">{{ row.subtitle }}</span>
								<span v-if="row.statusLabel" class="annStatus" :class="'annStatus--' + row.item.Status">{{ row.statusLabel }}</span>
							</span>
						</span>
						<span v-if="row.kindLabel" class="annItemKind">{{ row.kindLabel }}</span>
					</button>
				</div>
				<div v-if="rows.length === 0" class="annEmpty">{{ emptyText }}</div>
			</div>

		</div>

		<!-- La ficha se lee como un panel aparte, con un título de la misma jerarquía que el del panel. -->
		<div v-if="selected" class="annDetailPanel">
			<div class="mp-surface mp-surface--padded annHead">
				<h5 class="titleDialog">
					<mp-close-button title="Cerrar la ficha" class="exp-hiddable-block" @click="selectedId = null" />
					<button type="button" class="annDetailTitle" :title="goToTitle" @click="goToSelected">{{ selected.Name }}</button>
				</h5>
				<div class="stats annStats annInfoIcons">
					<span class="annInfoIcon" :title="timeTitle"><i class="fas fa-clock" aria-hidden="true" /></span>
					<span class="annInfoIcon" :title="userTitle"><i class="fas fa-user" aria-hidden="true" /></span>
				</div>
			</div>
			<div class="annBody">
				<div v-if="selectedListName" class="annDetailMeta">Lista: {{ selectedListName }}</div>
				<template v-if="selectedBlocks.length > 0">
					<div v-for="block in selectedBlocks" :key="block.Id" class="annBlock">
						<div class="annBlockHead">
							<span class="annBlockAuthor" :title="block.AuthorEmail">{{ block.Author }}</span>
							<span class="annBlockDate" :title="block.WhenTitle">{{ block.When }}<template v-if="block.Edited"> (editado)</template></span>
							<span class="annBlockActions">
								<button v-if="canEditBlock(block)" type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost" title="Editar" aria-label="Editar la respuesta"
												@click="$emit('editBlock', { item: selected, block: block })">
									<i class="fas fa-pencil-alt" />
								</button>
								<button v-if="canRemoveBlock(block)" type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost" title="Eliminar" aria-label="Eliminar la respuesta"
												@click="$emit('removeBlock', { item: selected, block: block })">
									<i class="fas fa-trash-alt" />
								</button>
							</span>
						</div>
						<div class="annBlockText">{{ block.Text }}</div>
					</div>
				</template>
				<div v-else-if="selected.Description" class="annDetailText">{{ selected.Description }}</div>

				<div v-if="isEditingSelectedShape" class="annShapeEdit">
					<div class="annDetailMeta">{{ shapeEditHint }}</div>
					<div class="annDetailButtons">
						<button type="button" class="mp-btn mp-btn--sm mp-btn--solid" @click="$emit('acceptShape', selected)">Aceptar</button>
						<button type="button" class="mp-btn mp-btn--sm" @click="$emit('cancelShape', selected)">Cancelar</button>
					</div>
				</div>
				<div v-else class="annDetailButtons">
					<button type="button" class="mp-btn mp-btn--sm mp-btn--solid" :disabled="isLocked" @click="goToSelected">{{ goToLabel }}</button>
					<button v-if="isViewSelected" type="button" class="mp-btn mp-btn--sm" title="Abrir la vista en una pestaña nueva" @click="$emit('openView', selected)">
						<i class="fas fa-external-link-alt" aria-hidden="true" /> Abrir
					</button>
					<button v-if="canReply" type="button" class="mp-btn mp-btn--sm" :disabled="isLocked" @click="$emit('reply', selected)">Responder</button>
					<template v-if="canEditSelected">
						<button type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost" title="Editar" aria-label="Editar" :disabled="isLocked"
										@click="$emit('edit', selected)">
							<i class="fas fa-pencil-alt" />
						</button>
						<button v-if="canEditShape" type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost annShapeButton" :title="shapeEditTitle"
										:aria-label="shapeEditTitle" :disabled="isLocked" @click="$emit('editShape', selected)">
							<i class="fas fa-pencil-alt" />
							<i :class="shapeIcon" />
						</button>
						<button type="button" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost" title="Eliminar" aria-label="Eliminar" :disabled="isLocked"
										@click="removeSelected">
							<i class="fas fa-trash-alt" />
						</button>
					</template>
				</div>
				<div v-if="isReceived && canManageReceived" class="annDetailButtons">
					<span class="annDetailMeta">Estado</span>
					<button v-for="action in statusActions" :key="action.status" type="button" class="annFilter" @click="changeStatus(action.status)">
						{{ action.label }}
					</button>
				</div>
			</div>
		</div>
	</section>
</template>

<script>
	import { mixin as clickaway } from 'vue-clickaway';
	import AnnotationItemsView from '@/map/classes/AnnotationItemsView';
	import AnnotationTypes from '@/map/classes/AnnotationTypes';
	import AnnotationTime from '@/map/classes/AnnotationTime';

	const MODE_RECEIVED = 'received';
	const RECEIVED_COLOR = '#0e7490';
	const LIST_MENU_MIN_WIDTH = 280;

	// Panel izquierdo de anotaciones. Es un único componente con dos modos que no conmutan entre sí:
	// «annotations» (listas propias y compartidas) y «received» (elementos recibidos de la cartografía).
	// No guarda nada: informa cada acción con un evento y quien lo contiene aplica el cambio.
	export default {
		name: 'annotationsPanel',
		mixins: [clickaway],
		props: {
			mode: { type: String, default: 'annotations' },
			// AnnotationLists. En el modo recibidos no se usa.
			lists: { type: Object, default: null },
			// Todos los elementos accesibles. Cada uno trae Id, Name, Type, Description, Date, Envelope y, según el modo,
			// ListId (anotaciones) o Author y Status (recibidos).
			items: { type: Array, default: function () { return []; } },
			// Pedido de mostrar la ficha de un elemento (clic en el mapa): { Id, Seq }; Seq cambia en cada pedido.
			focus: { type: Object, default: null },
			// Ids de las listas que no se muestran en el mapa.
			hiddenListIds: { type: Array, default: function () { return []; } },
			// Id del elemento cuya ubicación o forma se está editando en el mapa, o null.
			editingShapeId: { type: [Number, String], default: null },
			// Quien administra la cartografía edita y elimina libremente lo recibido.
			canManageReceived: { type: Boolean, default: false }
		},
		data() {
			return {
				query: '',
				statusFilter: 'all',
				listMenuOpen: false,
				listMenuStyle: {},
				selectedId: null,
				selectedFromSearch: false
			};
		},
		computed: {
			isReceived() {
				return this.mode === MODE_RECEIVED;
			},
			activeList() {
				if (this.isReceived || !this.lists) {
					return null;
				}
				return this.lists.Active();
			},
			activeListName() {
				if (!this.activeList) {
					return 'Sin listas';
				}
				return this.activeList.Name;
			},
			listGroups() {
				return this.lists.Groups();
			},
			title() {
				if (this.isReceived) {
					return 'Comentarios recibidos';
				}
				return 'Anotaciones';
			},
			// Debajo del título, como en las demás fichas del panel izquierdo.
			subtitle() {
				if (this.isReceived || !this.activeList) {
					return '';
				}
				var text = AnnotationTypes.PLURALS[this.activeList.Type];
				if (!this.lists.IsMine(this.activeList)) {
					text += ' · ' + this.activeList.OwnerName + ' · ' + this.lists.RoleLabel(this.activeList);
				}
				return text;
			},
			scopedItems() {
				if (this.isReceived || !this.activeList) {
					return this.items;
				}
				var activeId = this.activeList.Id;
				return this.items.filter(function (item) { return item.ListId === activeId; });
			},
			// Una búsqueda recorre todos los elementos accesibles, no solo los de la lista activa.
			view() {
				if (this.query.trim() !== '') {
					return new AnnotationItemsView(this.items);
				}
				return new AnnotationItemsView(this.scopedItems);
			},
			result() {
				return this.view.Filter({
					Query: this.query,
					Status: this.statusFilter
				});
			},
			statusFilters() {
				var counts = new AnnotationItemsView(this.scopedItems).StatusCounts();
				var keys = ['all', 'new', 'seen', 'done'];
				var filters = [];
				for (var n = 0; n < keys.length; n++) {
					filters.push({
						key: keys[n],
						label: AnnotationItemsView.STATUS_FILTER_LABELS[keys[n]],
						count: counts[keys[n]],
						on: this.statusFilter === keys[n]
					});
				}
				return filters;
			},
			rows() {
				var rows = [];
				var items = this.result.Items;
				for (var n = 0; n < items.length; n++) {
					rows.push(this.buildRow(items[n]));
				}
				return rows;
			},
			footerText() {
				return this.view.FooterText(this.result);
			},
			emptyText() {
				if (this.result.Searching) {
					return 'Sin resultados.';
				}
				return 'La lista no tiene elementos.';
			},
			selected() {
				for (var n = 0; n < this.items.length; n++) {
					if (this.items[n].Id === this.selectedId) {
						return this.items[n];
					}
				}
				return null;
			},
			isLocked() {
				return this.editingShapeId !== null;
			},
			isEditingSelectedShape() {
				return this.isLocked && this.selected !== null && this.selected.Id === this.editingShapeId;
			},
			// Tiempo y persona se leen al pasar el mouse por su ícono.
			timeTitle() {
				var lines = [];
				if (this.isReceived) {
					lines.push(AnnotationTime.Ago('Recibido', this.selected.CreatedAt));
					return lines.join('\n');
				}
				lines.push(AnnotationTime.Ago('Creado', this.selected.CreatedAt));
				if (this.selected.UpdatedAt && this.selected.UpdatedAt !== this.selected.CreatedAt) {
					lines.push(AnnotationTime.Ago('Modificado', this.selected.UpdatedAt));
				}
				return lines.join('\n');
			},
			userTitle() {
				var lines = [];
				var verb = 'Creado por ';
				if (this.isReceived) {
					verb = 'Enviado por ';
				}
				lines.push(verb + this.selected.Author);
				if (this.selected.AuthorEmail) {
					lines.push(this.selected.AuthorEmail);
				}
				return lines.join('\n');
			},
			selectedBlocks() {
				if (this.isReceived || this.selected.Type !== AnnotationTypes.COMMENT || !this.selected.Blocks) {
					return [];
				}
				return this.selected.Blocks;
			},
			canReply() {
				return !this.isReceived && this.selected.Type === AnnotationTypes.COMMENT && this.canEditSelected;
			},
			canEditShape() {
				return !this.isReceived && !this.isViewSelected;
			},
			// Una vista no tiene lugar en el mapa: se la restituye con «Ir a la vista».
			isViewSelected() {
				return this.selected !== null && this.selected.Type === AnnotationTypes.VIEW;
			},
			goToLabel() {
				if (this.isViewSelected) {
					return 'Ir a la vista';
				}
				return 'Ver en el mapa';
			},
			goToTitle() {
				return this.goToLabel;
			},
			shapeIcon() {
				if (this.selected.Type === AnnotationTypes.COMMENT) {
					return AnnotationTypes.ICONS[AnnotationTypes.MARKER];
				}
				return AnnotationTypes.ICONS[this.selected.Type];
			},
			isPointSelected() {
				return this.selected.Type === AnnotationTypes.COMMENT || this.selected.Type === AnnotationTypes.MARKER;
			},
			shapeEditTitle() {
				if (this.isPointSelected) {
					return 'Editar la ubicación';
				}
				return 'Editar la forma';
			},
			shapeEditHint() {
				if (this.isPointSelected) {
					return 'Arrastre el elemento en el mapa a su nueva ubicación.';
				}
				return 'Arrastre los puntos para moverlos, toque un punto intermedio para agregar uno y haga doble clic sobre un punto para quitarlo.';
			},
			// La lista del elemento solo se informa cuando se llegó desde una búsqueda.
			selectedListName() {
				if (!this.selectedFromSearch || this.isReceived) {
					return '';
				}
				return this.listNameOf(this.selected);
			},
			canEditSelected() {
				return this.canEditItem(this.selected);
			},
			statusActions() {
				var targets = AnnotationItemsView.StatusTargets(this.selected.Status);
				return targets.map(function (status) {
					return { status: status, label: AnnotationItemsView.STATUS_ACTION_LABELS[status] };
				});
			},
			moreItems() {
				if (this.isReceived) {
					return [{ label: 'Descargar', key: 'download' }];
				}
				if (!this.activeList) {
					return [];
				}
				var list = this.activeList;
				var items = [];
				if (this.lists.CanAdminister(list)) {
					items.push({ label: 'Editar', key: 'configure' });
					items.push({ separator: true });
				}
				if (AnnotationTypes.HasGeometry(list.Type)) {
					items.push({ label: 'Descargar', key: 'download' });
					if (this.lists.CanEdit(list)) {
						items.push({ label: 'Importar', key: 'import' });
					}
				}
				if (this.lists.CanDelete(list)) {
					items.push({ separator: true });
					items.push({ label: 'Eliminar', key: 'delete' });
				}
				if (this.lists.CanStopViewing(list)) {
					items.push({ separator: true });
					items.push({ label: 'Dejar de ver', key: 'stopViewing' });
				}
				return items;
			}
		},
		watch: {
			focus: {
				immediate: true,
				handler(focus) {
					if (focus === null || focus.Id === null) {
						return;
					}
					this.query = '';
					this.statusFilter = 'all';
					this.selectedId = focus.Id;
					this.selectedFromSearch = false;
				}
			}
		},
		beforeDestroy() {
			window.removeEventListener('resize', this.closeListMenu);
		},
		methods: {
			toggleListMenu() {
				if (this.listMenuOpen) {
					this.closeListMenu();
					return;
				}
				var rect = this.$refs.listButton.getBoundingClientRect();
				this.listMenuStyle = {
					top: (rect.bottom + 4) + 'px',
					left: rect.left + 'px',
					width: Math.max(rect.width, LIST_MENU_MIN_WIDTH) + 'px',
					maxHeight: Math.max(window.innerHeight - rect.bottom - 16, 160) + 'px'
				};
				this.listMenuOpen = true;
				window.addEventListener('resize', this.closeListMenu);
			},
			closeListMenu() {
				this.listMenuOpen = false;
				window.removeEventListener('resize', this.closeListMenu);
			},
			canEditItem(item) {
				if (this.isReceived) {
					return this.canManageReceived;
				}
				var list = this.lists.Find(item.ListId);
				return list !== null && this.lists.CanEdit(list);
			},
			editRow(item) {
				if (this.isLocked === false && this.canEditItem(item)) {
					this.$emit('edit', item);
				}
			},
			// Cada persona edita solo lo que escribió; quien puede editar la lista quita también lo ajeno, salvo el último bloque.
			canEditBlock(block) {
				return block.Mine && this.canEditSelected;
			},
			canRemoveBlock(block) {
				return (block.Mine || this.canEditSelected) && this.selectedBlocks.length > 1;
			},
			listNameOf(item) {
				var list = this.lists.Find(item.ListId);
				if (list === null) {
					return '';
				}
				return list.Name;
			},
			reflectsOnMap(list) {
				return AnnotationTypes.HasGeometry(list.Type);
			},
			isHidden(list) {
				return this.reflectsOnMap(list) && this.hiddenListIds.indexOf(list.Id) !== -1;
			},
			visibilityTitle(list) {
				if (!this.reflectsOnMap(list)) {
					return 'Las vistas no se muestran en el mapa';
				}
				if (this.isHidden(list)) {
					return 'Mostrar en el mapa';
				}
				return 'Ocultar en el mapa';
			},
			// Lista visible: pelotita rellena. Lista oculta: círculo sin relleno.
			dotStyle(list) {
				if (!list) {
					return {};
				}
				if (this.isHidden(list)) {
					return { background: 'transparent', border: '2px solid ' + list.Color };
				}
				return { background: list.Color, border: '2px solid ' + list.Color };
			},
			toggleVisibility(list) {
				this.$emit('toggleVisibility', list);
			},
			listCount(list) {
				return this.items.filter(function (item) { return item.ListId === list.Id; }).length;
			},
			listSubtitle(list) {
				if (this.lists.IsMine(list)) {
					return '';
				}
				return list.OwnerName + ' · ' + this.lists.RoleLabel(list);
			},
			selectList(list) {
				this.closeListMenu();
				this.query = '';
				this.selectedId = null;
				this.$emit('selectList', list);
			},
			newList() {
				this.closeListMenu();
				this.$emit('newList');
			},
			moreSelected(item) {
				this.$emit(item.key, this.activeList);
			},
			colorOf(item) {
				if (this.isReceived) {
					if (item.Type === AnnotationTypes.COMMENT) {
						return AnnotationTypes.COMMENT_COLOR;
					}
					return RECEIVED_COLOR;
				}
				var list = this.lists.Find(item.ListId);
				if (list === null) {
					return RECEIVED_COLOR;
				}
				return list.Color;
			},
			glyphStyle(item) {
				var color = this.colorOf(item);
				if (item.Type === AnnotationTypes.LINE) {
					return { height: '4px', margin: '5px 0', borderRadius: '2px', background: color };
				}
				if (item.Type === AnnotationTypes.POLYGON) {
					return { borderRadius: '3px', border: '2px solid ' + color, background: color + '33' };
				}
				return { borderRadius: '7px', background: color };
			},
			// Comentarios y marcadores se identifican por su ícono; líneas y zonas, por una muestra de su trazo.
			iconClassOf(item) {
				if (item.Type === AnnotationTypes.COMMENT || item.Type === AnnotationTypes.MARKER || item.Type === AnnotationTypes.VIEW) {
					return AnnotationTypes.ICONS[item.Type];
				}
				return '';
			},
			buildRow(item) {
				var subtitleParts = [];
				var statusLabel = '';
				if (this.result.Searching && !this.isReceived) {
					subtitleParts.push(this.listNameOf(item));
				}
				if (this.isReceived) {
					subtitleParts.push('De ' + item.Author);
					statusLabel = AnnotationItemsView.STATUS_LABELS[item.Status];
				} else if (item.Author) {
					subtitleParts.push(item.Author);
				}
				// En una lista todos los elementos son del mismo tipo: el tipo se indica solo al mezclar listas o en lo recibido.
				var kindLabel = '';
				if (this.result.Searching || this.isReceived) {
					kindLabel = AnnotationTypes.Label(item.Type);
				}
				return {
					item: item,
					selected: item.Id === this.selectedId,
					iconClass: this.iconClassOf(item),
					color: this.colorOf(item),
					glyphStyle: this.glyphStyle(item),
					kindLabel: kindLabel,
					subtitle: subtitleParts.join(' · '),
					subtitleTitle: item.AuthorEmail || '',
					statusLabel: statusLabel
				};
			},
			pick(item) {
				if (this.isLocked) {
					return;
				}
				this.selectedId = item.Id;
				this.selectedFromSearch = this.result.Searching;
				this.$emit('pick', item);
			},
			goToSelected() {
				if (this.isViewSelected) {
					this.$emit('goToView', this.selected);
					return;
				}
				this.$emit('goTo', this.selected);
			},
			// La ficha sigue abierta hasta que se confirme: al eliminarse el elemento, deja de existir sola.
			removeSelected() {
				this.$emit('remove', this.selected);
			},
			changeStatus(status) {
				this.$emit('changeStatus', { item: this.selected, status: status });
			}
		}
	};
</script>

<style scoped>
	/* Mismas medidas que las fichas del panel izquierdo (featureInfo): título, relleno y texto de 14 px. */
	.annPanel { display: flex; flex-direction: column; width: 100%; margin: 0; padding: 0; }
	.annHead { margin-bottom: 0; padding-bottom: 6px; box-shadow: none; background-color: transparent; }
	.annStats { padding-top: 6px; }
	.annBody { display: flex; flex-direction: column; gap: 10px; padding: 4px 15px 15px; }
	.annSearch { display: flex; align-items: center; gap: 6px; height: 34px; margin: 0; padding: 0 10px; border: 1px solid var(--mp-outline); border-radius: var(--mp-radius-md); color: var(--mp-text-muted); font-weight: normal; }
	.annSearch input { flex: 1; min-width: 0; border: 0; outline: 0; font: inherit; color: var(--mp-text); background: transparent; }
	.annListRow { display: flex; align-items: center; gap: 6px; }
	.annListButton { display: flex; align-items: center; flex: 1; min-width: 0; gap: 8px; height: 36px; padding: 0 10px; border: 1px solid var(--mp-outline); border-radius: var(--mp-radius-md); background: #fff; color: var(--mp-text); font: inherit; font-weight: 500; }
	.annListName { flex: 1; min-width: 0; overflow: hidden; text-align: left; text-overflow: ellipsis; white-space: nowrap; }
	.annDot { display: block; flex: none; box-sizing: border-box; width: 12px; height: 12px; border-radius: 6px; }
	.annListMenu { position: fixed; z-index: 1100; padding: 4px; overflow-y: auto; border: 1px solid var(--mp-outline); border-radius: 10px; background: #fff; box-shadow: 0 6px 18px rgb(20 40 50 / 18%); }
	.annGroupTitle { padding: 8px 10px 4px; color: #666; font-size: 12px; font-weight: 600; }
	.annListOption { display: flex; align-items: center; width: 100%; border-radius: 6px; color: var(--mp-text); text-align: left; }
	.annVisibility { flex: none; display: flex; align-items: center; justify-content: center; width: 32px; height: 36px; padding: 0; border: 0; background: none; }
	.annVisibility:disabled { cursor: default; }
	.annOptionButton { display: flex; align-items: center; flex: 1; min-width: 0; gap: 10px; padding: 8px 10px 8px 2px; border: 0; background: none; color: inherit; font: inherit; text-align: left; }
	.annNewList { padding: 9px 10px; border: 0; background: none; color: var(--mp-selection-strong); font: inherit; font-weight: 500; }
	.annListOption:hover { background: var(--mp-hover-soft); }
	.annListOption.is-selected { background: var(--mp-selected); }
	.annOptionText { flex: 1; min-width: 0; }
	.annOptionName, .annOptionSub { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.annOptionSub { color: #a9a9a9; font-size: 12px; }
	.annOptionCount { color: #a9a9a9; font-size: 12px; }
	.annMenuSeparator { margin: 4px 0; border-top: 1px solid var(--mp-outline-soft); }
	.annStatusFilters { display: flex; flex: 1; flex-wrap: wrap; gap: 4px; }
	.annFilter { padding: 3px 8px; font-size: 12px; border: 1px solid var(--mp-outline); border-radius: 16px; background: #fff; color: var(--mp-text); font-weight: 500; }
	.annFilter.is-on { border-color: var(--mp-selection-strong); background: var(--mp-selection-strong); color: #fff; }
	/* Títulos de sección con el estilo de los rótulos de featureInfo (.iLabel). */
	.annSectionTitle { display: flex; align-items: baseline; gap: 8px; color: #666; font-weight: 600; }
	.annSectionCount { color: #a9a9a9; font-size: 12px; font-weight: 400; }
	/* Al menos cuatro filas, para que se lea como una lista aunque esté vacía; a partir de media pantalla, desplazamiento. */
	.annItems { min-height: 168px; max-height: 50vh; margin-top: -4px; overflow-y: auto; border: 1px solid var(--mp-outline-soft); border-radius: var(--mp-radius-md); }
	.annItem:hover { background: var(--mp-hover-soft); }
	.annItem.is-selected { background: var(--mp-selected); }
	.annItemButton { display: flex; align-items: center; gap: 10px; width: 100%; min-width: 0; min-height: 42px; padding: 6px 10px; border: 0; background: none; color: var(--mp-text); font: inherit; text-align: left; }
	.annGlyph { display: inline-block; flex: none; width: 14px; height: 14px; box-sizing: border-box; }
	.annGlyphIcon { flex: none; width: 14px; font-size: 15px; text-align: center; text-shadow: 0 0 1px rgb(0 0 0 / 35%); }
	.annItemText { flex: 1; min-width: 0; }
	.annItemName { display: block; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.annItemSub { display: flex; align-items: center; gap: 6px; color: #a9a9a9; font-size: 12px; }
	.annItemSubText { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
	.annItemKind { color: #a9a9a9; font-size: 12px; }
	.annStatus { padding: 2px 8px; border-radius: 10px; font-size: 11px; font-weight: 600; }
	.annStatus--new { background: #fdebd3; color: #7c3a06; }
	.annStatus--seen { background: #e3f0f5; color: #0f4a5f; }
	.annStatus--done { background: #dcf2e5; color: #0f5a36; }
	.annEmpty { padding: 20px 12px; color: #a9a9a9; text-align: center; }
	/* Franja entre la lista y la ficha, como el separador entre dos paneles apilados. */
	.annDetailPanel { border-top: 8px solid #eef0f2; }
	.annDetailTitle { padding: 0; border: 0; background: none; color: inherit; font: inherit; text-align: left; cursor: pointer; }
	.annDetailTitle:hover { text-decoration: underline; text-underline-offset: 3px; }
	.annDetailMeta { color: #a9a9a9; font-size: 12px; }
	.annDetailText { line-height: 1.4; word-wrap: break-word; }
	.annDetailButtons { display: flex; flex-wrap: wrap; align-items: center; gap: 6px; margin-top: 4px; }
	.annInfoIcons { display: flex; gap: 14px; }
	.annInfoIcon { color: #a9a9a9; cursor: default; }
	.annBlock { padding-bottom: 8px; border-bottom: 1px solid var(--mp-outline-soft); }
	.annBlock:last-of-type { border-bottom: 0; }
	.annBlockHead { display: flex; align-items: center; gap: 8px; min-height: 28px; }
	.annBlockAuthor { font-weight: 600; cursor: default; }
	.annBlockDate { flex: 1; color: #a9a9a9; font-size: 12px; cursor: default; }
	.annBlockActions { display: flex; }
	.annBlockText { line-height: 1.4; white-space: pre-wrap; word-wrap: break-word; }
	.annShapeButton { width: auto; gap: 3px; padding: 0 8px; }
	.annShapeEdit { display: flex; flex-direction: column; gap: 6px; }
	.annItems.is-locked { opacity: .55; pointer-events: none; }
</style>
