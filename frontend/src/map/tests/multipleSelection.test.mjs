import { describe, it, expect } from './_harness.mjs';
import { setupWindow, makeMetricProperties, makeVersion, makeLevel, makeVariable, mountLite } from './fixtures.mjs';
import MetricsList from '@/map/classes/MetricsList';
import ActiveSelectedMetric from '@/map/classes/ActiveSelectedMetric';
import MultipleSelection from '@/map/classes/MultipleSelection';
import VariableSelector from '@/map/components/widgets/summary/variableSelector.vue';
import GroupMemberVariable from '@/map/components/widgets/summary/groupMemberVariable.vue';
import VariableChoice from '@/map/classes/VariableChoice';

const DENSITY = 13;
const SEMAPHORE = 2;

function percentage(name) {
	return makeVariable({ Name: name, HasTotals: true, NormalizationScale: 100 });
}

function indicator(variables) {
	return new ActiveSelectedMetric(makeMetricProperties({
		Metric: { Id: 20, Name: 'Indicador', Signature: 's' },
		Versions: [makeVersion({ Levels: [makeLevel({ SelectedVariableIndex: 0, Variables: variables })] })],
	}));
}

function isolated(body) {
	return () => {
		const summary = ActiveSelectedMetric.prototype.UpdateSummary;
		const ranking = ActiveSelectedMetric.prototype.UpdateRanking;
		ActiveSelectedMetric.prototype.UpdateSummary = function () {};
		ActiveSelectedMetric.prototype.UpdateRanking = function () {};
		try {
			body();
		} finally {
			ActiveSelectedMetric.prototype.UpdateSummary = summary;
			ActiveSelectedMetric.prototype.UpdateRanking = ranking;
		}
	};
}

function setup(variables) {
	const segMap = setupWindow();
	const list = new MetricsList([]);
	segMap.Metrics = list;
	segMap.UpdateMap = () => {};
	const metric = indicator(variables);
	list.AppendStandardMetric(metric);
	return { list: list, metric: metric };
}

function twoPercentages() {
	return [percentage('Massa'), percentage('Milei')];
}

describe('Selección múltiple: cuándo se ofrece');

it('se ofrece con al menos dos variables que admiten tramas múltiples', isolated(() => {
	const { metric } = setup(twoPercentages());
	expect(MultipleSelection.IsViable(metric, metric.SelectedLevel())).toBe(true);
}));

it('no se ofrece con una sola variable elegible', isolated(() => {
	const { metric } = setup([percentage('Massa'),
		makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true })]);
	expect(MultipleSelection.IsViable(metric, metric.SelectedLevel())).toBe(false);
}));

it('se ofrece aunque la variable activa no la admita, si otras dos sí', isolated(() => {
	const { metric } = setup([makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true }),
		percentage('Massa'), percentage('Milei')]);
	expect(MultipleSelection.IsViable(metric, metric.SelectedLevel())).toBe(true);
}));

it('elegir densidad desde el popup no activa el modo', isolated(() => {
	const { metric } = setup(twoPercentages());
	MultipleSelection.PatternChosen(metric, DENSITY);
	metric.ApplyPatternToAll(DENSITY);
	expect(MultipleSelection.IsOn(metric, [])).toBe(false);
}));

it('con variables agregadas el modo se considera activo, como al recargar una vista con varias', isolated(() => {
	const { list, metric } = setup(twoPercentages());
	metric.ApplyPatternToAll(DENSITY);
	list.AddGroupMember(metric, 'Milei');
	expect(MultipleSelection.IsOn(metric, list.GroupMembersOf(metric))).toBe(true);
}));

describe('Selección múltiple: activar y desactivar');

it('activar aplica densidad y desactivar restituye la trama anterior', isolated(() => {
	const { metric } = setup(twoPercentages());
	metric.ApplyPatternToAll(0);
	MultipleSelection.Enable(metric);
	expect(parseInt(metric.GetPattern())).toBe(DENSITY);
	expect(MultipleSelection.IsOn(metric, [])).toBe(true);
	MultipleSelection.Disable(metric);
	expect(parseInt(metric.GetPattern())).toBe(0);
	expect(MultipleSelection.IsOn(metric, [])).toBe(false);
}));

it('si ya estaba elegido semáforo, activar lo conserva', isolated(() => {
	const { metric } = setup(twoPercentages());
	metric.ApplyPatternToAll(SEMAPHORE);
	MultipleSelection.Enable(metric);
	expect(parseInt(metric.GetPattern())).toBe(SEMAPHORE);
}));

it('cambiar entre Densidad y Semáforo no altera la trama guardada', isolated(() => {
	const { metric } = setup(twoPercentages());
	metric.ApplyPatternToAll(0);
	MultipleSelection.Enable(metric);
	MultipleSelection.SetKind(metric, SEMAPHORE);
	expect(parseInt(metric.GetPattern())).toBe(SEMAPHORE);
	MultipleSelection.Disable(metric);
	expect(parseInt(metric.GetPattern())).toBe(0);
}));

it('desactivar quita las variables agregadas', isolated(() => {
	const { list, metric } = setup(twoPercentages());
	MultipleSelection.Enable(metric);
	list.AddGroupMember(metric, 'Milei');
	MultipleSelection.Disable(metric);
	expect(list.metrics).toEqual([metric]);
}));

it('elegir en el popup una trama simple con el modo activo lo termina y conserva la elegida', isolated(() => {
	const { list, metric } = setup(twoPercentages());
	MultipleSelection.Enable(metric);
	list.AddGroupMember(metric, 'Milei');
	MultipleSelection.PatternChosen(metric, 0);
	metric.ApplyPatternToAll(0);
	expect(list.metrics).toEqual([metric]);
	expect(MultipleSelection.IsOn(metric, [])).toBe(false);
	expect(parseInt(metric.GetPattern())).toBe(0);
}));

it('elegir en el popup semáforo con el modo activo no lo termina', isolated(() => {
	const { metric } = setup(twoPercentages());
	MultipleSelection.Enable(metric);
	MultipleSelection.PatternChosen(metric, SEMAPHORE);
	expect(MultipleSelection.IsOn(metric, [])).toBe(true);
}));

describe('Selección múltiple: menú de variables');

it('el menú muestra el pie solo cuando el modo es viable, y las casillas solo con el modo activo', isolated(() => {
	const { metric } = setup(twoPercentages());
	const selector = mountLite(VariableSelector, { props: { metric: metric, members: [] } });
	expect(selector.showsMultipleSelection).toBe(true);
	expect(selector.items.map(e => e.toggle)).toEqual([undefined, undefined]);
	selector.toggleMultipleSelection();
	const active = mountLite(VariableSelector, { props: { metric: metric, members: [] } });
	expect(active.multipleOn).toBe(true);
	expect(active.items.map(e => e.toggle)).toEqual([true, false]);
}));

it('con una sola variable elegible el pie no se ofrece', isolated(() => {
	const { metric } = setup([percentage('Massa'),
		makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true })]);
	const selector = mountLite(VariableSelector, { props: { metric: metric, members: [] } });
	expect(selector.showsMultipleSelection).toBe(false);
}));

it('elegir por nombre una variable que no admite varias termina el modo y restituye la trama', isolated(() => {
	const { metric } = setup([percentage('Massa'), percentage('Milei'),
		makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true })]);
	metric.ApplyPatternToAll(0);
	MultipleSelection.Enable(metric);
	mountLite(VariableSelector, { props: { metric: metric, members: [] } }).itemClicked({ key: 2 });
	expect(metric.MultipleSelectionOn).toBe(false);
	expect(metric.SelectedVariable().Name).toBe('Ganador');
}));

function mixed() {
	return [makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true }),
		percentage('Massa'), percentage('Milei')];
}

function mount(metric, members) {
	return mountLite(VariableSelector, { props: { metric: metric, members: members || [] } });
}

describe('Selección múltiple: orden y marcas del menú');

it('con el modo disponible van primero las que no lo admiten, una línea y luego las que sí', isolated(() => {
	const { metric } = setup([percentage('Massa'), makeVariable({ Name: 'Ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true }),
		percentage('Milei')]);
	const items = mount(metric).items;
	expect(items.map(e => e.key)).toEqual([1, 0, 2]);
	expect(items[0].liClass).toBeFalsy();
	expect(items[1].liClass).toBe('mp-menu__item--ruled');
}));

it('sin variables de uno de los dos grupos no hay línea', isolated(() => {
	const { metric } = setup(twoPercentages());
	expect(mount(metric).items.map(e => e.liClass)).toEqual([undefined, undefined]);
}));

it('con selección simple se marca la elegida con fondo; con la múltiple lo hacen los interruptores', isolated(() => {
	const { metric } = setup(twoPercentages());
	expect(mount(metric).items.map(e => e.aClass)).toEqual(['mp-menu__item--active', undefined]);
	MultipleSelection.Enable(metric);
	expect(mount(metric).items.map(e => e.aClass)).toEqual([undefined, undefined]);
}));

it('con el modo activo y una activa que no lo admite, esa activa se marca y las demás llevan interruptor apagado', isolated(() => {
	const { metric } = setup(mixed());
	MultipleSelection.Enable(metric);
	const items = mount(metric).items;
	expect(items.map(e => e.key)).toEqual([0, 1, 2]);
	expect(items.map(e => e.toggle)).toEqual([undefined, false, false]);
	expect(items[0].aClass).toBe('mp-menu__item--active');
	expect(metric.SelectedVariable().Name).toBe('Ganador');
}));

describe('Selección múltiple: elegir en el menú');

it('con una activa que no lo admite, encender una variable la deselecciona y pasa a ser la activa', isolated(() => {
	const { metric } = setup(mixed());
	MultipleSelection.Enable(metric);
	mount(metric).itemToggled({ key: 1 });
	expect(metric.SelectedVariable().Name).toBe('Massa');
	expect(metric.MultipleSelectionOn).toBe(true);
}));

it('con el modo activo, presionar el nombre de una variable con interruptor hace lo mismo que el interruptor', isolated(() => {
	const { list, metric } = setup(twoPercentages());
	MultipleSelection.Enable(metric);
	const selector = mount(metric);
	const item = selector.items[1];
	expect(item.toggle).toBe(false);
	selector.itemClicked(item);
	expect(list.GroupMembersOf(metric).map(m => m.SelectedVariable().Name)).toEqual(['Milei']);
}));

it('elegir en el menú la variable activa no cambia nada', isolated(() => {
	const { metric } = setup(twoPercentages());
	mount(metric).itemClicked({ key: 0 });
	expect(metric.SelectedVariable().Name).toBe('Massa');
}));

describe('Selección múltiple: filas');

it('la barra lateral apila los colores de las etiquetas, hasta diez, y se apaga en gris', isolated(() => {
	const labels = [];
	for (let n = 0; n < 12; n++) {
		labels.push({ Id: n + 1, Name: 'E' + n, Visible: true, FillColor: '#0000' + (10 + n) });
	}
	const { metric } = setup([makeVariable({ Name: 'Massa', HasTotals: true, NormalizationScale: 100, ValueLabels: labels })]);
	const variable = metric.SelectedVariable();
	const style = VariableChoice.StripeStyle(metric, variable, false);
	expect(style.indexOf('linear-gradient') !== -1).toBe(true);
	expect(style.indexOf('#000019') !== -1).toBe(true);
	expect(style.indexOf('#00001a') === -1).toBe(true);
	expect(VariableChoice.StripeStyle(metric, variable, true)).toBe('background-color: #dcdcdc');
}));

it('la fila de un miembro apaga solo su variable, y el principal sigue dibujándose', isolated(() => {
	const { list, metric } = setup(twoPercentages());
	MultipleSelection.Enable(metric);
	const member = list.AddGroupMember(metric, 'Milei');
	mountLite(GroupMemberVariable, { props: { member: member } }).toggleOff();
	expect(member.IsOff).toBe(true);
	expect(member.Visible()).toBe(false);
	expect(metric.Visible()).toBe(true);
}));

describe('Densidad y comparación');

it('con densidad la transparencia media dibuja con la opacidad de la baja', isolated(() => {
	const { metric } = setup(twoPercentages());
	metric.ApplyPatternToAll(0);
	metric.UpdateOpacity(8);
	expect(metric.SelectedVariable().CurrentOpacity).toBe(0.7);
	metric.ApplyPatternToAll(DENSITY);
	metric.UpdateOpacity(8);
	expect(metric.SelectedVariable().CurrentOpacity).toBe(0.95);
	metric.SelectedVariable().Opacity = 'L';
	metric.UpdateOpacity(8);
	expect(metric.SelectedVariable().CurrentOpacity).toBe(0.3);
}));

it('en el resumen de la comparación, los aumentos van arriba de «Sin cambios» y las disminuciones abajo', isolated(() => {
	const percentageVariable = makeVariable({ Name: 'P', HasTotals: true, NormalizationScale: 100, Comparable: true });
	const versions = [makeVersion({ Levels: [makeLevel({ Variables: [percentageVariable] })] }),
		makeVersion({ Levels: [makeLevel({ Variables: [percentageVariable] })] })];
	setupWindow();
	const metric = new ActiveSelectedMetric(makeMetricProperties({ Comparable: true, SelectedVersionIndex: 1, Versions: versions }));
	const ordered = metric.Compare.OrderForSummary(percentageVariable.ComparableValueLabels);
	const names = ordered.map(l => l.Name);
	const unchanged = names.indexOf('Sin cambios');
	expect(names[0]).toBe('No disponible');
	expect(names[1]).toBe('Aumentó 25 pp. o más');
	expect(names[names.length - 1]).toBe('Disminuyó 25 pp. o más');
	expect(ordered.slice(1, unchanged).every(l => l.Value > 0)).toBe(true);
	expect(ordered.slice(unchanged + 1).every(l => l.Value < 0)).toBe(true);
	expect(percentageVariable.ComparableValueLabels[1].Name).toBe('Disminuyó 25 pp. o más');
}));

it('en la comparación, 25 pp pesan como un 50 % de variación', isolated(() => {
	const percentageVariable = makeVariable({ Name: 'P', HasTotals: true, NormalizationScale: 100, Comparable: true });
	const countVariable = makeVariable({ Name: 'N', HasTotals: false, NormalizationScale: null, Comparable: true });
	const versions = [makeVersion({ Levels: [makeLevel({ Variables: [percentageVariable, countVariable] })] }),
		makeVersion({ Levels: [makeLevel({ Variables: [percentageVariable, countVariable] })] })];
	setupWindow();
	const metric = new ActiveSelectedMetric(makeMetricProperties({ Comparable: true, SelectedVersionIndex: 1, Versions: versions }));
	const points = metric.Compare.UseProportionalDelta(percentageVariable);
	expect(points).toBe(false);
	const cuts = percentageVariable.ComparableValueLabels.map(l => l.Value);
	expect(cuts.slice(1, 6)).toEqual([-25, -10, -5, -2.5, -0.5]);
	expect(percentageVariable.ComparableValueLabels[1].Name).toBe('Disminuyó 25 pp. o más');
	expect(percentageVariable.ComparableValueLabels[4].Name).toBe('↘ 2,5 a 5 pp.');
	expect(percentageVariable.ComparableValueLabels[5].Name).toBe('↘ 0,5 a 2,5 pp.');
	const proportional = countVariable.ComparableValueLabels.map(l => l.Value);
	expect(proportional.slice(1, 6)).toEqual([-50, -20, -10, -5, -1]);
}));
