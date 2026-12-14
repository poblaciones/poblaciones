<template>
	<v-popover popoverClass="tooltipInPopup tooltipNoBorder colorTooltip"
						 style=" display: inline-block;" :style="(child ? 'width: 100%;': (floatRight ? ' float: right;' : ''))"
						 popoverArrowClass="noArrow" :placement="popoverPlacement" :open="showDropDown"
						 :disabled="false" @hide="dropDownClosed" @show="dropDownOpened" @apply-show="adjustMenuToViewport"
						 popoverInnerClass="tooltipNoBorder">

		<li v-if="child" style="position: relative"
				:class="(currentItem.separator ? 'mp-menu__item--divided' : '')" >

			<a v-if="!currentItem.separator" :style="' width: 100%; display: inline-block; padding-right: 28px; padding-left: '+ (15 + (currentItem.level ? currentItem.level : 0) * 14) +'px' ">
				{{ currentItem.label }}
				<i style="position: absolute; right: 10px; top: 14px; font-size: 12px" :class="icon" />
			</a>
		</li>
		<button v-else type="button" id="filterDropId" :title="tooltip" :aria-label="triggerAriaLabel" aria-haspopup="true"
						:class="triggerClass" :style="triggerStyle">
			<slot name="trigger">{{ label }}</slot>
			<i :class="icon" class="triggerIcon" />
		</button>

		<div slot="popover">
			<ul ref="menu" class="mp-menu dropFilter" :class="menuClass" :style="menuStyle" aria-labelledby="filterDropId">
				<template v-for="(item, index) in items">
					<li v-if="!item.items" style="position: relative" :class="(item.separator ? 'mp-menu__item--divided' : '') + ' ' + (item.liClass ? item.liClass : '')" :key="index">
						<a v-if="!item.items && !item.separator" :href="item.href" :target="item.target" :title="item.title"
							 :style="'padding-right: ' + (item.toggle === undefined ? 28 : 62) + 'px; padding-left: '+ (15 + (item.level ? item.level : 0) * 14) +'px' "
							 @click="itemClicked(item, $event)" :class="(item.aClass ? item.aClass : '')">
							{{ item.label }}
							<label v-if="item.toggle !== undefined" class="mp-switch mp-menu__switch" @click.stop>
								<input type="checkbox" :checked="item.toggle" :aria-label="'Mostrar también ' + item.label"
											 @change="itemToggled(item, $event)" />
								<span class="mp-switch-track"><span class="mp-switch-thumb"></span></span>
							</label>

							<i v-if="item.icon && item.icon != 'X'"
								 style="position: absolute;"
								 :class="item.icon" class="mp-menu__icon" />

							<X-Icon v-if="item.icon == 'X'" :class="item.icon" class="mp-menu__icon--x"  />
						</a>

					</li>
					<mp-dropdown-menu v-else :items="item.items" :child="true" :key="index" :level="item.level" :separator="item.separator"
									:label="item.label" icon="fas fa-chevron-right" @itemClick="itemClicked" />
				</template>
				<li v-if="$slots.footer" class="mp-menu__footer">
					<slot name="footer"></slot>
				</li>
			</ul>
		</div>
	</v-popover>
</template>

<script>

	// https://materialdesignicons.com/cdn/1.9.32/
	import XIcon from '@/common/assets/xicon.svg';


	const VIEWPORT_MARGIN_PX = 8;

	export default {
		name: 'dropdown',
		props: {
			floatRight: { type: Boolean, default: true },
			// Los rótulos largos se parten en líneas, en un menú de hasta 340 px de ancho, en lugar de ensanchar el menú.
			wrapItems: { type: Boolean, default: false },
			// Borde del disparador con el que se alinea el menú: 'end' (derecho) o 'start' (izquierdo).
			// Si no entra en la pantalla, se usa el otro.
			align: { type: String, default: 'end' },
			// 'ghost' (glifo suave de cabecera), 'icon' (circular de 32 px), 'float' (40 px sobre el mapa) o 'pill' (texto con fondo al pasar el mouse)
			variant: { type: String, default: 'ghost' },
			items: { type: Array, default: function () { return []; } },
			icon: { type: String, default: '' },
			level: { type: Number, default: 0 },
			tooltip: { type: String, default: '' },
			separator: { type: Boolean, default: false },
			label: { type: String, default: '' },
			child: { type: Boolean, default: false },
			// Marca el disparador como activo (p. ej. con una herramienta de dibujo elegida).
			selected: { type: Boolean, default: false },
			// Estilo inline del disparador. Va por prop y no por clase porque
			// el CSS scoped del padre no alcanza a los hijos de este componente.
			triggerStyle: { type: String, default: '' },
		},
		components: {
			XIcon
		},
		data() {
			return {
				showDropDown: false,
				isDropDownOpen: false,
				menuShiftX: 0,
				flippedAlign: null,
			};
		},
		methods: {
			dropDownOpened() {
				this.showDropDown = true;
				this.isDropDownOpen = true;
				this.$emit('dropDownOpened');
			},
			dropDownClosed() {
				this.showDropDown = false;
				this.isDropDownOpen = false;
			},
			itemClicked(item, event) {
				// Un ítem con interruptor se comporta como su interruptor y deja el menú abierto.
				if (item.toggle !== undefined) {
					this.$emit('itemToggle', item, event);
					return;
				}
				this.dropDownClosed();
				// Con href, ctrl/cmd/shift + clic los resuelve el navegador (pestaña o ventana nueva)
				if (item.href && this.isModifiedClick(event)) {
					return;
				}
				// pasa el click
				this.$emit('itemClick', item, event);
			},
			// Un ítem con `toggle` (booleano) lleva un interruptor: al cambiarlo avisa y deja el menú abierto.
			itemToggled(item, event) {
				this.$emit('itemToggle', item, event);
			},
			isModifiedClick(event) {
				return event.ctrlKey || event.metaKey || event.shiftKey;
			},
			adjustMenuToViewport() {
				this.menuShiftX = 0;
				this.flippedAlign = null;
				this.measureMenuAfterPositioning();
			},
			// Popper posiciona el popover en el primer frame; recién en el segundo la medición es válida.
			measureMenuAfterPositioning() {
				requestAnimationFrame(() => {
					requestAnimationFrame(() => {
						this.shiftMenuInsideViewport();
					});
				});
			},
			// Popper no ve el menú (es absolute dentro del popover), por eso no lo acota al viewport.
			// Primero se prueba con el otro borde del disparador; si tampoco entra, se desplaza.
			shiftMenuInsideViewport() {
				var rect = this.$refs.menu.getBoundingClientRect();
				var maxRight = window.innerWidth - VIEWPORT_MARGIN_PX;
				if (!this.child && this.flippedAlign === null) {
					if (this.align === 'end' && rect.left < VIEWPORT_MARGIN_PX) {
						this.flippedAlign = 'start';
						this.measureMenuAfterPositioning();
						return;
					}
					if (this.align === 'start' && rect.right > maxRight) {
						this.flippedAlign = 'end';
						this.measureMenuAfterPositioning();
						return;
					}
				}
				if (rect.left < VIEWPORT_MARGIN_PX) {
					this.menuShiftX = VIEWPORT_MARGIN_PX - rect.left;
				} else if (rect.right > maxRight) {
					this.menuShiftX = maxRight - rect.right;
				}
			}
		},
			computed: {
				Use() {
					return window.Use;
				},
				triggerClass() {
					if (this.variant === 'float') {
						if (this.selected) {
							return 'mp-btn mp-btn--float is-selected';
						}
						return 'mp-btn mp-btn--float';
					}
					if (this.variant === 'icon') {
						return 'mp-icon-btn triggerSpaced';
					}
					if (this.variant === 'pill') {
						return 'mp-btn mp-btn--soft';
					}
					if (this.label || this.$slots.trigger) {
						return 'mp-icon-btn mp-icon-btn--sm mp-icon-btn--label';
					}
					return 'mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost';
				},
				triggerAriaLabel() {
					if (this.label) {
						return null;
					}
					if (this.tooltip) {
						return this.tooltip;
					}
					return null;
				},
				currentItem() {
					return { label: this.label, level: this.level, key: this.key, separator: this.separator };
				},
				effectiveAlign() {
					if (this.flippedAlign !== null) {
						return this.flippedAlign;
					}
					return this.align;
				},
				popoverPlacement() {
					if (this.child) {
						return 'bottom';
					}
					return 'bottom-' + this.effectiveAlign;
				},
				menuClass() {
					return { 'mp-menu--start': !this.child && this.effectiveAlign === 'start', 'mp-menu--wrap': this.wrapItems };
				},
				menuStyle() {
					var offsetX = '0px';
					if (this.child) {
						offsetX = '20px';
					}
					return { '--menu-offset-x': offsetX, '--menu-shift-x': this.menuShiftX + 'px' };
				}
		},
	};
</script>

<style scoped>
	.vellipsis:after {
		content: '\2807';
		font-size: .8em;
	}

	.dropFilter {
		margin-top: 0px;
		transform: translate(calc(var(--menu-offset-x, 0px) + var(--menu-shift-x, 0px)), 4px);
		cursor: pointer;
		overflow: hidden;
	}

	.triggerIcon {
		font-size: 14px;
	}

	.mp-btn--float .triggerIcon {
		font-size: inherit;
	}

	.mp-btn--soft .triggerIcon {
		margin-left: .255em;
	}

	.triggerSpaced {
		margin: 0 2px 0 1px;
	}


	.trigger > li > a {
		color: #66615b;
		font-size: 16px;
		padding: 8px 15px;
		-webkit-transition: none;
		-moz-transition: none;
		-o-transition: none;
		-ms-transition: none;
		transition: none;

	}

		.trigger > li > a img {
			margin-top: -3px;
		}

		.trigger > li > a:focus {
			outline: 0 !important;
		}

	.trigger > li > a:hover,
	.trigger > li > a:focus {
		background-color: #66615B;
		color: rgba(255, 255, 255, 0.7);
		opacity: 1;
		text-decoration: none;
	}
</style>
