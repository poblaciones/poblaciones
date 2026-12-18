import { describe, it, expect } from './_harness.mjs';
import { setupWindow, makeMetricProperties, makeVersion, makeLevel, makeVariable } from './fixtures.mjs';
import MetricsList from '@/map/classes/MetricsList';
import ActiveSelectedMetric from '@/map/classes/ActiveSelectedMetric';
import SaveRoute from '@/map/classes/SaveRoute';
import RestoreRoute from '@/map/classes/RestoreRoute';
import SelectedInfoRouter from '@/map/router/SelectedInfoRouter';

const DENSITY = 13;

function properties(id) {
	const variables = [
		makeVariable({ Name: 'Massa', HasTotals: true, NormalizationScale: 100 }),
		makeVariable({ Name: 'Milei', HasTotals: true, NormalizationScale: 100 }),
	];
	return makeMetricProperties({
		Metric: { Id: id, Name: 'Indicador ' + id, Signature: 's' },
		Versions: [makeVersion({ Levels: [makeLevel({ Variables: variables, SelectedVariableIndex: 0 })] })],
	});
}

function isolated(body) {
	return async () => {
		const summary = ActiveSelectedMetric.prototype.UpdateSummary;
		const ranking = ActiveSelectedMetric.prototype.UpdateRanking;
		ActiveSelectedMetric.prototype.UpdateSummary = function () {};
		ActiveSelectedMetric.prototype.UpdateRanking = function () {};
		try {
			await body();
		} finally {
			ActiveSelectedMetric.prototype.UpdateSummary = summary;
			ActiveSelectedMetric.prototype.UpdateRanking = ranking;
		}
	};
}

// Un grupo de dos variables (indicador 10) y otro indicador (20) por encima.
function setup() {
	const segMap = setupWindow();
	const list = new MetricsList([]);
	segMap.Metrics = list;
	segMap.UpdateMap = () => {};
	segMap.Labels = { UpdateMap() {} };
	const leader = new ActiveSelectedMetric(properties(10));
	list.AddStandardMetric(leader);
	leader.ApplyPatternToAll(DENSITY);
	list.AddGroupMember(leader, 'Milei');
	list.AddStandardMetric(new ActiveSelectedMetric(properties(20)));
	return { segMap: segMap, list: list, leader: leader };
}

function order(list) {
	return list.metrics.map(m => m.properties.Metric.Id + (m.IsGroupMember ? 'm' : '')).join(',');
}

function currentRoute(router) {
	return new RestoreRoute().parseRoute('l=' + new SaveRoute().callSubscriber(router), router);
}

describe('Reordenar un grupo y deshacer');

it('deshacer el reordenamiento restituye el orden sin volver a pedir las capas', isolated(async () => {
	const { segMap, list, leader } = setup();
	const router = new SelectedInfoRouter();
	const before = currentRoute(router);
	list.MoveGroup(1, 0);
	expect(order(list)).toBe('10,10m,20');
	let requests = 0;
	segMap.Get = function () {
		requests++;
		return new Promise(function () {});
	};
	await router.FromRoute(before, false);
	expect(requests).toBe(0);
	expect(order(list)).toBe('20,10,10m');
	expect(list.metrics[1]).toBe(leader);
	expect(list.GroupMembersOf(leader).length).toBe(1);
}));

it('rehacer el reordenamiento también conserva el grupo', isolated(async () => {
	const { segMap, list, leader } = setup();
	const router = new SelectedInfoRouter();
	const before = currentRoute(router);
	list.MoveGroup(1, 0);
	const after = currentRoute(router);
	segMap.Get = function () {
		return new Promise(function () {});
	};
	await router.FromRoute(before, false);
	await router.FromRoute(after, false);
	expect(order(list)).toBe('10,10m,20');
	expect(list.GroupMembersOf(leader)[0].SelectedVariable().Name).toBe('Milei');
}));

describe('Recarga de capas con indicadores repetidos');

it('pide cada indicador una sola vez y entrega a cada capa su propia copia', isolated(async () => {
	const { segMap, list } = setup();
	const router = new SelectedInfoRouter();
	const route = currentRoute(router);
	route.push({ '': '30' });
	let asked = '';
	segMap.Get = function (url, config) {
		asked = config.params.l;
		return Promise.resolve({ data: config.params.l.split(',').map(id => properties(parseInt(id))) });
	};
	await router.FromRoute(route, false);
	expect(asked).toBe('20,10,30');
	expect(order(list)).toBe('20,10,10m,30');
	expect(list.metrics[1].properties === list.metrics[2].properties).toBeFalsy();
	expect(list.metrics[2].SelectedVariable().Name).toBe('Milei');
}));
