import { describe, it, expect } from './_harness.mjs';
import { setupWindow, mountLite } from './fixtures.mjs';
import Drop from '@/map/components/controls/mpDropdownMenu.vue';

// El disparador se decora con clases de la paleta (mp-btn, mp-icon-btn). Si
// triggerClass devolviera vacío el botón queda sin ninguna, y se ve como texto
// suelto: pasó al quedar el computed dentro de un segundo bloque `computed`
// que pisaba al primero.

function mount(props) {
	setupWindow();
	return mountLite(Drop, { props: props });
}

describe('mpDropdownMenu: clases del disparador');

it('sin texto usa el glifo suave de cabecera', () => {
	expect(mount({ icon: 'fas fa-ellipsis-v' }).triggerClass).toBe('mp-icon-btn mp-icon-btn--sm mp-icon-btn--ghost');
});

it('con label usa la variante con texto', () => {
	expect(mount({ icon: 'fas fa-caret-down', label: 'Radios' }).triggerClass)
		.toBe('mp-icon-btn mp-icon-btn--sm mp-icon-btn--label');
});

it('con slot trigger también usa la variante con texto', () => {
	const drop = mount({ icon: 'fas fa-caret-down' });
	drop.$slots.trigger = [{}];
	expect(drop.triggerClass).toBe('mp-icon-btn mp-icon-btn--sm mp-icon-btn--label');
});

it('variant float: botón de 40 px sobre el mapa', () => {
	expect(mount({ icon: 'x', variant: 'float' }).triggerClass).toBe('mp-btn mp-btn--float');
});

it('variant icon: botón circular de 32 px', () => {
	expect(mount({ icon: 'x', variant: 'icon' }).triggerClass).toBe('mp-icon-btn triggerSpaced');
});

it('variant pill: texto con fondo al pasar el mouse', () => {
	expect(mount({ icon: 'x', label: 'Total', variant: 'pill' }).triggerClass).toBe('mp-btn mp-btn--soft');
});

it('la variante tiene prioridad sobre el label', () => {
	expect(mount({ icon: 'x', label: 'Total', variant: 'float' }).triggerClass).toBe('mp-btn mp-btn--float');
});

it('nunca devuelve vacío', () => {
	expect(mount({}).triggerClass.length > 0).toBeTruthy();
});

describe('mpDropdownMenu: nombre accesible del disparador');

it('sin texto visible usa el tooltip como aria-label', () => {
	expect(mount({ icon: 'fas fa-camera', tooltip: 'Guardar como' }).triggerAriaLabel).toBe('Guardar como');
});

it('con texto visible no pisa el nombre con el tooltip', () => {
	expect(mount({ icon: 'x', label: 'Total', tooltip: 'Particiones' }).triggerAriaLabel).toBe(null);
});

it('sin tooltip ni texto no define aria-label', () => {
	expect(mount({ icon: 'x' }).triggerAriaLabel).toBe(null);
});

describe('mpDropdownMenu: ítems con interruptor y rótulos largos');

it('un ítem con interruptor avisa su cambio con itemToggle', () => {
	const drop = mount({ icon: 'x', items: [{ key: 1, label: 'Una', toggle: true }] });
	const item = drop.items[0];
	drop.itemToggled(item, {});
	expect(drop.$emitted).toHaveLength(1);
	expect(drop.$emitted[0].event).toBe('itemToggle');
	expect(drop.$emitted[0].args[0]).toBe(item);
});

it('con wrapItems el menú parte los rótulos largos en líneas', () => {
	expect(mount({ icon: 'x', wrapItems: true }).menuClass['mp-menu--wrap']).toBe(true);
	expect(mount({ icon: 'x' }).menuClass['mp-menu--wrap']).toBe(false);
});
