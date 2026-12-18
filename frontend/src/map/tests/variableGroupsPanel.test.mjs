import fs from 'node:fs';
import { describe, it, expect } from './_harness.mjs';
import { setupWindow, makeMetricProperties, makeVersion, makeLevel, makeVariable, mountLite } from './fixtures.mjs';
import MetricsList from '@/map/classes/MetricsList';
import ActiveSelectedMetric from '@/map/classes/ActiveSelectedMetric';
import MetricVariables from '@/map/components/widgets/summary/metricVariables.vue';
import VariableSelector from '@/map/components/widgets/summary/variableSelector.vue';
import GroupMemberVariable from '@/map/components/widgets/summary/groupMemberVariable.vue';
import MetricPanel from '@/map/components/widgets/summary/metric.vue';
import SummaryPanel from '@/map/components/panels/summaryPanel.vue';
import MapLegend from '@/map/components/widgets/map/mapLegend.vue';

const DENSITY = 13;

// Como «Elecciones presidenciales (ballotage)» 2023: la variable de partido ganador es una cantidad categórica, y
// no admite tramas múltiples; las de cada partido son porcentajes.
function ballotage(metricId) {
	return new ActiveSelectedMetric(makeMetricProperties({
		Metric: { Id: metricId || 10401, Name: 'Ballotage', Signature: 's' },
		Versions: [makeVersion({ Levels: [makeLevel({
			SelectedVariableIndex: 1,
			Variables: [
				makeVariable({ Name: 'Partido ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true }),
				makeVariable({ Name: 'Massa', HasTotals: true, NormalizationScale: 100 }),
				makeVariable({ Name: 'Milei', HasTotals: true, NormalizationScale: 100 }),
			],
		})] })],
	}));
}

// Ver metricGroups.test.mjs: se reemplazan los pedidos al servidor mientras corre cada prueba.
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

function setup() {
	const segMap = setupWindow();
	const list = new MetricsList([]);
	segMap.Metrics = list;
	segMap.UpdateMap = () => {};
	return list;
}

function addBallotage(list, pattern) {
	const metric = ballotage();
	list.AppendStandardMetric(metric);
	if (pattern !== undefined) {
		metric.ApplyPatternToAll(pattern);
	}
	metric.MultipleSelectionOn = pattern === DENSITY;
	return metric;
}

function mountVariables(metric) {
	return mountLite(MetricVariables, { props: { metric: metric, members: window.SegMap.Metrics.GroupMembersOf(metric) } });
}

function mountSelector(metric) {
	return mountLite(VariableSelector, { props: { metric: metric, members: window.SegMap.Metrics.GroupMembersOf(metric) } });
}

describe('Panel de variables: menú de variables');

it('con varias variables en un mismo nivel se elige desde un menú y se ve solo la fila de la activa', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	const block = mountVariables(metric);
	expect(block.usesMenu).toBe(true);
	expect([0, 1, 2].map(n => block.isRowVisible(n))).toEqual([false, true, false]);
}));

it('con ubicaciones aparte las variables se siguen listando', isolated(() => {
	setup();
	const metric = ballotage();
	const locations = makeLevel({ Dataset: { Type: 'L', AreSegments: false, ShowInfo: true, Marker: null, Id: 5 } });
	metric.properties.Versions[0].Levels.push(locations);
	expect(mountVariables(metric).usesMenu).toBe(false);
}));

it('presionar la fila activa deselecciona y la fila queda para volver a elegirla', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	const block = mountVariables(metric);
	block.clickVariable(1);
	expect(metric.SelectedVariable()).toBe(null);
	expect(block.isRowVisible(1)).toBe(true);
	block.clickVariable(1);
	expect(metric.SelectedVariable().Name).toBe('Massa');
}));

it('elegir otra variable del menú por su nombre la vuelve la activa', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	mountSelector(metric).itemClicked({ key: 0 });
	expect(metric.SelectedVariable().Name).toBe('Partido ganador');
}));

it('la fila de la elegida y la deseleccionada no llevan el realce de activa y la segunda se ve apagada', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	const block = mountVariables(metric);
	expect(block.rowStateClass(1)).toBe('variableRow--title');
	block.clickVariable(1);
	expect(block.rowStateClass(1)).toBe('variableRow--title variableRow--off');
}));

it('con una única variable la fila también es un título sin realce de activa', isolated(() => {
	const list = setup();
	const metric = new ActiveSelectedMetric(makeMetricProperties({
		Versions: [makeVersion({ Levels: [makeLevel({ SelectedVariableIndex: 0, Variables: [makeVariable({ Name: 'Única' })] })] })],
	}));
	list.AppendStandardMetric(metric);
	const block = mountVariables(metric);
	expect(block.usesMenu).toBe(false);
	expect(block.rowStateClass(0)).toBe('variableRow--title');
}));

it('con ubicaciones aparte las filas conservan el realce de activa', isolated(() => {
	setup();
	const metric = ballotage();
	const locations = makeLevel({ Dataset: { Type: 'L', AreSegments: false, ShowInfo: true, Marker: null, Id: 5 } });
	metric.properties.Versions[0].Levels.push(locations);
	expect(mountVariables(metric).rowStateClass(1)).toBe('active');
}));

it('al deseleccionar la activa la fila sigue mostrándose y la que quedó pendiente se recuerda en la capa', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	mountVariables(metric).clickVariable(1);
	expect(metric.LastSelectedVariableIndex).toBe(1);
	expect(mountVariables(metric).displayedIndex).toBe(1);
}));

describe('Panel de variables: casillas con trama múltiple');

it('sin trama múltiple el menú no lleva casillas', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, 0);
	const entries = mountSelector(metric).items;
	expect(entries.map(e => e.toggle)).toEqual([undefined, undefined, undefined]);
}));

it('con densidad llevan casilla solo las que la admiten; la categórica de cantidad se elige igual y explica por qué no la lleva', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const entries = mountSelector(metric).items;
	expect(entries.map(e => e.toggle)).toEqual([undefined, true, false]);
	expect(entries[0].title).toBe('No admite selección múltiple');
	expect(entries[1].aClass).toBeFalsy();
}));

it('elegir en el menú es siempre afirmativo: elegir la variable activa no la deselecciona', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	mountSelector(metric).itemClicked({ key: 1 });
	expect(metric.SelectedVariable().Name).toBe('Massa');
	mountSelector(metric).itemClicked({ key: 2 });
	expect(metric.SelectedVariable().Name).toBe('Milei');
}));

it('quitar la casilla de la activa sin otras agregadas la deselecciona', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	mountSelector(metric).itemToggled({ key: 1 });
	expect(metric.SelectedVariable()).toBe(null);
	expect(list.metrics).toEqual([metric]);
}));

it('quitar la casilla de la activa con otras agregadas pasa a activa la primera agregada, sin duplicarla', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	list.AddGroupMember(metric, 'Milei');
	mountSelector(metric).itemToggled({ key: 1 });
	expect(metric.SelectedVariable().Name).toBe('Milei');
	expect(list.metrics).toEqual([metric]);
}));

it('al promover una agregada se conservan las demás, en el orden en que se marcaron', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	metric.properties.Versions[0].Levels[0].Variables.push(
		makeVariable({ Name: 'Blanco', HasTotals: true, NormalizationScale: 100 }));
	metric.ApplyPatternToAll(DENSITY);
	const blanco = list.AddGroupMember(metric, 'Blanco');
	const milei = list.AddGroupMember(metric, 'Milei');
	mountSelector(metric).itemToggled({ key: 1 });
	expect(metric.SelectedVariable().Name).toBe('Blanco');
	expect(list.GroupMembersOf(metric).map(m => m.SelectedVariable().Name)).toEqual(['Milei']);
	expect(blanco.index).toBe(-1);
}));

it('el rótulo del menú indica el total de variables, con una o con varias mostradas', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	expect(mountSelector(metric).label).toBe('Variables (3)');
	list.AddGroupMember(metric, 'Milei');
	expect(mountSelector(metric).label).toBe('Variables (3)');
}));

it('el menú no se ofrece en la vista de solo lectura', isolated(() => {
	const list = setup();
	const metric = addBallotage(list);
	window.Embedded = { Readonly: true };
	expect(mountSelector(metric).visible).toBe(false);
	window.Embedded = { Readonly: false };
	expect(mountSelector(metric).visible).toBe(true);
}));

it('marcar una casilla agrega la variable como capa del grupo y desmarcarla la quita', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	mountSelector(metric).itemToggled({ key: 2 });
	const members = list.GroupMembersOf(metric);
	expect(members.length).toBe(1);
	expect(members[0].SelectedVariable().Name).toBe('Milei');
	expect(mountSelector(metric).items[2].toggle).toBe(true);
	mountSelector(metric).itemToggled({ key: 2 });
	expect(list.GroupMembersOf(metric)).toEqual([]);
	expect(list.metrics).toEqual([metric]);
}));

it('elegir por su nombre una variable que no admite la trama múltiple quita los miembros', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	mountSelector(metric).itemToggled({ key: 2 });
	mountSelector(metric).itemClicked({ key: 0 });
	expect(metric.SelectedVariable().Name).toBe('Partido ganador');
	expect(list.metrics).toEqual([metric]);
}));

it('elegir por su nombre la variable de un miembro la vuelve la activa y quita ese miembro', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	mountSelector(metric).itemToggled({ key: 2 });
	mountSelector(metric).itemClicked({ key: 2 });
	expect(metric.SelectedVariable().Name).toBe('Milei');
	expect(list.metrics).toEqual([metric]);
}));

it('debajo del detalle de la activa se deja espacio solo si siguen filas de miembros', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	expect(mountVariables(metric).isFollowedByVariable(1)).toBe(false);
	list.AddGroupMember(metric, 'Milei');
	expect(mountVariables(metric).isFollowedByVariable(1)).toBe(true);
}));

describe('Panel de variables: fila de un miembro');

it('la fila del miembro se rotula con su variable y su colapso es independiente del de la principal', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const member = list.AddGroupMember(metric, 'Milei');
	const row = mountLite(GroupMemberVariable, { props: { member: member } });
	expect(row.caption.trim()).toBe('Milei');
	const mainCollapsed = metric.SelectedVersion().LabelsCollapsed;
	row.toggleDetail();
	expect(member.SelectedVersion().LabelsCollapsed).toBe(!mainCollapsed);
	expect(metric.SelectedVersion().LabelsCollapsed).toBe(mainCollapsed);
}));

describe('Panel de resumen: grupos');

it('cada grupo es un elemento del panel y arrastrarlo mueve a todas sus capas', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const member = list.AddGroupMember(metric, 'Milei');
	const other = new ActiveSelectedMetric(makeMetricProperties({ Metric: { Id: 5, Name: 'Otro', Signature: 's' } }));
	list.AppendStandardMetric(other);
	let moved = null;
	window.SegMap.ChangeGroupIndex = (from, to) => { moved = [from, to]; list.MoveGroup(from, to); };
	const panel = mountLite(SummaryPanel, { props: { metrics: list.metrics, clipping: {}, frame: {} } });
	expect(panel.groups.length).toBe(2);
	expect(panel.groups[0].members).toEqual([member]);
	panel.itemMoved({ oldIndex: 0, newIndex: 1 });
	expect(moved).toEqual([0, 1]);
	expect(list.metrics).toEqual([other, metric, member]);
}));

it('la tabla del indicador incluye una vez cada variable mostrada', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const member = list.AddGroupMember(metric, 'Milei');
	let shown = null;
	window.Popups = { TableView: { show(metrics) { shown = metrics; } } };
	const panel = mountLite(MetricPanel, { props: { metric: metric, members: [member], clipping: {} } });
	panel.openTable();
	expect(shown).toEqual([metric, member]);
}));

it('un cambio en el indicador llega a las variables agregadas', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const member = list.AddGroupMember(metric, 'Milei');
	const panel = mountLite(MetricPanel, { props: { metric: metric, members: [member], clipping: {} } });
	const before = panel.groupSignature;
	metric.ApplyPatternToAll(2);
	expect(panel.groupSignature !== before).toBe(true);
	MetricPanel.watch.groupSignature.call(panel);
	expect(member.GetPattern()).toBe(2);
}));

describe('Leyenda del mapa: grupos');

it('un indicador con varias variables lleva un solo título y las categorías de cada variable', isolated(() => {
	const list = setup();
	const metric = addBallotage(list, DENSITY);
	const member = list.AddGroupMember(metric, 'Milei');
	const legend = mountLite(MapLegend, { props: { metrics: list.metrics, toolbarStates: { collapsed: true } } });
	expect(legend.visibleGroups.length).toBe(1);
	expect(legend.groupLayers(legend.visibleGroups[0])).toEqual([metric, member]);
}));

describe('Popup de personalización: tramas simples y múltiples');

it('el popup ofrece dos botoneras, y la de tramas múltiples solo si la variable las admite', () => {
	const source = fs.readFileSync(new URL('../components/popups/metricCustomize.vue', import.meta.url), 'utf8');
	expect(source.indexOf('>Tramas simples</div>') !== -1).toBe(true);
	expect(source.indexOf('>Tramas múltiples</div>') !== -1).toBe(true);
	expect(source.indexOf('metric.getValidMultiplePatterns().length > 0') !== -1).toBe(true);
});

describe('Cambio de serie');

function ballotageDosSeries() {
	const metric = ballotage();
	const variables2015 = [
		makeVariable({ Name: 'Macri', HasTotals: true, NormalizationScale: 100 }),
		makeVariable({ Name: 'Scioli', HasTotals: true, NormalizationScale: 100 }),
	];
	const version2015 = makeVersion({ Levels: [makeLevel({ SelectedVariableIndex: -1, Variables: variables2015 })] });
	metric.properties.Versions.push(version2015);
	return metric;
}

it('si la serie nueva no tiene la variable elegida, elige la primera que ofrece', isolated(() => {
	const list = setup();
	const metric = ballotageDosSeries();
	list.AppendStandardMetric(metric);
	metric.SelectVersion(1);
	expect(metric.SelectedVariable().Name).toBe('Macri');
}));

it('si la serie nueva tiene la variable elegida, la conserva', isolated(() => {
	const list = setup();
	const metric = ballotageDosSeries();
	metric.properties.Versions[1].Levels[0].Variables.push(
		makeVariable({ Name: 'Massa', HasTotals: true, NormalizationScale: 100 }));
	list.AppendStandardMetric(metric);
	metric.SelectVariableInAllVersions(metric.SelectedLevel(), 1, false);
	metric.SelectVersion(1);
	expect(metric.SelectedVariable().Name).toBe('Massa');
}));

it('si la variable estaba deseleccionada, al cambiar de serie sigue sin elegirse ninguna', isolated(() => {
	const list = setup();
	const metric = ballotageDosSeries();
	list.AppendStandardMetric(metric);
	metric.SelectVariableInAllVersions(metric.SelectedLevel(), -1, false);
	metric.SelectVersion(1);
	expect(metric.SelectedVariable()).toBe(null);
}));
