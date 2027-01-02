<template>
  <div class="map-style-selector-wrapper exp-hiddable-block" :class="{ 'shifted-right': sidebarPosition === 'bottom' }">
    <!-- Botón compacto para mostrar tipo de mapa al que se podría ir -->
    <button
      class="map-style-btn"
      :class="{ 'expanded': isExpanded }"
      @click="handleClick"
      @mouseenter="handleMouseEnter"
      @mouseleave="handleMouseLeave"

            :title="'Cambiar a ' + nextMapStyle.name.toLowerCase()"
      :aria-label="'Cambiar a ' + nextMapStyle.name.toLowerCase()"
    >
      <div class="map-style-icon preview-default" :style="{ backgroundImage: 'url(' + nextMapStyle.asset + ')' }"></div>
    </button>

    <!-- Panel expandido con opciones -->
    <transition name="basemap-panel">
      <div
        v-if="isExpanded" v-on-clickaway="closePanel"
        class="map-options-panel mp-surface"
        @mouseenter="keepPanelOpen = true"
        @mouseleave="handlePanelLeave"
        v-touch:swipe.bottom="closePanel"
      >


        <!-- Sección de capas adicionales -->
        <div class="panel-section">
          <mp-close-button @click="closePanel" title="Cerrar" class="rightButton" />
          <div class="section-title" style="margin-bottom: 4px;">Detalles del mapa</div>
          <div class="map-layers-list">
            <div v-for="layer in toolbarStates.basemapLayers"
                 :key="layer.Id"
                 class="mp-list-row layer-item hand" :class="{ 'layer-separator': layer.Separator }"
                 @click="toggleLayer(layer)">
              <div class="layer-info">
                <i :class="iconOf(layer)" class="layer-icon"></i>
                <span class="layer-name">{{ layer.Caption }}</span>
              </div>
              <div class="layer-actions">
                <button v-if="layer.Metadata" type="button" class="mp-btn mp-btn--icon layer-metadata"
                        :title="sourceTitle(layer)" :aria-label="sourceTitle(layer)"
                        @click.stop="showMetadata(layer)"><i class="fas fa-link"></i></button>
                <div class="layer-toggle">
                  <div class="toggle-switch" :class="{ 'active': isVisible(layer) }">
                    <div class="toggle-slider"></div>
                  </div>
                </div>
              </div>
            </div>
          </div>
        </div>

 <!-- Separador -->
 <div class="panel-divider"></div>
         <!-- Sección de tipos de mapa -->
 <div class="panel-section">
   <div class="section-title">Tipo de mapa</div>
   <div class="map-types-grid">
     <div
       v-for="style in mapStyles"
       :key="style.id"
       class="map-type-card hand"


     :class="{ 'active': currentMapStyle.id === style.id }"
       @click="mapStyleSelected(style)"
     >
       <div class="map-type-preview preview-default" :style="{ backgroundImage: 'url(' + style.asset + ')' }"></div>
       <div class="map-type-name">{{ style.name }}</div>
     </div>
   </div>
 </div>

      </div>
    </transition>
  </div>
</template>

<script>

	import { mixin as clickaway } from 'vue-clickaway';

  import BasemapLayerSet from '@/map/classes/BasemapLayerSet';
  import defaultMapType from '@/common/assets/maps/default.png';
  import streetsMapType from '@/common/assets/maps/streets.png';
  import satelliteMapType from '@/common/assets/maps/satellite.png';
  import EscapeCloseHandler from '@/map/classes/EscapeCloseHandler';

  export default {
    name: 'mpBasemapButton',
		mixins: [clickaway],
    // 'top' | 'middle' | 'bottom'. En 'bottom', el botón y su panel se corren
    // a la derecha (ver .shifted-right): el panel lateral (sideToolbar.vue)
    // usa esa misma esquina por defecto.
    props: ['toolbarStates', 'readonly', 'sidebarPosition'],
    data() {
      return {
        isExpanded: false,
        keepPanelOpen: false,
        hoverTimeout: null,
        currentMapStyleId: 'default',
        mapStyles: [
          {
            id: 'default',
            name: 'Simple',
            class: 'preview-default',
            asset: defaultMapType
          },
          {
            id: 'satellite',
            name: 'Satélite',
            class: 'preview-satellite',
            asset: satelliteMapType
          },
          {
            id: 'streets',
            name: 'Calles',
            class: 'preview-streets',
            asset: streetsMapType
          },
          {
            id: 'blank',
            name: 'Blanco',
            class: 'preview-blank',
            asset: ''
          }
        ]
      };
    },
    mounted() {
			this.escapeHandler = new EscapeCloseHandler(this.closePanel, { useHistory: this.$isMobile() });
      if (this.isExpanded) {
        this.escapeHandler.Open();
      }
    },
    beforeDestroy() {
      if (this.hoverTimeout) {
        clearTimeout(this.hoverTimeout);
      }
      this.escapeHandler.Close();
    },
    computed: {
      currentMapStyle() {
        return this.mapStyles.find(s => s.id === this.currentMapStyleId);
      },
      nextMapStyle() {
        var next = '';
        switch (this.currentMapStyleId) {
          case 'default':
					case 'streets':
            next = 'satellite';
            break;
          case 'satellite':
					case 'blank':
            next = 'default';
            break;
        }
        return this.mapStyles.find(s => s.id === next);
			}
    },
    methods: {
      handleClick() {
        if (this.readonly) {
          return;
        }
				if (this.$isMobile()) {
          // En dispositivos táctiles, toggle del panel
          this.isExpanded = !this.isExpanded;
          if (this.isExpanded) {
            this.expandit();
          }
        } else {
          // En desktop, cambiar al siguiente tipo de mapa sin abrir panel
					this.mapStyleSelected(this.nextMapStyle);
        }
      },
      handleMouseEnter() {
        if (this.readonly) {
          return;
        }
				if (!this.$isMobile()) {
          // En desktop, expandir panel con hover
          if (this.hoverTimeout) {
            clearTimeout(this.hoverTimeout);
          }
          this.hoverTimeout = setTimeout(() => {
            this.isExpanded = true;
            this.expandit();
          }, 200);
        }
      },
      expandit() {
        // Las capas ya son reactivas (toolbarStates.basemapLayers): nada que sincronizar.
      },
      // Etiquetas se rige por el estado general del mapa; el resto, por su propia visibilidad.
      isVisible(layer) {
        if (layer.Type === BasemapLayerSet.TYPE_LABELS) {
          return this.toolbarStates.showLabels;
        }
        return layer.Visible;
      },
      iconOf(layer) {
        if (layer.Icon) {
          return layer.Icon;
        }
        return 'fas fa-layer-group';
      },
      sourceTitle(layer) {
        return 'Fuente de ' + layer.Caption;
      },
      showMetadata(layer) {
        window.Popups.BasemapMetadata.show(layer);
      },
      closePanel() {
        this.isExpanded = false;
      },
      handleMouseLeave() {
        if (this.readonly) {
          return;
        }
				if (!this.$isMobile()) {
          if (this.hoverTimeout) {
            clearTimeout(this.hoverTimeout);
          }
          this.hoverTimeout = setTimeout(() => {
            if (!this.keepPanelOpen) {
              this.isExpanded = false;
            }
          }, 300);
        }
      },
      handlePanelLeave() {
        this.keepPanelOpen = false;
				if (!this.$isMobile()) {
          this.hoverTimeout = setTimeout(() => {
            this.isExpanded = false;
          }, 300);
        }
      },
      selectMapStyleById(styleId) {
        this.currentMapStyleId = styleId;
      },
      mapStyleSelected(style) {
        this.currentMapStyleId = style.id;
        this.$emit('styleChanged', style.id);
			  setTimeout(() => {
          this.isExpanded = false;
          this.keepPanelOpen = false;
        }, 150);
      },
      toggleLayer(layer) {
        if (layer.Type === BasemapLayerSet.TYPE_LABELS) {
          window.SegMap.ToggleShowLabels();
        } else if (layer.Type === BasemapLayerSet.TYPE_RASTER) {
          window.SegMap.ToggleBasemapRaster(layer);
        } else {
          window.SegMap.ToggleBasemapMetric(layer);
        }
        this.$emit('layerToggled', {
          layerId: layer.Id,
          Visible: this.isVisible(layer)
        });
      }
    },
    watch: {
      isExpanded(value) {
        if (value) {
          this.escapeHandler.Open();
        } else {
          this.escapeHandler.Close();
        }
      }
    }
};
</script>

<style scoped>
/* Reset básico */
* {
  box-sizing: border-box;
}

	.map-style-btn {
		position: absolute;
		left: 20px;
		bottom: 20px;
		width: 64px;
		height: 64px;
		margin-left: 1px;
		border-radius: 8px;
		background: #ffffffc0;
		border: 1px solid rgb(165 164 164 / 50%);
    color: #333;
		cursor: pointer;
		z-index: 890;
		transition: all 0.2s;
		display: flex;
		align-items: center;
		justify-content: center;
		padding: 2px;
	}

.map-style-btn:hover {
  background: #f8f9fa;
  border-color: #e9e9e9;
  box-shadow: rgba(0, 0, 0, 0.25) 0px 2px 4px;
}

.map-style-btn.expanded {
  background: #f8f9fa;
  border-color: #999;
}

	.map-style-icon {
		width: 100%;
		height: 100%;
		border-radius: 6px;
		border: 1px solid #ddd;
		flex-shrink: 0;
	}

.rightButton {
	position: absolute;
	right: 10px;
	top: 6px;
}

/* Panel de opciones */
	.map-options-panel {
		position: absolute;
		bottom: -6px;
		left: 100px; /* Al lado del botón */
		width: 320px;
		box-shadow:none;
    background: white;
		border-radius: 12px;
		border: 1px solid rgb(165 164 164 / 50%);
		z-index: 1040;
		overflow: hidden;
	}

/* Con el panel lateral (sideToolbar.vue) abajo a la izquierda, este botón y
   su panel se corren a la derecha para no superponerse: ambos ocupan esa
   misma esquina por defecto. */
.map-style-selector-wrapper.shifted-right .map-style-btn {
  left: 95px;
}

.map-style-selector-wrapper.shifted-right .map-options-panel {
  left: 175px;
}

/* Secciones del panel */
.panel-section {
  padding: 12px;
}

.panel-divider {
  height: 1px;
  background: #e9ecef;
  margin: 0;
}

/* Grid de tipos de mapa */
.map-types-grid {
  display: grid;
  grid-template-columns: repeat(4, 1fr);
  gap: 4px;
}

	.map-type-card {
		background: white;
		/* border: 2px solid #ddd;*/
		border-radius: 4px;
		padding: 8px;
		justify-items: center;
    text-align: center;
		transition: all 0.2s;
	}

.layer-separator {
	border-bottom: 1px solid #cdcdcd;
	border-radius: 0px;
}

.layer-actions {
  display: flex;
  align-items: center;
  gap: 10px;
  flex-shrink: 0;
}

/* Metadatos: a la izquierda del interruptor, visible al pasar el cursor sobre
   la fila; en pantallas táctiles no hay hover, así que queda siempre visible. */
.layer-metadata {
  width: 22px;
  height: 22px;
  min-height: 0;
  min-width: 0;
  padding: 0;
  margin: 0;
  line-height: 22px;
  font-size: 14px;
  background: transparent;
  border: 0;
  color: #666;
  cursor: pointer;
  opacity: 0;
  transition: opacity 0.15s;
}

.layer-metadata:hover {
  color: #4a90e2;
}

.layer-item:hover .layer-metadata,
.layer-metadata:focus {
  opacity: 1;
}

@media (hover: none), (max-width: 768px) {
  .layer-metadata {
    opacity: 1;
  }
}

.map-type-card:hover {
  border-color: #999;
  background: #f1f1f1;
}

	.map-type-card.active {
		border-color: #4a90e2;
		background: #e9e9e9;
	}

.map-type-preview {
  width: 55px;
  height: 55px;
  border-radius: 6px;
  margin-bottom: 6px;
  border: 1px solid #e9ecef;
}

/* Estilos de preview para cada tipo de mapa */
	.preview-default {
		background: white;
		background-size: contain;
		background-origin: border-box;
    border: 1px solid #ddd !important;
	}

.map-type-name {
  font-size: 13px;
  font-weight: 500;
  color: #333;
}

/* Lista de capas */
	.map-layers-list {
		display: flex;
		flex-direction: column;
		gap: 2px;
		margin-top: 2px;
	}

.layer-item {
  justify-content: space-between;
  padding: 8px 6px;
  border-radius: 4px;
}

.layer-info {
  display: flex;
  align-items: center;
  gap: 10px;
  flex: 1;
}

.layer-icon {
  width: 16px;
  text-align: center;
  color: #666;
  font-size: 14px;
}

.layer-name {
  font-size: 14px;
  color: #333;
  font-weight: 500;
}

/* Toggle switch */
.layer-toggle {
  flex-shrink: 0;
}

.toggle-switch {
  width: 38px;
  height: 20px;
  background: #ccc;
  border-radius: 10px;
  position: relative;
  transition: background-color 0.2s;
  cursor: pointer;
}

.toggle-switch.active {
  background: #4a90e2;
}

.toggle-slider {
  width: 16px;
  height: 16px;
  background: white;
  border-radius: 50%;
  position: absolute;
  top: 2px;
  left: 2px;
  transition: transform 0.2s;
  box-shadow: rgba(0, 0, 0, 0.2) 0px 1px 3px;
}

.toggle-switch.active .toggle-slider {
  transform: translateX(18px);
}

/* Animaciones */
.basemap-panel-enter-active, .basemap-panel-leave-active {
  transition: opacity 0.2s, transform 0.2s;
}

.basemap-panel-enter, .basemap-panel-leave-to {
  opacity: 0;
  transform: translateY(-5px);
}

/* Utilidades */
.hand {
  cursor: pointer;
}

/* Media queries para responsive */
@media (max-width: 768px) {
 /* .map-style-btn {
    left: auto;
    right: 20px;
    top: 20px;
    width: 48px;
    height: 48px;
  }*/

	.map-style-btn {
		width: 48px;
		height: 48px;
	}


	.map-options-panel {
		position: absolute;
		top: auto;
		left: 0;
		right: 0;
		bottom: 0;
		width: 100%;
		border-radius: 12px 12px 0 0;
		margin-bottom: 0px;
	}

  /* Se desliza con la misma duración que los demás paneles y sin desvanecerse, para que se vea hacia dónde se va. */
  .basemap-panel-enter-active, .basemap-panel-leave-active {
    transition: transform 0.35s cubic-bezier(0.4, 0, 0.2, 1);
  }

  .basemap-panel-enter, .basemap-panel-leave-to {
    opacity: 1;
    transform: translateY(100%);
  }

  .map-types-grid {
    grid-template-columns: repeat(4, 1fr);
  }

  .map-type-preview {
    height: 50px;
  }

  .map-type-name {
    font-size: 12px;
  }
}

/* Para pantallas muy pequeñas */
@media (max-width: 480px) {
  .map-style-btn {
    width: 50px;
    height: 50px;
  }

  .map-style-icon {
    width: 48px;
    height: 48px;
  }
}
</style>
