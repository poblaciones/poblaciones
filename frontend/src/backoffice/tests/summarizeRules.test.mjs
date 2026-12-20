import { describe, it, expect } from './_harness.mjs';
import SummarizeRules from '@/backoffice/classes/SummarizeRules';

const PROVINCES = { Id: 2, Caption: 'Provincias', ParentId: null, RootCaption: null, Revision: '1' };
const DEPARTMENTS = { Id: 3, Caption: 'Departamentos', ParentId: 2, RootCaption: null, Revision: '1' };
const RADIOS = { Id: 4, Caption: 'Radios', ParentId: 3, RootCaption: null, Revision: '1' };
const GEOGRAPHIES = [PROVINCES, DEPARTMENTS, RADIOS];

function makeDataset(properties) {
	return { properties: Object.assign({ Table: 't', Geocoded: true }, properties) };
}

function ids(list) {
	return list.map(function (item) { return item.Id; });
}

describe('SummarizeRules: CanSummarize');

it('no se ofrece sin datos ni sin georreferenciar', () => {
	expect(SummarizeRules.CanSummarize(makeDataset({ Table: null }), GEOGRAPHIES)).toBeFalsy();
	expect(SummarizeRules.CanSummarize(makeDataset({ Geocoded: false }), GEOGRAPHIES)).toBeFalsy();
});

it('se ofrece para datasets georreferenciados por ubicaciones o formas', () => {
	expect(SummarizeRules.CanSummarize(makeDataset({ Type: 'L', Geography: RADIOS }), GEOGRAPHIES)).toBeTruthy();
	expect(SummarizeRules.CanSummarize(makeDataset({ Type: 'S', Geography: RADIOS }), GEOGRAPHIES)).toBeTruthy();
});

it('por códigos se ofrece si hay un nivel superior, aunque sea la raíz', () => {
	expect(SummarizeRules.CanSummarize(makeDataset({ Type: 'D', Geography: DEPARTMENTS }), GEOGRAPHIES)).toBeTruthy();
	expect(SummarizeRules.CanSummarize(makeDataset({ Type: 'D', Geography: PROVINCES }), GEOGRAPHIES)).toBeFalsy();
});

describe('SummarizeRules: geografías');

it('toma la jerarquía del catálogo aunque la geografía del dataset no traiga ParentId', () => {
	const dataset = makeDataset({ Type: 'D', Geography: { Id: 3, Caption: 'Departamentos' } });
	expect(SummarizeRules.CanSummarize(dataset, GEOGRAPHIES)).toBeTruthy();
	expect(SummarizeRules.DefaultGeographyId(dataset, GEOGRAPHIES)).toBe(2);
});


it('por códigos propone solo los niveles superiores, del más cercano al más lejano', () => {
	const dataset = makeDataset({ Type: 'D', Geography: RADIOS });
	expect(ids(SummarizeRules.GetCandidateGeographies(dataset, GEOGRAPHIES))).toEqual([3, 2]);
	expect(SummarizeRules.DefaultGeographyId(dataset, GEOGRAPHIES)).toBe(3);
});

it('con ubicaciones o formas ofrece todas las geografías y no preselecciona ninguna', () => {
	const dataset = makeDataset({ Type: 'L', Geography: RADIOS });
	expect(SummarizeRules.GetCandidateGeographies(dataset, GEOGRAPHIES)).toHaveLength(3);
	expect(SummarizeRules.DefaultGeographyId(dataset, GEOGRAPHIES)).toBeNull();
});

it('SortGeographies agrupa cada raíz con sus descendientes, sin alterar la lista original', () => {
	const list = [
		{ Id: 1, Caption: 'Países', ParentId: null, RootCaption: 'Argentina' },
		{ Id: 2, Caption: 'Provincias', ParentId: 1, RootCaption: null },
		{ Id: 3, Caption: 'Radios', ParentId: 2, RootCaption: null },
		{ Id: 4, Caption: 'Departamentos', ParentId: 2, RootCaption: 'Censo 1980' },
	];
	const sorted = SummarizeRules.SortGeographies(list);
	expect(ids(sorted)).toEqual([1, 2, 3, 4]);
	expect(sorted[1].RootCaption).toBe('Argentina');
	expect(list[3].ParentId).toBe(2);
	expect(list[1].RootCaption).toBeNull();
});

describe('SummarizeRules: variables a sumarizar');

it('GetCoordinateColumnIds toma las variables de latitud y longitud de los atributos de georreferenciación', () => {
	const attributes = JSON.stringify({ startLatColumnId: '10', startLonColumnId: 11, endLatColumnId: null });
	expect(SummarizeRules.GetCoordinateColumnIds(makeDataset({ GeoreferenceAttributes: attributes }))).toEqual([10, 11]);
	expect(SummarizeRules.GetCoordinateColumnIds(makeDataset({ GeoreferenceAttributes: null }))).toEqual([]);
});

it('GetSumColumns excluye las variables indicadas', () => {
	const columns = [{ Id: 1 }, { Id: 2 }, { Id: 3 }];
	expect(ids(SummarizeRules.GetSumColumns(columns, [2]))).toEqual([1, 3]);
});

describe('SummarizeRules: resultado de la georreferenciación');

it('solo los pasos finales cuentan como éxito', () => {
	expect(SummarizeRules.IsGeoreferenceSuccessful(2)).toBeFalsy();
	expect(SummarizeRules.IsGeoreferenceSuccessful(3)).toBeFalsy();
	expect(SummarizeRules.IsGeoreferenceSuccessful(5)).toBeTruthy();
	expect(SummarizeRules.IsGeoreferenceSuccessful(6)).toBeTruthy();
});
