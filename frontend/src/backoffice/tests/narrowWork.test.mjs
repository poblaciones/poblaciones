import { describe, it, expect } from './_harness.mjs';
import { setupBackoffice, mountLite } from './fixtures.mjs';
import WorkStrips from '@/backoffice/views/Layout/WorkStrips.vue';
import MetricsTab from '@/backoffice/views/Metric/MetricsTab.vue';

function makeDataset(id, caption) {
	return { properties: { Id: id, Caption: caption, MultilevelMatrix: null, Geography: null, Geocoded: true } };
}

function mountStrips(datasets, route) {
	const browser = setupBackoffice();
	browser.window.Context.CurrentWork = {
		properties: { Id: 3, Metadata: { LastOnline: null } },
		Datasets: datasets
	};
	const visited = [];
	const vm = mountLite(WorkStrips, { mocks: { $route: route, $router: { push(path) { visited.push(path); } } } });
	return { vm: vm, visited: visited };
}

describe('Edición de cartografía en pantallas angostas');

it('el selector ordena los datasets y nombra el que se edita', () => {
	const { vm } = mountStrips([makeDataset(2, 'Zonas'), makeDataset(1, 'Escuelas')], { path: '', params: { datasetId: '2' } });
	expect(vm.datasets.map((dataset) => dataset.properties.Caption)).toEqual(['Escuelas', 'Zonas']);
	expect(vm.currentCaption).toBe('Zonas');
	expect(vm.isPublished).toBe(false);
});

it('fuera de un dataset indica cuántos hay', () => {
	const { vm } = mountStrips([makeDataset(2, 'Zonas'), makeDataset(1, 'Escuelas')], { path: '', params: {} });
	expect(vm.currentCaption).toBe('Datasets (2)');
});

it('elegir el dataset en edición no navega; elegir otro sí', () => {
	const datasets = [makeDataset(2, 'Zonas'), makeDataset(1, '')];
	const { vm, visited } = mountStrips(datasets, { path: '/cartographies/3/newDataset', params: { datasetId: '2' } });
	vm.openDataset(datasets[0]);
	vm.openDataset(datasets[1]);
	vm.createDataset();
	expect(visited).toEqual(['/cartographies/3/datasets/1/data']);
	expect(vm.captionOf(datasets[1])).toBe('(Sin título)');
});

it('el menú de una variable ofrece moverla según su posición y quitarla si no es la única', () => {
	const browser = setupBackoffice();
	browser.window.Context.CurrentWork = { CanEdit() { return true; } };
	const vm = mountLite(MetricsTab);
	const first = { Id: 1 };
	const last = { Id: 2 };
	const captions = (item, variable) => vm.variableMenu(item, variable).map((option) => option.caption);
	expect(captions({ Variables: [first] }, first)).toEqual(['Fórmula', 'Simbología y coloreo', 'Opciones']);
	expect(captions({ Variables: [first, last] }, first).slice(3)).toEqual(['Bajar una ubicación', 'Quitar variable']);
	expect(captions({ Variables: [first, last] }, last).slice(3)).toEqual(['Subir una ubicación', 'Quitar variable']);
});
