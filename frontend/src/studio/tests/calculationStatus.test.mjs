import { describe, it, expect } from './_harness.mjs';
import { describeCalculationStatus } from '../classes/calculationStatus.js';

describe('Lugares: lo desactualizado');

it('no informa nada cuando está todo al día', () => {
	const status = { NewPlaces: 0, RemovedPlaces: 0, ChangedPlaces: 0, LevelsChanged: false, PendingVersions: 0 };
	expect(describeCalculationStatus(status)).toEqual([]);
});

it('enumera cada causa en singular o plural', () => {
	const status = { NewPlaces: 1, RemovedPlaces: 3, ChangedPlaces: 0, LevelsChanged: true, PendingVersions: 2 };
	expect(describeCalculationStatus(status)).toEqual(['1 lugar nuevo sin registrar', '3 lugares que ya no corresponden',
		'Cambiaron los niveles o sus excepciones', '2 ediciones de indicadores sin calcular']);
});
