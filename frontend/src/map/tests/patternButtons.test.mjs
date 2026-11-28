import { describe, it, expect } from './_harness.mjs';
import { mountLite } from './fixtures.mjs';
import PatternButtons from '@/map/components/controls/patternButtons.vue';

// Componente compartido entre metricCustomize.vue y boundaryCustomize.vue.

const patterns = [
	{ Key: 0, Caption: 'Pleno' },
	{ Key: 1, Caption: 'Contorno' },
	{ Key: 7, Caption: 'Diagonal' },
	{ Key: 11, Caption: 'Puntos' },
];

function mount(customPattern, defaultPattern) {
	return mountLite(PatternButtons, { props: { patterns: patterns, customPattern: customPattern, defaultPattern: defaultPattern } });
}

describe('patternButtons: filas (cuatro en la primera y salto de línea en las marcadas con LineBreak)');

it('con 4 patrones, todos caen en la primera fila', () => {
	const rows = mount('', 1).rows();
	expect(rows).toHaveLength(1);
	expect(rows[0]).toHaveLength(4);
});

it('a partir de la quinta trama empieza la segunda fila', () => {
	const many = patterns.concat([{ Key: 8, Caption: 'Horizontal' }, { Key: 10, Caption: 'Vertical' }]);
	const rows = mountLite(PatternButtons, { props: { patterns: many, customPattern: '', defaultPattern: 0 } }).rows();
	expect(rows.map(row => row.length)).toEqual([4, 2]);
});

it('la trama con LineBreak abre una fila nueva, también justo después de la primera', () => {
	const marked = patterns.concat([{ Key: 8, Caption: 'Horizontal' }, { Key: 2, Caption: 'Semáforo', LineBreak: true }, { Key: 13, Caption: 'Densidad' }]);
	const rows = mountLite(PatternButtons, { props: { patterns: marked, customPattern: '', defaultPattern: 0 } }).rows();
	expect(rows.map(row => row.map(p => p.Caption))).toEqual([
		['Pleno', 'Contorno', 'Diagonal', 'Puntos'], ['Horizontal'], ['Semáforo', 'Densidad']]);
	const justAfter = patterns.concat([{ Key: 2, Caption: 'Semáforo', LineBreak: true }]);
	const rowsAfter = mountLite(PatternButtons, { props: { patterns: justAfter, customPattern: '', defaultPattern: 0 } }).rows();
	expect(rowsAfter.map(row => row.length)).toEqual([4, 1]);
});

describe('patternButtons: activo (customPattern manda; si está vacío, usa defaultPattern)');

it('con customPattern vacío, el activo es defaultPattern', () => {
	const buttons = mount('', 1);
	expect(buttons.isActive(1)).toBe(' is-selected');
	expect(buttons.isActive(0)).toBe('');
});

it('con customPattern definido, manda sobre defaultPattern', () => {
	const buttons = mount(0, 1);
	expect(buttons.isActive(0)).toBe(' is-selected');
	expect(buttons.isActive(1)).toBe('');
});

describe('patternButtons: estado presionado para aria-pressed');

it('isPressed coincide con la clase de seleccionado', () => {
	const buttons = mount('', 1);
	expect(buttons.isPressed(1)).toBe(true);
	expect(buttons.isPressed(0)).toBe(false);
});
