import { describe, it, expect } from './_harness.mjs';
import FieldOperations from '@/backoffice/classes/FieldOperations';
import { makeActive, makeColumn, idsOf, captionsOf } from './activeDatasetFixtures.mjs';

const NUMBER = 5;
const STRING = 1;

function makeDataset(propertyOverrides) {
	const dataset = makeActive(propertyOverrides);
	dataset.Columns = [makeColumn(1, 'edad', NUMBER), makeColumn(2, 'nombre', STRING), makeColumn(3, 'peso', NUMBER)];
	return dataset;
}

describe('FieldOperations: catálogo');

function keysAndGroupsOf(items) {
	return items.map(function (item) {
		if (item.Separator) {
			return item.Caption;
		}
		return item.Key;
	});
}

function operationsOf(items) {
	return items.filter(function (item) { return !item.Separator; });
}

it('las operaciones de resultado numérico se ofrecen agrupadas y en orden', () => {
	const items = new FieldOperations().GetAll(makeDataset(), false);
	expect(keysAndGroupsOf(items)).toEqual([
		'Aritméticas', 'impute', 'add', 'subtract', 'divide', 'multiply', 'mod', 'percent', 'int', 'abs',
		'Comparación', 'equals', 'notEquals', 'greater', 'less', 'between',
		'equalsText', 'notEqualsText', 'greaterText', 'lessText', 'betweenText',
		'Texto', 'value', 'length',
	]);
});

it('las operaciones de resultado texto se ofrecen en un único grupo', () => {
	const items = new FieldOperations().GetAll(makeDataset(), true);
	expect(keysAndGroupsOf(items)).toEqual([
		'Texto', 'imputeText', 'concat', 'left', 'right', 'substring', 'trim', 'string',
	]);
});

it('cada operación tiene clave única y cantidad, tipos y rótulos coherentes', () => {
	const fieldOperations = new FieldOperations();
	const operations = operationsOf(fieldOperations.GetAll(makeDataset(), false))
		.concat(operationsOf(fieldOperations.GetAll(makeDataset(), true)));
	const keys = {};
	for (let i = 0; i < operations.length; i++) {
		const operation = operations[i];
		keys[operation.Key] = true;
		expect(operation.Types).toHaveLength(operation.Count);
		expect(operation.Labels).toHaveLength(operation.Count);
	}
	expect(Object.keys(keys)).toHaveLength(operations.length);
});

it('la operación predeterminada es Suma para números y Concatenar para textos', () => {
	const operations = new FieldOperations();
	expect(operations.GetDefault(false).Key).toBe('add');
	expect(operations.GetDefault(false).Description).toBe('Adiciona dos valores numéricos retornando su resultado.');
	expect(operations.GetDefault(true).Key).toBe('concat');
});

it('cada operación declara el tipo de sus operandos', () => {
	const operations = new FieldOperations();
	expect(operations.GetByKey('impute').Types).toEqual(['number']);
	expect(operations.GetByKey('imputeText').Types).toEqual(['text']);
	expect(operations.GetByKey('percent').Types).toEqual(['number', 'number']);
	expect(operations.GetByKey('substring').Types).toEqual(['text', 'number', 'number']);
	expect(operations.GetByKey('value').Types).toEqual(['text']);
	expect(operations.GetByKey('string').Types).toEqual(['number']);
});

it('GetByKey de una clave inexistente informa el error', () => {
	let message = '';
	try {
		new FieldOperations().GetByKey('xyz');
	} catch (e) {
		message = e.message;
	}
	expect(message).toBe("No existe la operación 'xyz'.");
});

describe('FieldOperations: operandos');

it('NewOperands crea un operando con [Valor] vacío por cada variable de la operación', () => {
	const operations = new FieldOperations();
	expect(operations.NewOperands(operations.GetByKey('abs'))).toEqual([{ Source: 'value', Value: '' }]);
	expect(operations.NewOperands(operations.GetByKey('substring'))).toHaveLength(3);
});

function operandIds(dataset, key, index) {
	const operations = new FieldOperations();
	return idsOf(operations.GetOperandOptions(dataset, operations.GetByKey(key), index));
}

it('las opciones numéricas ofrecen constantes, [Valor] y las columnas numéricas', () => {
	expect(operandIds(makeDataset(), 'add', 0)).toEqual([-100, 'const:1', 'const:10', 'const:100', 'value', -100, 1, 3]);
});

it('las opciones de texto ofrecen [Texto] y las columnas de texto', () => {
	const operations = new FieldOperations();
	const options = operations.GetOperandOptions(makeDataset(), operations.GetByKey('concat'), 0);
	expect(idsOf(options)).toEqual([-100, 'value', -100, 2]);
	expect(options[1].Caption).toBe('[Texto]');
});

it('[Nulo] se ofrece solo en las operaciones que lo admiten', () => {
	expect(operandIds(makeDataset(), 'impute', 0)).toEqual([-100, 'const:1', 'const:10', 'const:100', 'value', 'null', -100, 1, 3]);
	expect(operandIds(makeDataset(), 'imputeText', 0)).toEqual([-100, 'value', 'null', -100, 2]);
});

it('las variables especiales no se ofrecen como operandos, aunque el dataset esté georreferenciado', () => {
	const operations = new FieldOperations();
	const geocoded = makeDataset({ Geocoded: true });
	const options = operations.GetOperandOptions(geocoded, operations.GetByKey('add'), 0);
	expect(captionsOf(options).indexOf('Población total')).toBe(-1);
});

it('sin columnas de un tipo no se agrega el grupo vacío', () => {
	const dataset = makeActive();
	dataset.Columns = [makeColumn(1, 'edad', NUMBER)];
	expect(operandIds(dataset, 'concat', 0)).toEqual([-100, 'value']);
});

describe('FieldOperations: validación y codificación');

it('una constante no exige valor y se codifica como valor numérico', () => {
	const operations = new FieldOperations();
	const add = operations.GetByKey('add');
	const operands = [{ Source: 'const:10', Value: '' }, { Source: 'const:100', Value: '' }];
	expect(operations.Validate(add, operands)).toBe('');
	expect(operations.BuildOperands(add, operands)).toEqual([{ t: 'V', v: 10 }, { t: 'V', v: 100 }]);
});

it('Validate exige un valor numérico en los operandos numéricos con [Valor]', () => {
	const operations = new FieldOperations();
	const add = operations.GetByKey('add');
	expect(operations.Validate(add, [{ Source: 'value', Value: '' }, { Source: 'value', Value: '2' }])).toBe("Indique un valor numérico para 'Número 1'.");
	expect(operations.Validate(add, [{ Source: 'value', Value: '1' }, { Source: 'value', Value: 'abc' }])).toBe("Indique un valor numérico para 'Número 2'.");
	expect(operations.Validate(add, [{ Source: 'value', Value: '-1.5' }, { Source: 'value', Value: '2' }])).toBe('');
});

it('Validate no exige valor cuando se elige una columna o [Nulo], ni en los operandos de texto', () => {
	const operations = new FieldOperations();
	expect(operations.Validate(operations.GetByKey('add'), [{ Source: 1, Value: '' }, { Source: 'null', Value: '' }])).toBe('');
	expect(operations.Validate(operations.GetByKey('concat'), [{ Source: 'value', Value: '' }, { Source: 2, Value: '' }])).toBe('');
	expect(operations.Validate(operations.GetByKey('imputeText'), [{ Source: 'value', Value: 'texto' }])).toBe('');
});

it('BuildOperands codifica valor, nulo y columna según el tipo de cada operando', () => {
	const operations = new FieldOperations();
	expect(operations.BuildOperands(operations.GetByKey('substring'), [
		{ Source: 2, Value: '' }, { Source: 'value', Value: '3' }, { Source: 'null', Value: '' },
	])).toEqual([{ t: 'C', v: 2 }, { t: 'V', v: 3 }, { t: 'N', v: null }]);
	expect(operations.BuildOperands(operations.GetByKey('concat'), [
		{ Source: 'value', Value: '07' }, { Source: -1, Value: '' },
	])).toEqual([{ t: 'V', v: '07' }, { t: 'C', v: -1 }]);
});
