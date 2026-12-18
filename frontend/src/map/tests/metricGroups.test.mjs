import { describe, it, expect } from './_harness.mjs';
import { setupWindow, makeMetricProperties, makeVersion, makeLevel, makeVariable } from './fixtures.mjs';
import MetricsList from '@/map/classes/MetricsList';
import MetricGroups from '@/map/classes/MetricGroups';
import ActiveSelectedMetric from '@/map/classes/ActiveSelectedMetric';
import SelectedInfoRouter from '@/map/router/SelectedInfoRouter';
import SaveRoute from '@/map/classes/SaveRoute';

const DENSITY = 13;
const SEMAPHORE = 2;

// Como «Elecciones presidenciales (ballotage)» 2023: una variable categórica de cantidad y una en porcentaje por
// partido. La segunda serie no tiene la variable de Milei.
function ballotageProperties(metricId) {
	const variables = () => [
		makeVariable({ Name: 'Partido ganador', HasTotals: false, NormalizationScale: null, IsCategorical: true }),
		makeVariable({ Name: 'Massa', HasTotals: true, NormalizationScale: 100 }),
		makeVariable({ Name: 'Milei', HasTotals: true, NormalizationScale: 100 }),
	];
	const second = variables().slice(0, 2);
	return makeMetricProperties({
		Metric: { Id: metricId, Name: 'Ballotage', Signature: 's' },
		Versions: [
			makeVersion({ Levels: [makeLevel({ Variables: variables(), SelectedVariableIndex: 1 })] }),
			makeVersion({ Version: { Id: 900, Name: '2015' }, Levels: [makeLevel({ Variables: second, SelectedVariableIndex: 1 })] }),
		],
	});
}

// UpdateSummary y UpdateRanking piden datos al servidor (y getSummaryParams de helper.js asigna una variable sin
// declarar, que en módulos estrictos lanza un error): estas pruebas los reemplazan mientras corren.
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

function addLeader(list, metricId) {
	const leader = new ActiveSelectedMetric(ballotageProperties(metricId || 10401));
	list.AppendStandardMetric(leader);
	leader.ApplyPatternToAll(DENSITY);
	return leader;
}

function otherMetric(list, metricId) {
	const metric = new ActiveSelectedMetric(makeMetricProperties({ Metric: { Id: metricId, Name: 'Otro', Signature: 's' } }));
	list.AppendStandardMetric(metric);
	return metric;
}

describe('MetricGroups: armado de los grupos');

it('un miembro se agrupa con la capa anterior de su indicador, y uno suelto queda como grupo propio', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	const other = otherMetric(list, 77);
	const orphan = new ActiveSelectedMetric(ballotageProperties(10401));
	orphan.IsGroupMember = true;
	list.AppendStandardMetric(orphan);
	const groups = MetricGroups.Build(list.metrics);
	expect(groups.length).toBe(3);
	expect(groups[0].leader).toBe(leader);
	expect(groups[0].members).toEqual([member]);
	expect(groups[1].leader).toBe(other);
	expect(groups[2].leader).toBe(orphan);
	expect(MetricGroups.Flatten(groups)).toEqual(list.metrics);
}));

describe('MetricGroups: clonado');

it('el miembro hereda la trama, las descripciones, los valores y la transparencia del principal', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const leaderVariable = leader.SelectedVariable();
	leader.SetShowDescriptionsToSelectedVariableSet(1);
	leader.SetShowValuesToSelectedVariableSet(1);
	leader.GetAllVariables().forEach(v => { v.Opacity = 'H'; });
	leader.ShowRanking = true;
	const member = MetricGroups.CreateMember(leader, 'Milei');
	expect(member.IsGroupMember).toBe(true);
	expect(member.properties === leader.properties).toBe(false);
	expect(member.SelectedVariable().Name).toBe('Milei');
	expect(member.GetPattern()).toBe(DENSITY);
	expect(member.SelectedVariable().ShowDescriptions).toBe(1);
	expect(member.SelectedVariable().ShowValues).toBe(1);
	expect(member.SelectedVariable().Opacity).toBe('H');
	expect(member.ShowRanking).toBe(true);
	expect(leaderVariable.Name).toBe('Massa');
}));

it('donde la serie no tiene la variable del miembro no queda ninguna, en lugar de repetir la del principal', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = MetricGroups.CreateMember(leader, 'Milei');
	expect(member.properties.Versions[1].Levels[0].SelectedVariableIndex).toBe(-1);
	expect(member.properties.Versions[0].Levels[0].SelectedVariableIndex).toBe(2);
}));

describe('MetricGroups: qué variables pueden ser miembros');

it('solo con trama múltiple y en variables que la admiten: la categórica de cantidad no', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const level = leader.SelectedLevel();
	expect(MetricGroups.CanBeMember(leader, level, level.Variables[2])).toBe(true);
	expect(MetricGroups.CanBeMember(leader, level, level.Variables[0])).toBe(false);
	expect(MetricGroups.CanBeMember(leader, level, level.Variables[1])).toBe(false);
	leader.ApplyPatternToAll(0);
	expect(MetricGroups.CanBeMember(leader, level, level.Variables[2])).toBe(false);
	leader.ApplyPatternToAll(SEMAPHORE);
	expect(MetricGroups.CanBeMember(leader, level, level.Variables[2])).toBe(true);
}));

it('el semáforo no se aplica a las variables que no admiten tramas múltiples', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	leader.ApplyPatternToAll(SEMAPHORE);
	const variables = leader.SelectedLevel().Variables;
	expect(variables[0].CustomPattern).toBe('');
	expect(variables[2].CustomPattern).toBe(SEMAPHORE);
}));

describe('MetricsList: alta, baja y movimiento de grupos');

it('los miembros se insertan a continuación del principal y de los miembros anteriores', isolated(() => {
	const list = setup();
	const other = otherMetric(list, 77);
	const leader = addLeader(list);
	list.Move(leader, 0);
	const first = list.AddGroupMember(leader, 'Milei');
	expect(list.metrics).toEqual([leader, first, other]);
	expect(list.GroupMembersOf(leader)).toEqual([first]);
}));

it('quitar el principal quita sus miembros; quitar un miembro quita solo esa variable', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	const other = otherMetric(list, 77);
	member.Remove();
	expect(list.metrics).toEqual([leader, other]);
	list.AddGroupMember(leader, 'Milei');
	leader.Remove();
	expect(list.metrics).toEqual([other]);
}));

it('mover un grupo en el panel arrastra a todos sus miembros, en orden', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	const a = otherMetric(list, 77);
	const b = otherMetric(list, 78);
	list.MoveGroup(0, 2);
	expect(list.metrics).toEqual([a, b, leader, member]);
	list.MoveGroup(2, 0);
	expect(list.metrics).toEqual([leader, member, a, b]);
	expect(list.metrics.map(m => m.index)).toEqual([0, 1, 2, 3]);
}));

it('mover un grupo respeta las capas bloqueadas', isolated(() => {
	const list = setup();
	const locked = otherMetric(list, 70);
	locked.IsLocked = true;
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	const a = otherMetric(list, 77);
	list.MoveGroup(1, 0);
	expect(list.metrics).toEqual([locked, a, leader, member]);
}));

describe('MetricsList: sincronización del grupo');

it('el cambio de trama del principal pasa a los miembros', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	leader.ApplyPatternToAll(SEMAPHORE);
	list.SyncGroup(leader);
	expect(member.GetPattern()).toBe(SEMAPHORE);
}));

it('pasar a una trama simple quita los miembros', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	list.AddGroupMember(leader, 'Milei');
	leader.ApplyPatternToAll(0);
	list.SyncGroup(leader);
	expect(list.metrics).toEqual([leader]);
}));

it('al cambiar de serie se quita el miembro cuya variable no está en la serie nueva', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	list.AddGroupMember(leader, 'Milei');
	leader.properties.SelectedVersionIndex = 1;
	list.SyncGroup(leader);
	expect(list.metrics).toEqual([leader]);
}));

it('si el principal elige la variable de un miembro, ese miembro se quita', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	list.AddGroupMember(leader, 'Milei');
	leader.SelectVariableInAllVersions(leader.SelectedLevel(), 2, false);
	list.SyncGroup(leader);
	expect(list.metrics).toEqual([leader]);
}));

it('deseleccionar el principal no apaga a los miembros: cada variable se apaga por separado', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	leader.SelectVariableInAllVersions(leader.SelectedLevel(), -1, false);
	list.SyncGroup(leader);
	expect(list.metrics).toEqual([leader, member]);
	expect(leader.Visible()).toBe(false);
	expect(member.Visible()).toBe(true);
	expect(member.SelectedVariable().Name).toBe('Milei');
}));

it('apagar un miembro lo saca del mapa sin quitarlo del panel, y no lo repone una sincronización', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	list.ToggleMemberOff(member);
	expect(member.IsOff).toBe(true);
	expect(member.Visible()).toBe(false);
	expect(leader.Visible()).toBe(true);
	list.SyncGroup(leader);
	expect(member.Visible()).toBe(false);
	list.ToggleMemberOff(member);
	expect(member.Visible()).toBe(true);
}));

it('un miembro apagado sigue apagado si el principal se oculta y se vuelve a mostrar', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	list.ToggleMemberOff(member);
	leader.visible = false;
	list.SyncGroup(leader);
	leader.visible = true;
	list.SyncGroup(leader);
	expect(member.Visible()).toBe(false);
}));

describe('Ruta: miembros de un grupo');

it('el miembro se serializa con !j1 y el principal no lleva la marca', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	list.AddGroupMember(leader, 'Milei');
	const route = new SaveRoute().callSubscriber(new SelectedInfoRouter());
	const parts = route.split(';');
	expect(parts.length).toBe(2);
	expect(parts[0].includes('!j')).toBe(false);
	expect(parts[1].includes('!j1')).toBe(true);
}));

it('la marca se lee de vuelta', isolated(() => {
	setupWindow();
	const router = new SelectedInfoRouter();
	expect(router.parseMetric({ '': '10401', j: '1' }).IsGroupMember).toBe(true);
	expect(router.parseMetric({ '': '10401' }).IsGroupMember).toBe(false);
}));

it('un miembro apagado se serializa con !j2 y se repone apagado', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = list.AddGroupMember(leader, 'Milei');
	list.ToggleMemberOff(member);
	const route = new SaveRoute().callSubscriber(new SelectedInfoRouter());
	expect(route.split(';')[1].includes('!j2')).toBe(true);
	const router = new SelectedInfoRouter();
	const states = router.parseInfos(router.ToRoute(true));
	expect(states[1].IsGroupMember).toBe(true);
	expect(states[1].IsGroupMemberOff).toBe(true);
	expect(states[0].IsGroupMemberOff).toBe(false);
}));

it('al restaurar estados se repone la marca y los miembros siguen visibles con el principal sin variable', isolated(() => {
	const list = setup();
	const leader = addLeader(list);
	const member = new ActiveSelectedMetric(ballotageProperties(10401));
	list.AppendStandardMetric(member);
	MetricGroups.SelectVariableByNameOrNone(member, 'Milei');
	member.ApplyPatternToAll(DENSITY);
	const router = new SelectedInfoRouter();
	const states = router.parseInfos(router.ToRoute(true));
	states[0].VariableIndex = -1;
	states[1].IsGroupMember = true;
	router.restoreInfoStates(states);
	expect(member.IsGroupMember).toBe(true);
	expect(list.GroupMembersOf(leader)).toEqual([member]);
	expect(member.Visible()).toBe(true);
}));
