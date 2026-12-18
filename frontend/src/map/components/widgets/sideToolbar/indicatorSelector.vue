<template>
  <transition name="slide-right">
    <div ref="floatingPanel" class="indicator-selector-wrapper work-offsetY" v-if="isOpen"
         :style="[panelStyle, positionStyle]" v-on-clickaway="closePanel" v-touch:swipe.left="panLeftSwipeClose">
      <div class="floating-panel mp-surface" data-testid="selector.panel">
        <!-- Encabezado -->
        <div class="panel-header">
          <div class="titleDialog">{{ title }}</div>
          <div class="panel-header-actions">
            <button v-if="allowMultiSelectToggle && hasSelectableRows"
                    class="mp-icon-btn mp-icon-btn--muted"
                    :class="{ 'is-selected': isMulti }"
                    @click="toggleMultiSelect"
                    :title="multiSelectLabel"
                    :aria-label="multiSelectLabel"
                    :aria-pressed="$ariaPressed(isMulti)">
              <i class="fas fa-tasks"></i>
            </button>
            <button v-if="hasHeaders"
                    class="mp-icon-btn mp-icon-btn--muted"
                    @click="toggleCollapseAll"
                    :title="collapseAllLabel"
                    :aria-label="collapseAllLabel">
              <i :class="allCollapsed ? 'fas fa-caret-right' : 'fas fa-caret-down'"></i>
            </button>
            <!-- Grilla/listado: se OCULTA (no se deshabilita) cuando el modo
                 que ofrecería no aplica: en el nivel de boundaries (que es
                 siempre lista), en niveles de hojas sin ramas para mostrar
                 como tarjetas, y buscando dentro de un nivel. -->
            <button v-if="showViewToggle"
                    class="mp-icon-btn mp-icon-btn--muted"
                    :class="{ 'is-selected': listModeActive }"
                    @click="toggleViewMode"
                    :title="viewModeLabel"
                    :aria-label="viewModeLabel"
                    :aria-pressed="$ariaPressed(listModeActive)">
              <i class="fas fa-stream"></i>
            </button>
            <button class="mp-icon-btn mp-icon-btn--dismiss" @click="closePanel" title="Cerrar" aria-label="Cerrar" data-testid="selector.cerrar">
              <span aria-hidden="true">×</span>
            </button>
          </div>
        </div>

        <!-- Breadcrumb (acumulativo, profundidad variable) -->
        <div class="breadcrumb-nav">
          <button v-if="navStack.length || searchQuery"
                  class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--dismiss mp-icon-btn--muted chips-clear"
                  @click.stop="goHome"
                  title="Volver al inicio"
                  aria-label="Volver al inicio">
            ×
          </button>
          <span class="breadcrumb-item" :class="{ 'active': !navStack.length && !searchQuery }" @click="goHome">{{ rootLabel }}</span>
          <template v-for="(node, depth) in navStack">
            <span :key="'sep' + depth" class="breadcrumb-sep">/</span>
            <span :key="'crumb' + depth"
                  class="breadcrumb-item"
                  :class="{ 'active': depth === navStack.length - 1 && !searchQuery }"
                  @click="goToDepth(depth)">{{ node.Name }}</span>
          </template>

        </div>

        <!-- Zona fija: chips y buscador (no scrollean con la lista) -->
        <div>
          <div v-if="selection.length" class="chips-zone">
            <button class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--dismiss mp-icon-btn--muted chips-clear"
                    @click="clearSelection"
                    :title="selection.length === 1 ? 'Remover' : ('Remover todo (' + selection.length + ')')"
                    aria-label="Remover toda la selección">
              ×
            </button>
            <div class="chips-scroll thinScroll">
              <div v-for="chip in selection" :key="chip.Key || chip.Id" class="mp-chip" :title="chip.Description">
                <span class="mp-chip-label">{{ chip.Caption }}</span>
                <button class="mp-chip-remove" @click="removeChip(chip)" :aria-label="'Quitar ' + chip.Caption">×</button>
              </div>
            </div>
          </div>

          <div class="search-container">
            <i class="fas fa-search mp-search-icon"></i>
            <input type="text"
                   class="mp-search-input" data-testid="selector.texto"
                   v-model="searchQuery"
                   :placeholder="dynamicPlaceholder"
                   ref="searchInput"
                   @keyup.esc="onEscape" />
            <button v-if="searchQuery" class="mp-icon-btn mp-icon-btn--sm mp-icon-btn--dismiss mp-icon-btn--muted mp-search-clear" @click="clearSearch" title="Borrar búsqueda" aria-label="Borrar búsqueda">×</button>
          </div>
        </div>

        <!-- Cuerpo (scrolleable) -->
        <div class="indicator-body thinScroll">
          <!-- Grid navegable (raíz o sub-categorías/tipos), modo árbol, sin búsqueda -->
          <div v-if="!searchQuery && !listModeActive && (currentBranches.length || rootBoundaryCard)">
            <template v-if="!navStack.length && groupCategories">
              <div v-for="grp in groupedBranches" :key="grp.Name || '_'">
                <div v-if="grp.Name" class="source-header">{{ grp.Name }}</div>
                <div class="categories-grid">
                  <div v-for="br in grp.Branches"
                       :key="br.Id != null ? br.Id : br.Name"
                       class="category-card hand"
                       data-kbd-item="card"
                       @click="enterBranch(br)" data-testid="selector.categoria">
                    <span class="category-icon"><i :class="getIconClass(br.Icon)"></i></span>
                    <div class="category-name">{{ br.Name }}</div>
                    <div class="category-count">{{ branchLabel(br) }}</div>
                  </div>
                </div>
              </div>
            <!-- La categoría de boundaries al pie de los grupos. -->
            <div v-if="rootBoundaryCard" class="categories-grid">
              <div class="category-card hand boundary-card"
                   data-kbd-item="card"
                   @click="enterBoundaries" data-testid="selector.delimitaciones">
                <span class="category-icon boundary-icon"><i class="fas fa-map"></i></span>
                <div class="category-name">Delimitaciones</div>
                <div class="category-count">{{ boundaryCountLabel }}</div>
              </div>
            </div>
            </template>
            <div v-else-if="currentBranches.length || rootBoundaryCard" class="categories-grid">
              <div v-for="br in currentBranches"
                   :key="br.Id != null ? br.Id : br.Name"
                   class="category-card hand"
                   data-kbd-item="card"
                   :class="{ 'featured': br.Icon === 'star' }"
                   @click="enterBranch(br)" data-testid="selector.categoria">
                <span class="category-icon" :class="{ 'featured': br.Icon === 'star' }">
                  <i :class="getIconClass(br.Icon)"></i>
                </span>
                <div class="category-name">{{ br.Name }}</div>
                <div class="category-count">{{ branchLabel(br) }}</div>
              </div>

              <!-- Tarjeta que abre la categoría de boundaries. Adentro las
                   delimitaciones se ven agrupadas por su tipo y en lista
                   (obligatoria: dos niveles de cajas no sería legible, así
                   que el botón de grilla se oculta en ese nivel). Nunca se
                   listan las hojas de una delimitación: se ofrece como capa
                   completa, con alta/baja por los métodos de boundary. -->
              <div v-if="rootBoundaryCard"
                   class="category-card hand boundary-card"
                   data-kbd-item="card"
                   @click="enterBoundaries" data-testid="selector.delimitaciones">
                <span class="category-icon boundary-icon"><i class="fas fa-map"></i></span>
                <div class="category-name">Delimitaciones</div>
                <div class="category-count">{{ boundaryCountLabel }}</div>
              </div>
            </div>
          </div>

          <!-- Lista de hojas: misma fila para búsqueda y para navegación -->
          <div v-else class="indicators-list">
            <div v-if="searchQuery && !filteredItems.length && !filteredBranches.length && !filteredBoundaries.length" class="no-results">
              <div>No se encontraron resultados para "{{ searchQuery }}"</div>
              <div v-if="navStack.length" class="no-results-broaden">
                <a class="no-results-link" @click.stop="searchFromRoot">
                  Buscar sin el filtro de "{{ currentNode.Name }}"
                </a>
              </div>
            </div>

            <!-- Acción de grupo: agrega el nivel actual como capa (no marca hojas) -->
            <div v-if="!searchQuery && (showAddAll || !filterMode) && currentLeafItems.length"
                 class="mp-list-item mp-list-item--muted indicator-item"
                 data-kbd-item="group"
                 @click="onSelectGroup">
              <div class="indicator-content">
                <div class="list-icon"><i class="fas fa-layer-group"></i></div>
                <div class="indicator-info">
                  <div class="indicator-name">{{ addAllLabel }}</div>
                </div>
              </div>
            </div>

            <template v-for="row in renderRows">
              <!-- Separador colapsable (corte de control) -->
              <div v-if="row.type === 'header'"
                   :key="row.key"
                   class="source-header hand"
                   @click="toggleCollapse(row.sectionKey)">
                <span v-if="selectableBranches && !filterMode && isMulti && row.selectable && row.items && row.items.length"
                      class="selcheck header-check"
                      :class="{ 'checked': leavesSelectionState(row.items) === 'all', 'partial': leavesSelectionState(row.items) === 'some' }"
                      @click.stop="toggleLeavesSelection(row.items, currentNode)">
                  <i v-if="leavesSelectionState(row.items) === 'all'" class="fas fa-check"></i>
                  <i v-else-if="leavesSelectionState(row.items) === 'some'" class="fas fa-minus"></i>
                </span>
                <span class="source-header-text">{{ row.name }}</span>
                <i v-if="selectableBranches && !filterMode && !isMulti && row.selectable && row.items && row.items.length"
                   class="fas fa-layer-group source-header-addall"
                   title="Agregar todos/as"
                   @click.stop="addLeaves(row.items, currentNode)"></i>
                <span v-if="row.count != null" class="source-header-count">{{ row.count }}</span>
                <i class="source-header-caret fas" :class="isCollapsed(row.sectionKey) ? 'fa-caret-right' : 'fa-caret-down'"></i>
              </div>

              <!-- Rama navegable (modo listado: nivel 1 de delimitaciones) -->
              <div v-else-if="row.type === 'branch'"
                   :key="row.key"
                   class="mp-list-item indicator-item"
                   data-kbd-item="branch"
                   @click="enterListBranch(row.parent, row.branch)">
                <div class="indicator-content">
                  <div class="list-icon">
                    <i :class="branchIcon(row)"></i>
                  </div>
                  <div class="indicator-info">
                    <div v-if="row.highlightedName" class="indicator-name" v-html="row.highlightedName"></div>
                    <div v-else class="indicator-name">{{ row.branch.Name }}</div>
                    <div class="indicator-meta">{{ branchLabel(row.branch) }}</div>
                  </div>
                </div>
              </div>

              <!-- Fila de boundary (listado raíz, nivel de boundaries y
                   resultados de búsqueda): representa la delimitación
                   COMPLETA. El clic la agrega o la quita del mapa como capa
                   (Type 'B'); App.vue resuelve el alta/baja con los métodos
                   de boundary, nunca con los de métrica. No navega a sus
                   hojas: la delimitación se ofrece como capa completa.
                   El checkbox solo se muestra en multiselección, igual que
                   en las hojas de indicadores: en selección simple no hay
                   casilla y el clic es un select común (agrega y cierra). -->
              <div v-else-if="row.type === 'boundary'"
                   :key="row.key"
                   class="mp-list-item indicator-item boundary-row"
                   data-kbd-item="branch"
                   :class="{ 'is-selected': isBoundarySelected(row.node) }"
                   @click="onBoundaryClick(row.node)">
                <span v-if="isMulti" class="selcheck" :class="{ 'checked': isBoundarySelected(row.node) }">
                  <i v-if="isBoundarySelected(row.node)" class="fas fa-check"></i>
                </span>
                <div class="indicator-content">
                  <div class="list-icon">
                    <i :class="boundaryIcon(row.node)"></i>
                  </div>
                  <div class="indicator-info">
                    <div v-if="row.highlightedName" class="indicator-name" v-html="row.highlightedName"></div>
                    <div v-else class="indicator-name">{{ row.node.Name }}</div>
                    <div class="indicator-meta">{{ boundaryLabel(row.node) }}</div>
                  </div>
                </div>
              </div>

              <!-- Fila de hoja -->
              <div v-else-if="row.type === 'item'"
                   :key="row.key"
                   class="mp-list-item indicator-item"
                   data-kbd-item="item"
                   :class="{ 'is-selected': isSelected(row.item) }"
                   @click="onItemClick(row.item, row.container)" data-testid="selector.indicador">
                <span v-if="isMulti" class="selcheck" :class="{ 'checked': isSelected(row.item) }">
                  <i v-if="isSelected(row.item)" class="fas fa-check"></i>
                </span>
                <div class="indicator-content">
                  <div class="list-icon">
                    <i :class="itemIcon(row.item, row.container)"></i>
                  </div>
                  <div class="indicator-info">
                    <div v-if="row.highlightedName" class="indicator-name" v-html="row.highlightedName"></div>
                    <div v-else class="indicator-name">{{ row.item.Name }}</div>
                    <div v-if="row.snippet" class="indicator-meta indicator-meta--snippet" v-html="row.snippet"></div>
                    <div v-else class="indicator-meta">{{ itemSubtitle(row.item, row.container) }}</div>
                  </div>
                </div>
                <div class="indicator-actions">
                  <button v-if="!isMobile && hasInfo(row.item)"
                          class="mp-icon-btn mp-icon-info mp-icon-btn--muted"
                          :aria-label="'Información de ' + row.item.Name"
                          @mouseenter="showTooltip($event, row.item)"
                          @mouseleave="hideTooltip"
                          @click.stop="preventDefault">
                    <i class="fas fa-info-circle"></i>
                  </button>
                </div>
              </div>
              <div v-else-if="row.type === 'more'"
                   :key="row.key"
                   class="search-more hand"
                   data-kbd-item="more"
                   @click="liftSearchLimit">
                Ver {{ row.remaining }} resultado{{ row.remaining === 1 ? '' : 's' }} más
              </div>
            </template>
          </div>
        </div>

        <!-- Regiones: controla si clic en una delimitación entra a sus elementos
           (activo) o los agrega todos (inactivo, default). Visible al ver
           delimitaciones, también en resultados de búsqueda. -->
        <div v-if="showDrillToggle" class="add-all-bar">
          <label class="mp-switch">
            <input type="checkbox" v-model="drillIntoElements" />
            <span class="mp-switch-track"><span class="mp-switch-thumb"></span></span>
            <span class="sw-label">Explorar las delimitaciones al seleccionar</span>
          </label>
        </div>

        <!-- Sugerencias -->
        <div class="suggestions-zone" :class="{ 'expanded': showAllSuggestions }" v-show="visibleSuggestions.length > 0">
          <div class="suggestion-header">
            <span class="section-title">Sugerencias</span>
            <span class="more-link hand" @click="toggleSuggestions">
              {{ showAllSuggestions ? 'Ver menos' : 'Ver más' }}
            </span>
          </div>
          <div class="suggestions-content thinScroll" :class="{ 'expanded': showAllSuggestions }">
            <div v-for="item in visibleSuggestions" :key="item.Id" class="mp-list-row mp-list-row--strong suggestion-item hand" @click="onItemClick(item)">
              <div class="indicator-content">
                <div class="list-icon"><i :class="getIconClass(item.Icon)"></i></div>
                <div class="indicator-info">
                  <div class="indicator-name">{{ item.Label || item.Name }}</div>
                  <div class="indicator-meta">{{ item.Provider || itemSubtitle(item, null) }}</div>
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      <!-- Tooltip data-driven -->
      <transition name="fade">
        <div v-if="tooltip.visible && tooltip.item && tooltip.item.Info"
             class="preview-tooltip"
             :style="{ top: tooltip.top + 'px', left: tooltip.left + 'px', position: 'fixed' }"
             @mouseenter="keepTooltip = true"
             @mouseleave="keepTooltip = false; hideTooltip()">
          <div class="preview-header">
            <div class="preview-title">{{ tooltip.item.Info.Title || tooltip.item.Name }}</div>
          </div>
          <div v-for="(sec, i) in tooltip.item.Info.Sections" :key="i" class="preview-section">
            <div class="preview-label">{{ sec.Label }}</div>
            <div v-if="sec.Tags" class="year-tags">
              <span v-for="(t, ti) in sec.Tags" :key="ti" class="mp-chip-tag">{{ t }}</span>
            </div>
            <ul v-else-if="sec.List" :class="sec.List.length === 1 ? 'variablesSingle' : 'variables'">
              <li v-for="(v, vi) in sec.List" :key="vi">{{ v }}</li>
            </ul>
            <div v-else class="preview-value">{{ sec.Text }}</div>
          </div>
        </div>
      </transition>
    </div>
  </transition>
</template>

<script>
import { mixin as clickaway } from 'vue-clickaway';
import KeyboardAwareList from '@/map/classes/KeyboardAwareList';
import CatalogTree from '@/map/classes/catalog/CatalogTree';
import CatalogSearch from '@/map/classes/catalog/CatalogSearch';
import SearchResultRows from '@/map/classes/catalog/SearchResultRows';
import { buildIndicatorInfo } from './selectorTooltips';

// Nodo virtual de la categoría "Delimitaciones" del panel Explorar. No es una
// rama de `categories`: solo apila un nivel en el breadcrumb y conmuta el
// contenido del panel hacia los boundaries agrupados por su tipo. Ese nivel
// se muestra siempre como lista (el botón de grilla se oculta ahí adentro).
const BOUNDARIES_NODE = Object.freeze({
  Id: '__boundaries__',
  Name: 'Delimitaciones',
  IsBoundaryCategory: true,
});

export default {
  name: 'IndicatorSelector',
  mixins: [clickaway],
  props: {
    isOpen: { type: Boolean, default: false },
    // Punto de anclaje opcional { left, top } en coordenadas de viewport (p. ej.
    // el borde derecho del botón que abre el panel). Cuando se provee y no es
    // móvil, el panel se posiciona a la derecha de ese punto en vez de pegado al
    // borde izquierdo. El visor del mapa no lo usa, así que su layout no cambia.
    anchor: { type: Object, default: null },
    // Árbol nativo de GetFabIndicators / GetFabBoundaries. Cada nodo tiene
    // { Id, Name, Icon, Items }. La profundidad la determinan los datos:
    //   · Items diccionario { parent: hoja[] }        -> hojas agrupadas por separador
    //   · Items lista de nodos CON Items              -> sub-categorías navegables
    //   · Items lista de nodos SIN Items              -> hojas planas
    categories: { type: Array, default: () => [] },
    // Boundaries opcionales (delimitaciones) que se ofrecen en el panel.
    // Es el MISMO árbol que consume el panel Filtrar: tipo/agrupador (Límites
    // geográficos, Áreas administrativas...) -> delimitación (Provincias,
    // Departamentos...) -> hojas, y acá las hojas no se listan: cada
    // delimitación se ofrece como capa completa. Es un árbol SEPARADO de
    // `categories`: la búsqueda de indicadores trabaja sobre `categories`
    // únicamente, así que un boundary no puede aparecer como resultado de
    // indicador (ni viceversa). Los matches de boundaries se renderizan como
    // filas propias (type 'boundary') bajo su propio separador, y el clic
    // agrega o quita la capa completa (select-group / deselect con Type 'B'),
    // nunca una métrica.
    boundaries: { type: Array, default: () => [] },
    selection: { type: Array, default: () => [] },
    suggestions: { type: Array, default: () => [] },
    title: { type: String, default: 'Explorar' },
    rootLabel: { type: String, default: 'Categorías' },
    searchPlaceholder: { type: String, default: 'Buscar indicador o delimitación...' },
    itemNoun: { type: String, default: 'indicador' },
    itemNounPlural: { type: String, default: 'indicadores' },
    // Si está activo, el conteo de un nivel de hojas usa el nombre del propio
    // nodo en minúscula como sustantivo ("24 provincias", "539 municipios").
    nounFromNodeName: { type: Boolean, default: false },
    // Si está activo, los cortes de control de los NIVELES HOJA arrancan
    // expandidos (p. ej. los proveedores de indicadores). El listado unificado
    // de nivel 0 arranca colapsado igualmente.
    expandLeaves: { type: Boolean, default: false },
    multiSelect: { type: Boolean, default: false },
    allowMultiSelectToggle: { type: Boolean, default: true },
    showAddAll: { type: Boolean, default: false },
    addAllLabel: { type: String, default: 'Agregar todas' },
    // Si está activo, los nodos contenedores (ramas) muestran un checkbox que
    // selecciona o deselecciona todas sus hojas descendientes. Pensado para
    // delimitaciones (p. ej. marcar una provincia pinta sus departamentos).
    // No afecta la navegación: el checkbox no entra a la rama.
    selectableBranches: { type: Boolean, default: false },
    // Modo filtro: filtrar siempre es por una o varias delimitaciones concretas,
    // nunca "todas" (eso no filtra). Por eso no se muestran los controles de
    // "agregar todas" (ni en filas ni en separadores) y explorar las delimitaciones
    // es el comportamiento obligatorio (no un toggle). El panel además se dimensiona
    // con un alto mínimo/máximo cómodo para elegir.
    filterMode: { type: Boolean, default: false },
    // Si está activo, los eventos select/deselect emiten como segundo argumento
    // el nodo contenedor actual (el "tipo", p. ej. la delimitación Departamentos),
    // necesario para resolver el boundary al que pertenecen las hojas.
    // El consumidor del mapa ignora este segundo argumento, así que no lo afecta.
    emitContainer: { type: Boolean, default: false },
    groupCategories: { type: Boolean, default: false },
    closeOnSelect: { type: Boolean, default: true },
    // 'top' | 'middle' (default) | 'bottom'. Posición del panel lateral fijo
    // (sideToolbar.vue), controlada por App.vue. No afecta el caso con
    // anchor (el visor de la tabla no la usa).
    sidebarPosition: { type: String, default: 'middle' },
  },
  data() {
    return {
      searchQuery: '',
      navStack: [],
      // Se eligió algo desde que se abrió el panel: al cerrarse vuelve a la raíz.
      chosenSinceOpen: false,
      showAllSuggestions: false,
      keepTooltip: false,
      internalMulti: this.multiSelect,
      tooltip: { visible: false, top: 0, left: 0, item: null },
      // Para delimitaciones (regiones/filtro) el listado es más claro que la grilla
      // de tarjetas; para indicadores se mantiene la grilla por defecto.
      viewMode: this.selectableBranches ? 'list' : 'tree',   // 'tree' | 'list'
      drillIntoElements: this.filterMode ? true : false,   // regiones: si está activo,
                                  // clic en delimitación entra a sus elementos; si no
                                  // (default), agrega todos. En filtro: siempre activo.
      expanded: {},       // sectionKey -> true cuando el separador está expandido
                          // (en listado, por defecto expandido; en árbol, según expandLeaves)
      panelStyle: null,   // posición calculada cuando se ancla a un invocador
      searchRenderLimit: 50,    // máximo de filas de búsqueda a renderizar de entrada
      searchLimitLifted: false, // "Ver más": renderizar todas las coincidencias
    };
  },
  created() {
    // Navegación por teclado de la lista (no reactivo a propósito).
    this.kbd = new KeyboardAwareList({
      getInput: () => this.$refs.searchInput,
      getContainer: () => this.$el,
      onEnter: this.kbdOnEnter,
      onSpace: this.kbdOnSpace,
      onEscape: () => this.onEscape(),
      onCtrlBackspace: this.kbdGoUp,
    });
  },
  mounted() {
    if (this.isOpen) this.kbd.attach();
  },
  beforeDestroy() {
    this.kbd.detach();
  },
  computed: {
    // Con sidebarPosition 'top'/'bottom' el panel se ajusta a ese borde en
    // vez de quedar centrado verticalmente (el default de .indicator-selector-wrapper).
    // No aplica con anchor (otro mecanismo de posicionamiento, ver panelStyle)
    // ni en mobile (el panel ahí se desliza desde abajo siempre).
    positionStyle() {
      if (this.anchor || this.isMobile) return null;
      if (this.sidebarPosition === 'top') {
        return { top: '20px', bottom: 'auto', margin: '0' };
      }
      if (this.sidebarPosition === 'bottom') {
        return { bottom: '20px', top: 'auto', margin: '0' };
      }
      return null;
    },
    // El switch "Explorar las delimitaciones al seleccionar" se ofrece cuando hay
    // delimitaciones a la vista, donde el clic es ambiguo (¿se agregan a la pivot o
    // se entra a explorarlas?): en resultados de búsqueda con delimitaciones, en el
    // listado de la raíz (que ya muestra delimitaciones como "Provincias"), o
    // navegando dentro de boundaries. No aparece en la grilla de tipos ni en hojas.
    showDrillToggle() {
      if (!this.selectableBranches) return false;
      if (this.insideBoundaries) return false;
      // En filtro, explorar es obligatorio (no un toggle): no se ofrece.
      if (this.filterMode) return false;
      if (this.searchQuery) {
        return this.filteredBranches.some(e => this.tree.IsDelimitation(e.branch));
      }
      // Listado en la raíz: hay delimitaciones si alguna rama de las categorías lo es.
      if (this.listModeActive) {
        var tree = this.tree;
        return this.categories.some(function (cat) {
          var content = tree.ContentOf(cat);
          return content.branches.some(function (b) { return tree.IsDelimitation(b); }) ||
            (content.branches.length === 0 && content.sections.some(function (s) { return s.Items && s.Items.length; }) && tree.IsDelimitation(cat));
        });
      }
      if (!this.navStack.length) return false;
      var branches = this.currentBranches;
      if (!branches.length) return false;
      return branches.every(b => this.tree.IsDelimitation(b));
    },
    isMobile() {
      return window.SegMap && window.SegMap.Configuration && window.SegMap.Configuration.IsMobile;
    },
    isMulti() { return this.internalMulti; },
    multiSelectLabel() {
      if (this.isMulti) {
        return 'Salir de selección múltiple';
      }
      return 'Selección múltiple';
    },
    collapseAllLabel() {
      if (this.allCollapsed) {
        return 'Expandir todos';
      }
      return 'Colapsar todos';
    },
    viewModeLabel() {
      if (this.listModeActive) {
        return 'Ver como grilla';
      }
      return 'Ver como listado';
    },
    selectedIds() { return new Set(this.selection.map(s => s.Id)); },
    visibleSuggestions() {
      return this.showAllSuggestions ? this.suggestions : this.suggestions.slice(0, 3);
    },
    currentNode() {
      return this.navStack.length ? this.navStack[this.navStack.length - 1] : null;
    },
    // ¿Se está viendo el nivel virtual de boundaries (la categoría que se
    // abre desde la tarjeta "Delimitaciones" de la raíz)?
    insideBoundaries() {
      return this.currentNode != null && this.currentNode.IsBoundaryCategory === true;
    },
    // El botón de grilla/listado se OCULTA (en vez de deshabilitarse) cuando
    // el modo que ofrecería no aplica: en el nivel de boundaries (siempre
    // lista), en niveles de hojas sin ramas para mostrar como tarjetas, y
    // buscando dentro de un nivel.
    showViewToggle() {
      if (this.insideBoundaries) return false;
      return this.showingCards || this.listModeActive;
    },
    // Contenido del nivel actual: ramas (navegables) o secciones de hojas.
    currentContent() {
      // El nodo virtual de boundaries no pertenece al árbol: contenido
      // vacío, el listado lo arma boundaryLevelRows.
      if (this.insideBoundaries) {
        return { branches: [], sections: [] };
      }
      if (!this.currentNode) {
        return { branches: this.categories, sections: [] };
      }
      return this.tree.ContentOf(this.currentNode);
    },
    currentBranches() { return this.currentContent.branches; },
    currentSections() { return this.currentContent.sections; },
    // ¿Hay boundaries que ofrecer? (tarjeta y listado de la raíz del panel)
    hasBoundaries() {
      return !!(this.boundaries && this.boundaries.length);
    },
    // Árbol e índice de búsqueda de los boundaries, separados del árbol de
    // indicadores (tree / catalogSearch): la búsqueda de unos nunca contamina
    // a la del otro.
    boundariesTree() {
      return this.hasBoundaries ? new CatalogTree(this.boundaries) : null;
    },
    boundariesSearch() {
      return this.boundariesTree ? new CatalogSearch(this.boundariesTree) : null;
    },
    // Delimitaciones ofrecibles: los nodos que se agregan como capa completa
    // (Provincias, Departamentos...). En el árbol de boundaries cuelgan de los
    // tipos/agrupadores (Límites geográficos, Áreas administrativas...), que
    // no se ofrecen como filas: en el listado raíz se saltean (sería un nivel
    // de más) y en la búsqueda solo cuentan estas.
    boundaryNodes() {
      if (!this.boundariesTree) return [];
      const tree = this.boundariesTree;
      const out = [];
      for (const root of this.boundaries) {
        const content = tree.ContentOf(root);
        if (content.branches.length) {
          for (const br of content.branches) {
            if (tree.IsDelimitation(br)) out.push(br);
          }
        } else if (tree.IsDelimitation(root)) {
          // Árbol sin nivel de agrupador: la raíz ya es la delimitación.
          out.push(root);
        }
      }
      return out;
    },
    // Conteo legible para la tarjeta y el separador de la raíz.
    boundaryCountLabel() {
      const n = this.boundaryNodes.length;
      return n === 1 ? '1 delimitación' : n + ' delimitaciones';
    },
    // La tarjeta "Delimitaciones" solo vive en la grilla de la raíz (en el
    // listado raíz las delimitaciones ya aparecen como filas).
    rootBoundaryCard() {
      return !this.navStack.length && this.boundaryNodes.length > 0;
    },
    // Secciones del nivel boundaries (dentro de la tarjeta): cada tipo como
    // separador y debajo sus delimitaciones como filas. Los tipos NO se
    // navegan: son solo el corte de control del listado.
    boundarySections() {
      if (!this.insideBoundaries || !this.boundariesTree) return [];
      const tree = this.boundariesTree;
      const sections = [];
      for (const root of this.boundaries) {
        const content = tree.ContentOf(root);
        const nodes = [];
        for (const br of content.branches) {
          if (tree.IsDelimitation(br)) nodes.push(br);
        }
        if (nodes.length) {
          sections.push({ key: 'bnd_' + this.containerKey(root), name: root.Name, nodes });
        } else if (tree.IsDelimitation(root)) {
          // Agrupador ausente: la delimitación va directa y sin separador.
          sections.push({ key: 'bnd_' + this.containerKey(root), name: '', nodes: [root] });
        }
      }
      return sections;
    },
    // Filas del nivel boundaries: separadores por tipo + filas de
    // delimitación (cada una alterna su capa completa; nunca navegan a las
    // hojas).
    boundaryLevelRows() {
      const rows = [];
      for (const section of this.boundarySections) {
        if (section.name) {
          rows.push({ type: 'header', key: 'h_' + section.key, sectionKey: section.key,
            name: section.name, count: section.nodes.length, selectable: false });
          if (this.isCollapsed(section.key)) continue;
        }
        for (const node of section.nodes) {
          rows.push({ type: 'boundary', key: section.key + '|' + this.containerKey(node), node });
        }
      }
      return rows;
    },
    // Boundaries que coinciden con la búsqueda (por identidad contra
    // boundaryNodes: un agrupador cuyo nombre matchee no se ofrece). Se
    // buscan desde la raíz y desde el propio nivel de boundaries; dentro de
    // una categoría de indicadores la búsqueda es scoped a esa categoría
    // ("Buscar en salud..."), y desde ahí se puede ampliar con "Buscar sin el
    // filtro", que vuelve a la raíz y sí incluye boundaries.
    filteredBoundaries() {
      if (!this.boundariesSearch || !this.searchQuery) return [];
      if (this.navStack.length && !this.insideBoundaries) return [];
      return this.boundariesSearch.FindBranches(this.searchQuery, null)
        .filter(e => this.boundaryNodes.indexOf(e.branch) !== -1);
    },
    groupedBranches() {
      const groups = [];
      const index = new Map();
      for (const br of this.currentBranches) {
        const key = br.Group || '';
        if (!index.has(key)) {
          const g = { Name: br.Group || '', Branches: [] };
          index.set(key, g);
          groups.push(g);
        }
        index.get(key).Branches.push(br);
      }
      return groups;
    },
    currentLeafItems() {
      const out = [];
      for (const section of this.currentSections) {
        for (const item of section.Items) out.push(item);
      }
      return out;
    },
    // El árbol y su índice de búsqueda se reconstruyen solo al cambiar el catálogo.
    tree() {
      return new CatalogTree(this.categories);
    },
    catalogSearch() {
      return new CatalogSearch(this.tree, { RebuildInfo: buildIndicatorInfo });
    },
    // Helper para armar el snippet de keyword match (compartido con el
    // searchPanel): cuando una hoja coincide por keyword y no por name,
    // muestra la frase keyword resaltada entre `...` antes del subtítulo.
    searchRows() {
      return new SearchResultRows(this.tree);
    },
    // Hojas bajo el nodo actual (o todo el árbol en la raíz) que coinciden por
    // nombre, palabras clave o código exacto. En el nivel de boundaries no
    // hay hojas de indicadores que buscar.
    filteredItems() {
      if (this.insideBoundaries) return [];
      return this.catalogSearch.FindItems(this.searchQuery, this.currentNode);
    },
    // Ramas cuyo nombre coincide con la búsqueda (p. ej. "Departamentos" al
    // buscar "departamento"): se ofrecen primero para entrar y ver sus hojas.
    filteredBranches() {
      if (this.insideBoundaries) return [];
      return this.catalogSearch.FindBranches(this.searchQuery, this.currentNode);
    },
    listModeActive() {
      return this.viewMode === 'list' && !this.navStack.length;
    },
    // Se está mostrando el grid de tarjetas (cuadrados) en modo árbol.
    showingCards() {
      return !this.searchQuery && !this.listModeActive && this.currentBranches.length > 0;
    },
    // Título del tramo de resultados de búsqueda, según lo que lista el panel
    // ("Indicadores", "Delimitaciones", "Regiones").
    searchResultsTitle() {
      return this.itemNounPlural.charAt(0).toUpperCase() + this.itemNounPlural.slice(1);
    },
    renderRows() {
      if (this.searchQuery) {
        const rowsHelper = this.searchRows;
        const branchRows = this.filteredBranches.map(e => ({
          type: 'branch',
          branch: e.branch,
          parent: e.parent,
          key: 'sb|' + this.containerKey(e.branch),
          highlightedName: rowsHelper.highlightName(e.branch.Name, e.nameMatches)
        }));
        const itemRows = this.filteredItems.map(e => {
          const subtitle = this.itemSubtitle(e.item, e.container);
          return {
            type: 'item',
            item: e.item,
            container: e.container,
            key: this.containerKey(e.container) + '|' + e.item.Id,
            snippet: rowsHelper.snippetOf(e, subtitle),
            highlightedName: rowsHelper.highlightName(e.item.Name, e.nameMatches)
          };
        });
        // Las ramas coincidentes (contenedores) van primero, para entrar en ellas.
        let all = branchRows.concat(itemRows);
        // Separador con el título de lo que lista el panel arriba de sus
        // matches, SIEMPRE que los haya (aunque no haya delimitaciones): en la raíz
        // la búsqueda convive con resultados de boundaries, así que cada
        // tramo de la lista queda tipificado con su propio corte de control.
        if (all.length) {
          all = [{
            type: 'header',
            key: 'h__search_indicators__',
            sectionKey: '__search_indicators__',
            name: this.searchResultsTitle,
            count: all.length,
            selectable: false,
          }].concat(all);
        }
        // Los boundaries coincidentes van al final, bajo su propio separador:
        // son otro tipo de entidad, y un match de boundary jamás debe leerse
        // como resultado de indicador.
        const matchedBoundaryRows = this.filteredBoundaries.map(e => ({
          type: 'boundary',
          node: e.branch,
          key: 'bnd|' + this.containerKey(e.branch),
          highlightedName: rowsHelper.highlightName(e.branch.Name, e.nameMatches)
        }));
        if (matchedBoundaryRows.length) {
          all.push({ type: 'header', key: 'h__search_boundaries__', sectionKey: '__search_boundaries__',
            name: 'Delimitaciones', count: matchedBoundaryRows.length, selectable: false });
          all = all.concat(matchedBoundaryRows);
        }
        // Con búsquedas de pocos caracteres el match puede ser de miles de filas;
        // el filtrado es barato pero renderizarlas todas no. Se muestran las
        // primeras y se ofrece "Ver más" para renderizar el resto a pedido.
        if (!this.searchLimitLifted && all.length > this.searchRenderLimit) {
          const shown = all.slice(0, this.searchRenderLimit);
          shown.push({ type: 'more', key: '__more__', remaining: all.length - this.searchRenderLimit });
          return shown;
        }
        return all;
      }
      // Nivel de boundaries (desde la tarjeta "Delimitaciones"): siempre
      // lista, con los tipos como separadores.
      if (this.insideBoundaries) {
        return this.boundaryLevelRows;
      }
      const rows = [];
      if (this.listModeActive) {
        // Listado unificado: nivel 0 como corte de control colapsable; debajo,
        // el nivel 1 (hojas seleccionables, o ramas navegables si son tipos).
        for (const cat of this.categories) {
          const sKey = 'cat_' + this.containerKey(cat);
          const content = this.tree.ContentOf(cat);
          rows.push({ type: 'header', key: 'h_' + sKey, sectionKey: sKey, name: cat.Name, count: this.branchLabel(cat), selectable: false });
          if (this.isCollapsed(sKey)) continue;
          if (content.branches.length) {
            for (const br of content.branches) {
              rows.push({ type: 'branch', key: sKey + '|b' + this.containerKey(br), branch: br, parent: cat });
            }
          } else {
            for (const section of content.sections) {
              for (const item of section.Items) {
                rows.push({ type: 'item', item, container: cat, key: sKey + '|' + item.Id });
              }
            }
          }
        }
        // Boundaries al pie del listado de la raíz: las delimitaciones como
        // filas propias (agregar/quitar la capa completa), sin sus hojas y
        // salteando el nivel de tipos (el agrupador sería un nivel de más
        // acá; se ve entrando a la tarjeta "Delimitaciones").
        if (this.boundaryNodes.length) {
          rows.push({ type: 'header', key: 'h_boundaries_root', sectionKey: 'boundaries_root',
            name: 'Delimitaciones', count: this.boundaryCountLabel, selectable: false });
          if (!this.isCollapsed('boundaries_root')) {
            for (const node of this.boundaryNodes) {
              rows.push({ type: 'boundary', key: 'boundaries_root|' + this.containerKey(node), node });
            }
          }
        }
        return rows;
      }
      for (const section of this.currentSections) {
        if (section.Name) {
          rows.push({ type: 'header', key: 'h_' + section.Key, sectionKey: section.Key,
            name: section.Name, count: null, selectable: true, items: section.Items,
            groupId: (section.GroupId != null ? section.GroupId : null),
            code: (section.Code != null ? section.Code : null) });
          if (this.isCollapsed(section.Key)) continue;
        }
        for (const item of section.Items) {
          rows.push({ type: 'item', item, container: this.currentNode, key: section.Key + '|' + item.Id });
        }
      }
      return rows;
    },
    // Claves de los separadores visibles (para "Colapsar todos").
    visibleHeaderKeys() {
      if (this.searchQuery) return [];
      if (this.insideBoundaries) {
        return this.boundarySections.filter(s => s.name).map(s => s.key);
      }
      if (this.listModeActive) {
        const keys = this.categories.map(c => 'cat_' + this.containerKey(c));
        // El separador de boundaries del listado raíz también colapsa.
        if (this.boundaryNodes.length) keys.push('boundaries_root');
        return keys;
      }
      return this.currentSections.filter(s => s.Name).map(s => s.Key);
    },
    hasHeaders() { return this.visibleHeaderKeys.length > 0; },
    allCollapsed() {
      return this.hasHeaders && this.visibleHeaderKeys.every(k => this.isCollapsed(k));
    },
    // Hay filas chequeables a la vista (ignora el colapso): habilita el
    // modo múltiple. Cuentan las hojas de indicadores Y las filas de
    // boundaries (nivel propio de delimitaciones, listado raíz y búsqueda),
    // así que el toggle de multiselección se ofrece igual que para
    // indicadores. El default sigue siendo multi apagado: sin multiselección
    // no hay casillas y el clic es un select común (agrega la capa y cierra).
    hasSelectableRows() {
      if (this.searchQuery) return true;
      if (this.insideBoundaries) return this.boundaryNodes.length > 0;
      if (this.listModeActive) {
        return this.categories.some(c => !this.tree.ContentOf(c).branches.length) ||
          this.boundaryNodes.length > 0;
      }
      return this.currentSections.some(s => s.Items.length > 0);
    },
    dynamicPlaceholder() {
      return this.currentNode
        ? ('Buscar en ' + this.currentNode.Name.toLowerCase() + '...')
        : this.searchPlaceholder;
    },
    // Cualquier cambio del contenido visible de la lista (búsqueda, nivel,
    // colapsos, modo de vista) devuelve el elemento activo por teclado a -1.
    // Se devuelve un arreglo nuevo en cada recálculo para que el watcher dispare.
    kbdContentKey() {
      return [this.renderRows, this.currentBranches, this.groupedBranches,
        this.navStack, this.searchQuery, this.listModeActive];
    },
  },
  watch: {
    isOpen(val) {
      if (val) {
        this.kbd.attach();
        this.$nextTick(() => {
          if (!this.$isMobile()) {
            if (this.$refs.searchInput) this.$refs.searchInput.focus();
          }
          this.positionPanel();
        });
      } else {
        this.kbd.detach();
        // Al cerrarse, el panel se oculta pero conserva su estado de navegación
        // (rama, listado, búsqueda), para reabrir donde estaba; salvo que se haya
        // elegido algo: entonces reabre en la raíz, que es lo que se espera tras
        // haber completado una elección.
        if (this.chosenSinceOpen) {
          this.goHome();
          this.chosenSinceOpen = false;
        }
        this.panelStyle = null;
        this.hideTooltip();
        this.keepTooltip = false;
      }
    },
    multiSelect(val) { this.internalMulti = val; },
    // Cada cambio de texto vuelve a acotar el render de resultados (el "Ver más"
    // se reinicia): así escribir un carácter más no arrastra miles de filas.
    searchQuery() { this.searchLimitLifted = false; },
    kbdContentKey() { this.kbd.reset(); },
  },
  methods: {
    // Posiciona el panel a la derecha del invocador y centrado verticalmente en
    // él (mitad arriba, mitad abajo), sin pasar el borde superior ni inferior.
    positionPanel() {
      if (!this.anchor || this.isMobile) { this.panelStyle = null; return; }
      var panel = this.$refs.floatingPanel;
      if (!panel) return;
      var rect = panel.getBoundingClientRect();
      var width = rect.width || 420;
      var height = rect.height || 0;
      var gap = 8;
      var margin = 8;
      var left = this.anchor.left + gap;
      if (left + width > window.innerWidth) {
        left = Math.max(margin, window.innerWidth - width - margin);
      }
      var top = this.anchor.centerY - height / 2;
      var maxTop = Math.max(margin, window.innerHeight - height - margin);
      top = Math.min(Math.max(margin, top), maxTop);
      this.panelStyle = { left: left + 'px', top: top + 'px', bottom: 'auto', margin: '0' };
    },
    branchLabel(node) {
      return this.tree.BranchLabel(node, this.itemNoun, this.itemNounPlural, this.nounFromNodeName);
    },
    containerKey(container) {
      if (!container) return '';
      return container.Id != null ? container.Id : (container.Name || '');
    },
    closePanel() { this.$emit('close'); },
    onEscape() { if (this.isMulti) this.toggleMultiSelect(); else this.closePanel(); },
    // ── Teclado (ver KeyboardAwareList) ─────────────────────────────────────────
    // Enter sobre una hoja en selección múltiple la marca (si no lo estaba) y
    // cierra el panel; en cualquier otro caso equivale a un clic sobre el
    // elemento activo.
    kbdOnEnter(kind, el) {
      if (kind === 'item' && this.isMulti) {
        if (!el.classList.contains('is-selected')) el.click();
        this.closePanel();
        return true;
      }
      return false;
    },
    // Espacio sobre una hoja: activa la selección múltiple si hacía falta y
    // alterna su casilla.
    kbdOnSpace(kind, el) {
      if (kind !== 'item') return;
      if (!this.isMulti) {
        if (!this.allowMultiSelectToggle) return;
        this.toggleMultiSelect();
      }
      el.click();
    },
    // Ctrl+Backspace con el buscador vacío: sube un nivel del breadcrumb.
    kbdGoUp() {
      if (!this.navStack.length) return false;
      if (this.navStack.length === 1) this.goHome();
      else this.goToDepth(this.navStack.length - 2);
      return true;
    },
    // Los agrupadores de nivel 0 (tipos de indicador, tipos de límites) se
    // muestran con el ícono de capas en vez del propio.
    branchIcon(row) {
      if (this.categories.indexOf(row.branch) !== -1) return 'fas fa-layer-group';
      return this.getIconClass(row.branch.Icon || (row.parent && row.parent.Icon));
    },
    toggleMultiSelect() {
      this.internalMulti = !this.internalMulti;
      this.$emit('update:multiSelect', this.internalMulti);
    },
    panLeftSwipeClose() {
                        if (event.srcElement.className === 'excluded' ||
                                window.getSelection().toLocaleString().length > 0) {
                                return;
                        }
                        this.closePanel();
    },
    goHome() {
      this.navStack = [];
      this.searchQuery = '';
      // En la raíz, si no hay hojas chequeables, el modo múltiple no aplica.
      // (Antes esto lo hacía un watcher reactivo, que se disparaba con cualquier
      // transición —incluido limpiar la búsqueda— y apagaba el multi sin querer.)
      if (this.internalMulti && !this.hasSelectableRows) {
        this.internalMulti = false;
        this.$emit('update:multiSelect', false);
      }
    },
    goToDepth(depth) {
      this.navStack = this.navStack.slice(0, depth + 1);
      this.searchQuery = '';
    },
    // Repite la búsqueda actual desde la raíz, descartando la subruta. Útil cuando
    // el usuario buscó dentro de una rama (p. ej. "Regiones físicas") sin darse
    // cuenta y no hubo resultados: el término se conserva y el ámbito se amplía.
    searchFromRoot() {
      this.navStack = [];
    },
    // Entra al nivel virtual de boundaries (tarjeta "Delimitaciones" de la
    // grilla raíz). Ahí el contenido es siempre una lista agrupada por tipo;
    // desde este panel nunca se navega hacia las hojas de una delimitación.
    enterBoundaries() {
      this.navStack = [BOUNDARIES_NODE];
      this.searchQuery = '';
      this.$nextTick(() => {
        const body = this.$el.querySelector('.indicator-body');
        if (body) body.scrollTop = 0;
      });
    },
    enterBranch(node) {
      // Regiones: si "ver cada elemento" está inactivo (default), clic en una
      // delimitación agrega todos sus elementos en vez de entrar a navegarla.
      // Si está activo, se navega. Solo aplica a delimitaciones (no a grupos de
      // tipo ni a hojas).
      if (this.selectableBranches && !this.drillIntoElements && this.tree.IsDelimitation(node)) {
        this.chosenSinceOpen = true;
        this.$emit('select-group', node);
        if (!this.isMulti && this.closeOnSelect) this.closePanel();
        return;
      }
      this.navStack = this.navStack.concat(node);
      this.searchQuery = '';
      this.$nextTick(() => {
        const body = this.$el.querySelector('.indicator-body');
        if (body) body.scrollTop = 0;
      });
    },
    // ── Selección ────────────────────────────────────────────────────────────
    isSelected(item) { return this.selectedIds.has(item.Id); },
    // Estado del check de un corte de control sobre su conjunto de hojas.
    leavesSelectionState(leaves) {
      if (!leaves || !leaves.length) return 'none';
      let selected = 0;
      for (const leaf of leaves) if (this.selectedIds.has(leaf.Id)) selected++;
      if (selected === 0) return 'none';
      if (selected === leaves.length) return 'all';
      return 'some';
    },
    // Pinta/despinta todas las hojas del corte de control.
    toggleLeavesSelection(leaves, container) {
      if (!leaves || !leaves.length) return;
      if (this.leavesSelectionState(leaves) === 'all') {
        this.emitDeselect(leaves, container);
      } else {
        const toAdd = leaves.filter(leaf => !this.selectedIds.has(leaf.Id));
        this.emitSelect(toAdd.length ? toAdd : leaves, container);
      }
    },
    // Agrega todas las hojas de un corte de control a la tabla (sin alternar):
    // usado por el ícono de capa cuando la multiselección está desactivada.
    addLeaves(leaves, container) {
      if (!leaves || !leaves.length) return;
      this.emitSelect(leaves, container);
      if (!this.isMulti && this.closeOnSelect) this.closePanel();
    },
    // Emisión con o sin contenedor según emitContainer.
    emitSelect(items, container) {
      this.chosenSinceOpen = true;
      if (this.emitContainer) this.$emit('select', items, container);
      else this.$emit('select', items);
    },
    emitDeselect(items, container) {
      if (this.emitContainer) this.$emit('deselect', items, container);
      else this.$emit('deselect', items);
    },
    onItemClick(item, container) {
      if (this.isMulti) {
        if (this.isSelected(item)) this.emitDeselect([item], container);
        else this.emitSelect([item], container);
      } else {
        this.emitSelect([item], container);
        // En selección simple, tras elegir se limpia el texto de búsqueda (en
        // multiselección se conserva para seguir agregando sobre el mismo filtro).
        this.searchQuery = '';
        if (this.closeOnSelect) this.closePanel();
      }
    },
    removeChip(chip) { this.emitDeselect([chip.Item || chip], chip.Container || null); },
    clearSelection() {
      if (!this.selection.length) return;
      this.emitDeselect(this.selection.map(c => c.Item || c), null);
    },
    clearSearch() {
      this.searchQuery = '';
      this.$nextTick(() => { if (this.$refs.searchInput) this.$refs.searchInput.focus(); });
    },
    liftSearchLimit() { this.searchLimitLifted = true; },
    // "Ver todas en el mapa": agrega el nivel actual como entidad (capa). No marca
    // hojas; emite el nodo contenedor para que el consumidor use su Id.
    onSelectGroup() {
      if (!this.currentNode) return;
      this.chosenSinceOpen = true;
      this.$emit('select-group', this.currentNode);
      if (!this.isMulti && this.closeOnSelect) this.closePanel();
    },
    // ── Boundaries (prop `boundaries`) ─────────────────────────────────────
    // Activa cuando hay un chip de capa de boundary (Type 'B') con el mismo
    // Id. Se consulta por Type y no solo por Id: un indicador o una región
    // de recorte podría compartir el Id numérico del nodo.
    isBoundarySelected(node) {
      return this.selection.some(s => s.Item && s.Item.Type === 'B' && s.Id === node.Id);
    },
    boundaryIcon(node) {
      return (node.Icon && node.Icon.indexOf('fa') === 0) ? node.Icon : 'fas fa-map';
    },
    // Mismo criterio que el panel Filtrar: "24 provincias".
    boundaryLabel(node) {
      if (!this.boundariesTree) return '';
      return this.boundariesTree.BranchLabel(node, 'delimitación', 'delimitaciones', true);
    },
    // Clic en una delimitación: si no está en el mapa, la agrega como capa
    // (select-group; el consumidor resuelve con AddBoundaryById, Type 'B').
    // Si ya está, la quita (deselect con Type 'B' -> boundary.Remove).
    // Nunca pasa por los caminos de métrica.
    onBoundaryClick(node) {
      if (this.isBoundarySelected(node)) {
        this.$emit('deselect', [{ Id: node.Id, Type: 'B', Name: node.Name }]);
        return;
      }
      this.chosenSinceOpen = true;
      this.$emit('select-group', node);
      if (!this.isMulti && this.closeOnSelect) this.closePanel();
    },
    // ── Colapso y vista ──────────────────────────────────────────────────────────
    // Colapsado salvo decisión explícita del usuario; el default depende del
    // contexto: el listado unificado siempre arranca colapsado, los niveles hoja
    // según expandLeaves.
    isCollapsed(key) {
      if (key in this.expanded) return !this.expanded[key];
      if (this.listModeActive || this.insideBoundaries) return false;
      return !this.expandLeaves;
    },
    toggleCollapse(key) { this.$set(this.expanded, key, this.isCollapsed(key)); },
    toggleCollapseAll() {
      const expand = this.allCollapsed;
      for (const key of this.visibleHeaderKeys) this.$set(this.expanded, key, expand);
    },
    toggleViewMode() {
      // En el nivel de boundaries el listado es obligatorio: el botón ni
      // siquiera se muestra (showViewToggle); esto es una salvaguarda.
      if (this.insideBoundaries) return;
      if (this.navStack.length) {
        // Desde un nivel interior, el botón lleva a la raíz en modo listado.
        this.navStack = [];
        this.searchQuery = '';
        this.viewMode = 'list';
        this.expanded = {};
        return;
      }
      this.viewMode = this.viewMode === 'tree' ? 'list' : 'tree';
      // Al entrar a listado, todos los tipos arrancan expandidos (se descartan
      // los colapsos manuales de una visita anterior).
      if (this.viewMode === 'list') this.expanded = {};
    },
    // Desde el listado unificado, entrar a un tipo apila ambos niveles
    // para que el breadcrumb refleje la ruta completa.
    enterListBranch(parent, branch) {
      // Misma lógica invertida que enterBranch: inactivo (default) agrega todos
      // los elementos de la delimitación; activo, entra a navegarla.
      if (this.selectableBranches && !this.drillIntoElements && this.tree.IsDelimitation(branch)) {
        this.chosenSinceOpen = true;
        this.$emit('select-group', branch);
        if (!this.isMulti && this.closeOnSelect) this.closePanel();
        return;
      }
      // Desde el listado, parent y branch forman la pila de dos niveles.
      // Desde la búsqueda, parent puede ser null (rama en la raíz): solo la rama.
      this.navStack = parent ? [parent, branch] : [branch];
      this.searchQuery = '';
      this.$nextTick(() => {
        const body = this.$el.querySelector('.indicator-body');
        if (body) body.scrollTop = 0;
      });
    },
    // ── Display ────────────────────────────────────────────────────────────────
    itemIcon(item, container) {
      return this.getIconClass(item.Icon || (container ? container.Icon : null));
    },
    itemSubtitle(item, container) {
      return this.tree.ItemSubtitle(item, container);
    },
    hasInfo(item) { return !!item.Info; },
    // Los íconos llegan como clases FontAwesome desde la base; sin traducción.
    getIconClass(icon) {
      return (icon && icon.indexOf('fa') === 0) ? icon : 'fas fa-map-pin';
    },
    // ── Tooltip ────────────────────────────────────────────────────────────────
    showTooltip(event, item) {
      if (this.keepTooltip) return;
      if (this._hideTimer) { clearTimeout(this._hideTimer); this._hideTimer = null; }
      const rect = event.target.getBoundingClientRect();
      const tooltipWidth = 420;
      let left = rect.right + 10;
      if (left + tooltipWidth > window.innerWidth) left = rect.left - tooltipWidth - 10;
      this.tooltip = { visible: true, top: rect.top, left, item };
      this.$nextTick(() => {
        const el = this.$el.querySelector('.preview-tooltip');
        if (!el) return;
        let top = rect.top;
        if (top + el.offsetHeight > window.innerHeight - 12) top = window.innerHeight - el.offsetHeight - 12;
        if (top < 8) top = 8;
        this.tooltip = { ...this.tooltip, top };
      });
    },
    hideTooltip() {
      this._hideTimer = setTimeout(() => {
        if (!this.keepTooltip) this.tooltip.visible = false;
        this._hideTimer = null;
      }, 120);
    },
    toggleSuggestions() { this.showAllSuggestions = !this.showAllSuggestions; },
    preventDefault(e) { e.preventDefault(); e.stopPropagation(); },
  },
};
</script>

<style scoped>
/* Wrapper posicionado (como en searchPanel.vue): sobre él actúa la transición global slide-right. */
        .indicator-selector-wrapper {
                position: absolute;
                left: calc(92px + var(--mp-side-offset, 0px));
                top: 0;
                bottom: 0;
                margin: auto 0;
                width: 420px;
                max-width: calc(100vw - 112px - var(--mp-side-offset, 0px));
                min-height: min(50vh, 400px);
                max-height: min(80vh, 750px);
                border-radius: 12px;
                z-index: 1050;
                display: flex;
                flex-direction: column;
        }

/* Panel */
        .floating-panel {
                flex: 1 1 auto;
                min-height: 0;
                margin: 0;
                background: white;
                border-radius: inherit;
                border: 1px solid rgb(165 164 164 / 50%);
                display: flex;
                flex-direction: column;
                overflow: hidden;
        }

/* Encabezado */
        .panel-header {
                padding: 12px 16px 8px 16px;
                display: flex;
                justify-content: space-between;
                align-items: center;
                flex-shrink: 0;
        }
.panel-header-actions { display: flex; align-items: center; gap: 4px; }

/* Breadcrumb */
        .breadcrumb-nav {
                padding: 0px 12px 2px 24px;
                font-size: 16px;
                flex-shrink: 0;
                line-height: 1.75em;
        }
.breadcrumb-item { color: #666; transition: color 0.2s; }
.breadcrumb-item:not(.active) { cursor: pointer; }
.breadcrumb-item:not(.active):hover { color: #333; text-decoration: underline; }
.breadcrumb-item.active { color: #333; font-weight: 500; }
.breadcrumb-sep { margin: 0 8px; color: #ccc; }

/* Cuerpo */
        .indicator-body {
                flex: 1;
                overflow-y: auto;
                padding:  4px 15px 20px 15px;
                min-height: 150px;
        }

/* Chips */
        .chips-zone {
                position: relative;
                padding: 12px;
                padding-bottom: 6px;
                padding-left: 20px;
        }
        .chips-clear {
                margin-right: 8px;
                float: right;
                z-index: 1;
        }
.chips-scroll {
  display: flex; flex-wrap: wrap; gap: 8px;
  max-height: 96px; overflow-y: auto; /* ~3 renglones, luego scroll */
  padding-right: 28px; /* lugar para la cruz */
}
.chips-scroll::-webkit-scrollbar { width: 6px; }
.chips-scroll::-webkit-scrollbar-track { background: #f1f1f1; }
.chips-scroll::-webkit-scrollbar-thumb { background: #ccc; border-radius: 3px; }

/* Búsqueda */
        /* Search Input */
        .search-container {
                position: relative;
                padding: 12px 20px 12px 20px;
                margin-bottom: 2px;
        }
/* Grid de categorías */
.categories-grid { display: grid; grid-template-columns: repeat(2, 1fr); gap: 12px; margin-bottom: 8px; }
.category-card {
  padding: 14px 10px; border: 1px solid #e0e0e0; border-radius: 4px;
  text-align: center; transition: all 0.2s; background: white;
}
@media (hover: hover) {
  .category-card:hover {
    border-color: var(--mp-selection); box-shadow: 0 4px 12px rgba(33, 150, 243, 0.15); transform: translateY(-2px);
  }
}
.category-card.featured { background: linear-gradient(135deg, #c3c3c3 0%, #818181 100%); color: white; border: none; }
.category-card.featured .category-name { color: white; }
.category-card.featured .category-count { color: rgba(255, 255, 255, 0.8); }
	.category-icon {
		font-size: 32px;
		color: var(--mp-primary);
		display: block;
		margin-bottom: 12px;
	}
.category-icon.featured { text-shadow: none; color: #69bad5; }
.category-name { font-size: 15px; color: #333; margin-bottom: 4px; line-height: 1.3; font-weight: 500; }
.category-count { font-size: 13px; color: #999; padding-top: 2px; line-height: 1.3; }

/* Boundaries (panel Explorar): tarjeta de categoría, nivel propio y filas
   de resultados de búsqueda. El estado seleccionado de una fila refleja que
   la capa ya está en el mapa; el clic alterna el alta/baja usando siempre
   los métodos de boundary (Type 'B'), nunca los de métrica. */
.boundary-card .boundary-icon {  }
.boundary-row.is-selected .indicator-name { color: var(--mp-selection-strong); }
.boundary-row .selcheck { margin-right: 4px; }

.add-all-bar { padding: 8px 14px; border-top: 1px solid #eee; background: #fafafa; flex: 0 0 auto; }

/* Separadores / encabezados de sección (colapsables) */
        .source-header {
                font-size: 13.5px;
                color: #707070;
                text-transform: uppercase;
                letter-spacing: 0.5px;
                display: flex;
                align-items: center;
                gap: 8px;
                transition: background 0.15s;
                padding-left: 20px;
                padding-right: 15px;
                border-radius: 20px;
                padding-top: 12px;
                padding-bottom: 12px;
        }
.source-header:first-child { margin-top: 0; }
@media (hover: hover) {
  .source-header.hand:hover { background: #f5f5f5; color: #777; }
}
.source-header-text { flex: 1; }
.source-header-count { font-weight: 400; text-transform: none; letter-spacing: 0; font-size: 12px; }
.source-header-caret { width: 14px; text-align: center; font-size: 13px; }
.source-header-addall {
  color: var(--mp-selection-strong);
  cursor: pointer;
  font-size: 13px;
  padding: 2px 4px;
  border-radius: 4px;
}
.source-header-addall:hover { background: var(--mp-selected); }

/* Elemento activo por teclado (KeyboardAwareList) */
.category-card[data-kbd-active] {
  border-color: var(--mp-selection); box-shadow: 0 4px 12px rgba(33, 150, 243, 0.15);
}
.search-more[data-kbd-active] { background: var(--mp-selected); }

.indicator-content { display: flex; align-items: center; gap: 12px; flex: 1; min-width: 0; }

.indicator-info { flex: 1; min-width: 0; }
.indicator-name { font-size: 14px; font-weight: 500; color: #333; margin-bottom: 2px; line-height: 1.3; }
.indicator-name mark {
  background: #fff3a8;
  color: #5a4700;
  padding: 0 2px;
  border-radius: 2px;
  font-weight: 600;
}
.indicator-name mark strong { font-weight: inherit; }
.indicator-meta { font-size: 12px; color: #999; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

/* Snippet de match por keyword: "... villas ... 2022, 2023". Se renderiza con
   v-html porque contiene la palabra matcheada envuelta en <mark>; el subtítulo
   y el resto de la frase llegan ya escapados desde SearchResultRows. */
.indicator-meta--snippet { color: #707070; }
.indicator-meta--snippet mark {
  background: #fff3a8;
  color: #5a4700;
  padding: 0 2px;
  border-radius: 2px;
  font-weight: 600;
}
.indicator-meta--snippet mark strong { font-weight: inherit; }
.indicator-actions { display: flex; gap: 6px; margin-left: 8px; }

/* Checkbox */
.selcheck {
  flex-shrink: 0; width: 18px; height: 18px;
  border: 2px solid #bdbdbd; border-radius: 4px;
  display: flex; align-items: center; justify-content: center;
  font-size: 10px; color: white; transition: all 0.15s; margin-right: 4px;
}
.selcheck.checked { background: var(--mp-selection); border-color: var(--mp-selection); }
.selcheck.partial { background: var(--mp-selection); border-color: var(--mp-selection); }
.indicator-item.is-selected .selcheck:not(.checked) { border-color: var(--mp-selection); }


.no-results { text-align: center; color: #999; padding: 40px 16px; font-style: italic; font-size: 15px; }
.no-results-broaden { margin-top: 12px; font-style: normal; }
.no-results-link { color: var(--mp-selection); font-size: 14px; cursor: pointer; text-decoration: underline; }
.no-results-link:hover { color: var(--mp-selection-strong); }
.search-more { text-align: center; color: var(--mp-selection-strong); padding: 12px 16px; font-size: 13px; cursor: pointer; border-top: 1px solid #eee; }
@media (hover: hover) {
  .search-more:hover { background: #f5f9ff; }
}

/* Sugerencias */
.suggestions-zone {
  border-top: 1px solid #e9ecef; background: #f8f9fa;
  flex-shrink: 0; transition: all 0.3s ease; max-height: 110px;
  display: flex; flex-direction: column;
}
.suggestions-zone.expanded { max-height: 230px; }
.suggestion-header {
  padding: 10px 24px; display: flex; justify-content: space-between; align-items: center; border-bottom: 1px solid #e0e0e0;
}
.more-link { color: var(--mp-selection); font-size: 13px; font-weight: 500; transition: color 0.2s; }
.more-link:hover { color: var(--mp-selection-strong); text-decoration: underline; }
.suggestions-content { flex: 1; overflow-y: hidden; padding: 8px 24px 12px 24px; max-height: 150px; }
.suggestions-content.expanded { overflow-y: auto; max-height: 245px; }
.suggestions-content.thinScroll::-webkit-scrollbar { width: 6px; }
.suggestions-content.thinScroll::-webkit-scrollbar-track { background: #f1f1f1; }
.suggestions-content.thinScroll::-webkit-scrollbar-thumb { background: #ccc; border-radius: 3px; }
.suggestion-item { padding: 8px 12px; border-radius: 6px; margin-bottom: 4px; }

/* Tooltip */
.preview-tooltip {
  position: fixed; background: #333; color: white;
  border-radius: 8px; padding: 12px; width: 420px;
  z-index: 1060; box-shadow: 0 4px 10px rgba(60,64,67,.28); pointer-events: auto;
}
.preview-header {
  display: flex; gap: 12px; align-items: center;
  border-bottom: 1px solid #555; padding-bottom: 10px; margin-bottom: 12px;
}
.preview-title { font-size: 13px; text-transform: uppercase; line-height: 1.3; }
.preview-section { margin-bottom: 12px; }
.preview-section:last-child { margin-bottom: 0; }
.preview-label { font-size: 11px; text-transform: uppercase; color: #aaa; margin-bottom: 4px; letter-spacing: 0.5px; }
.preview-value { font-size: 14px; color: #e9e9e9; line-height: 1.4; }
.variablesSingle { padding-left: 0; list-style: none; }
.variables { padding-left: 20px; }
.year-tags { display: flex; flex-wrap: wrap; gap: 6px; margin-top: 6px; }

/* Fade */
.fade-enter-active, .fade-leave-active { transition: opacity 0.2s; }
.fade-enter, .fade-leave-to { opacity: 0; }

/* Utilidades */
.hand { cursor: pointer; }
.sourceInfo { color: #999; }

@media (prefers-reduced-motion: reduce) {
  .category-card, .indicator-item, .selcheck { transition: none; }
  .category-card:hover { transform: none; }
}

        @media (max-width: 768px) {
                .indicator-selector-wrapper {
                        left: 0;
                        width: 90%;
                        max-width: 100%;
                        max-height: 80% !important;
                        border-top-right-radius: 12px;
                        border-bottom-right-radius: 12px;
                        border-bottom-left-radius: 0px;
                        border-top-left-radius: 0px;
                }
                .floating-panel {
                        border-left: 0px;
                }

  .preview-tooltip {
    left: 50% !important; top: 50% !important; transform: translate(-50%, -50%);
    width: calc(100% - 40px); max-width: 320px;
  }
}
</style>
