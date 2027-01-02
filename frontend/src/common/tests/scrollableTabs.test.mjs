import { describe, it, expect } from './_harness.mjs';
import { hiddenSides, scrollToShow } from '@/common/js/scrollableTabs';

const ARROW = 30;

describe('Solapas desplazables');

it('indican de qué lados quedaron solapas sin ver', () => {
	expect(hiddenSides({ scrollLeft: 0, clientWidth: 300, scrollWidth: 300 })).toEqual({ before: false, after: false });
	expect(hiddenSides({ scrollLeft: 0, clientWidth: 300, scrollWidth: 500 })).toEqual({ before: false, after: true });
	expect(hiddenSides({ scrollLeft: 200, clientWidth: 300, scrollWidth: 500 })).toEqual({ before: true, after: false });
});

it('la solapa activa queda a la vista sin que la tape la flecha', () => {
	const rail = { scrollLeft: 100, clientWidth: 300, scrollWidth: 800 };
	expect(scrollToShow(rail, { left: 200, width: 80 }, ARROW)).toBe(100);
	expect(scrollToShow(rail, { left: 380, width: 80 }, ARROW)).toBe(190);
	expect(scrollToShow(rail, { left: 720, width: 80 }, ARROW)).toBe(500);
	expect(scrollToShow(rail, { left: 110, width: 80 }, ARROW)).toBe(80);
	expect(scrollToShow(rail, { left: 0, width: 80 }, ARROW)).toBe(0);
});
