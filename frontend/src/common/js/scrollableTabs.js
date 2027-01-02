// Directiva «v-scrollable-tabs», para md-tabs: las solapas que no entran se alcanzan arrastrando la franja
// o con flechas a los costados, sin barra de desplazamiento. La solapa activa queda a la vista.
const EDGE_TOLERANCE_PIXELS = 1;
const ARROW_STEP = 0.7;

/** De qué lados quedaron solapas fuera de la vista. */
export function hiddenSides(rail) {
	return {
		before: rail.scrollLeft > EDGE_TOLERANCE_PIXELS,
		after: rail.scrollLeft + rail.clientWidth < rail.scrollWidth - EDGE_TOLERANCE_PIXELS
	};
}

/** El desplazamiento que deja a la vista la solapa, con lugar para la flecha del costado. */
export function scrollToShow(rail, tab, arrowWidth) {
	const limit = Math.max(rail.scrollWidth - rail.clientWidth, 0);
	const right = tab.left + tab.width;
	if (right + arrowWidth > rail.scrollLeft + rail.clientWidth) {
		return Math.min(right + arrowWidth - rail.clientWidth, limit);
	}
	if (tab.left - arrowWidth < rail.scrollLeft) {
		return Math.max(tab.left - arrowWidth, 0);
	}
	return rail.scrollLeft;
}

function createArrow(className, label, icon) {
	const button = document.createElement('button');
	button.type = 'button';
	button.className = 'scrollable-tabs-arrow ' + className;
	button.setAttribute('aria-label', label);
	button.textContent = icon;
	return button;
}

class ScrollableTabs {
	constructor(root) {
		this.root = root;
		this.rail = root.querySelector('.md-tabs-navigation');
		this.before = createArrow('scrollable-tabs-before', 'Solapas anteriores', '‹');
		this.after = createArrow('scrollable-tabs-after', 'Solapas siguientes', '›');
		this.before.addEventListener('click', () => this.move(-1));
		this.after.addEventListener('click', () => this.move(1));
		// Atributos y no clases: Vue reescribe las clases de md-tabs cada vez que lo vuelve a dibujar.
		root.setAttribute('data-scrollable-tabs', '');
		root.append(this.before, this.after);
		this.onScroll = () => this.update();
		this.rail.addEventListener('scroll', this.onScroll, { passive: true });
		this.sizeObserver = new ResizeObserver(() => this.showActive());
		this.sizeObserver.observe(this.rail);
		// Vue Material marca la solapa activa cambiando su clase.
		this.activeObserver = new MutationObserver(() => this.showActive());
		this.activeObserver.observe(this.rail, { subtree: true, childList: true, attributes: true, attributeFilter: ['class'] });
		this.showActive();
	}

	move(direction) {
		this.rail.scrollBy({ left: direction * this.rail.clientWidth * ARROW_STEP, behavior: 'smooth' });
	}

	update() {
		const sides = hiddenSides(this.rail);
		this.before.hidden = !sides.before;
		this.after.hidden = !sides.after;
		this.root.toggleAttribute('data-more-before', sides.before);
		this.root.toggleAttribute('data-more-after', sides.after);
	}

	showActive() {
		const active = this.rail.querySelector('.md-button.md-active');
		// Mientras se pasa el dedo o el puntero, Vue Material también cambia clases: solo se desplaza al cambiar la activa o los anchos.
		const extent = this.rail.clientWidth + '/' + this.rail.scrollWidth;
		if (active && (active !== this.lastActive || extent !== this.lastExtent)) {
			this.lastActive = active;
			this.lastExtent = extent;
			this.rail.scrollLeft = scrollToShow(this.rail, { left: active.offsetLeft, width: active.offsetWidth }, this.before.offsetWidth);
		}
		this.update();
	}

	destroy() {
		this.sizeObserver.disconnect();
		this.activeObserver.disconnect();
		this.rail.removeEventListener('scroll', this.onScroll);
	}
}

const instances = new WeakMap();

export default {
	inserted(element) {
		instances.set(element, new ScrollableTabs(element));
	},
	unbind(element) {
		if (instances.has(element)) {
			instances.get(element).destroy();
			instances.delete(element);
		}
	}
};
