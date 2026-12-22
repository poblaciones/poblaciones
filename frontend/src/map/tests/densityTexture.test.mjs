import { describe, it, expect } from './_harness.mjs';
import { setupWindow, makeMetricProperties, makeVariable } from './fixtures.mjs';
import DensityTexture from '@/map/composers/DensityTexture';
import PatternMaker from '@/map/composers/PatternMaker';
import AbstractSvgComposer from '@/map/composers/AbstractSvgComposer';
import DataShapeComposer from '@/map/composers/DataShapeComposer';
import ActiveMetric from '@/map/classes/ActiveMetric';

describe('DensityTexture: nivel y estilo según proporción y zoom');

it('proporción nula o ausente no pinta y toda proporción positiva pinta algo', () => {
	expect(DensityTexture.LevelOf(0)).toBe(0);
	expect(DensityTexture.LevelOf(NaN)).toBe(0);
	expect(DensityTexture.LevelOf(-0.2)).toBe(0);
	expect(DensityTexture.LevelOf(0.0001)).toBe(1);
	expect(DensityTexture.LevelOf(3)).toBe(DensityTexture.LEVELS);
});

it('el nivel crece con la raíz de la proporción y no depende del zoom', () => {
	expect(DensityTexture.LevelOf(0.02)).toBe(7);
	expect(DensityTexture.LevelOf(0.3)).toBe(27);
	expect(DensityTexture.LevelOf(1)).toBe(50);
});

it('las proporciones muy bajas conservan resolución: un décimo de por mil se distingue del cero y del uno por mil', () => {
	const style = DensityTexture.StyleOf(9);
	const tenthOfPermille = DensityTexture.LevelOf(0.0001);
	const permille = DensityTexture.LevelOf(0.001);
	expect(tenthOfPermille >= 1).toBe(true);
	expect(permille > tenthOfPermille).toBe(true);
	expect(DensityTexture.CoverageOfLevel(style, permille) < 0.0025).toBe(true);
});

it('el zoom elige el estilo: 1 a 6 puntos de 2 px, 7 a 11 de 3 px y desde 12 de 4 px', () => {
	const dots = [1, 6, 7, 11, 12, 21].map(zoom => DensityTexture.StyleOf(zoom).Dot);
	expect(dots).toEqual([2, 2, 3, 3, 4, 4]);
});

it('con zoom bajo el 100 % cubre poco y con los demás cubre la mitad', () => {
	const far = DensityTexture.StyleOf(3);
	const middle = DensityTexture.StyleOf(9);
	const near = DensityTexture.StyleOf(14);
	expect(DensityTexture.CoverageOfLevel(far, 50) <= 0.042).toBe(true);
	expect(DensityTexture.CoverageOfLevel(middle, 50)).toBe(0.5);
	expect(DensityTexture.CoverageOfLevel(near, 50)).toBe(0.5);
});

it('en los estilos lineales el 2 % y el 30 % mantienen la razón de 15 a 1, salvo por la cuantización', () => {
	const style = DensityTexture.StyleOf(9);
	const low = DensityTexture.CoverageOfLevel(style, DensityTexture.LevelOf(0.02));
	const high = DensityTexture.CoverageOfLevel(style, DensityTexture.LevelOf(0.3));
	expect(Math.abs(high / low - 15) < 0.5).toBe(true);
});

describe('DensityTexture: atenuado según habitantes por km²');

it('desde 1.000 habitantes por km² no atenúa y hasta 1 atenúa del todo', () => {
	expect(DensityTexture.PopulationFactor(9156 * 5, 5)).toBe(1);
	expect(DensityTexture.PopulationFactor(1000, 1)).toBe(1);
	expect(DensityTexture.PopulationFactor(10, 10)).toBe(0);
	expect(DensityTexture.PopulationFactor(0, 25)).toBe(0);
});

it('en el medio la escala es logarítmica: 31,6 hab/km² es la mitad', () => {
	expect(Math.abs(DensityTexture.PopulationFactor(31.6228, 1) - 0.5) < 0.001).toBe(true);
	expect(Math.abs(DensityTexture.PopulationFactor(100, 1) - 2 / 3) < 0.001).toBe(true);
});

it('con los partidos de Buenos Aires (censo 2022): Lanús lleno, Tandil a la mitad, Pila casi vacío', () => {
	expect(DensityTexture.PopulationFactor(460081, 50.25)).toBe(1);
	const tandil = DensityTexture.PopulationFactor(144678, 4855.25);
	expect(tandil > 0.45 && tandil < 0.52).toBe(true);
	const pila = DensityTexture.PopulationFactor(4615, 3452.19);
	expect(pila > 0 && pila < 0.06).toBe(true);
});

it('sin superficie conocida no atenúa', () => {
	expect(DensityTexture.PopulationFactor(500, undefined)).toBe(1);
	expect(DensityTexture.PopulationFactor(500, null)).toBe(1);
	expect(DensityTexture.PopulationFactor(500, 0)).toBe(1);
	expect(DensityTexture.PopulationFactor(undefined, 5)).toBe(1);
});

it('la cobertura crece con el nivel en todos los estilos', () => {
	DensityTexture.STYLES.forEach((style) => {
		for (let level = 2; level <= DensityTexture.LEVELS; level++) {
			expect(DensityTexture.CoverageOfLevel(style, level) > DensityTexture.CoverageOfLevel(style, level - 1)).toBe(true);
		}
	});
});

it('la clase de patrón se arma y se lee de vuelta', () => {
	expect(DensityTexture.ClassOf('cs12', 7)).toBe('cs12_d7');
	expect(DensityTexture.ParseClass('cs12_d7')).toEqual({ cs: 'cs12', level: 7 });
});

it('PackColor respeta el orden de bytes y el opacity', () => {
	expect(DensityTexture.PackColor('#102030', 1, true)).toBe(0xFF302010);
	expect(DensityTexture.PackColor('#102030', 1, false)).toBe(0x102030FF);
	expect(DensityTexture.PackColor('#102030', 0.5, true) >>> 24).toBe(128);
});

it('la cantidad de puntos da la cobertura pedida y es al menos uno si hay cobertura', () => {
	expect(DensityTexture.DotCount(0, 2)).toBe(0);
	expect(DensityTexture.DotCount(0.0000001, 3)).toBe(1);
	expect(DensityTexture.DotCount(0.5, 1)).toBe(Math.round(-Math.log(0.5) * 256 * 256));
	expect(DensityTexture.DotCount(0.2, 4)).toBe(Math.round(-Math.log(0.8) * 256 * 256 / 4));
});

it('desde el zoom 12 el punto es circular y antes es cuadrado', () => {
	const shapes = [1, 6, 7, 11, 12, 21].map(zoom => DensityTexture.StyleOf(zoom).Shape);
	const square = DensityTexture.SQUARE;
	const circle = DensityTexture.CIRCLE;
	expect(shapes).toEqual([square, square, square, square, circle, circle]);
});

it('el punto cuadrado ocupa todo su lado y el circular de 5 px deja libres las cuatro esquinas', () => {
	expect(DensityTexture.DotOffsets(DensityTexture.SQUARE, 3).length).toBe(9);
	const circle = DensityTexture.DotOffsets(DensityTexture.CIRCLE, 5);
	const has = (dx, dy) => circle.some(o => o.dx === dx && o.dy === dy);
	expect(circle.length).toBe(21);
	expect([has(0, 0), has(4, 0), has(0, 4), has(4, 4)]).toEqual([false, false, false, false]);
	expect([has(2, 0), has(0, 2), has(2, 2), has(4, 2), has(2, 4)]).toEqual([true, true, true, true, true]);
});

// mulberry32: un congruencial simple repite posiciones en pares (x, y) consecutivos y falsea la cobertura.
function seededRandom() {
	let state = 12345;
	return () => {
		state = (state + 0x6D2B79F5) >>> 0;
		let t = state;
		t = Math.imul(t ^ (t >>> 15), t | 1);
		t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
		return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
	};
}

it('Fill pinta puntos cuadrados del lado pedido', () => {
	const pixels = new Uint32Array(64 * 64);
	DensityTexture.Fill(pixels, 64, DensityTexture.DotOffsets(DensityTexture.SQUARE, 3), 1, 7, () => 0.5);
	const painted = [];
	pixels.forEach((value, index) => { if (value === 7) { painted.push(index); } });
	expect(painted.length).toBe(9);
	expect(painted[0]).toBe(32 * 64 + 32);
});

it('Fill pinta puntos circulares con la forma pedida', () => {
	const pixels = new Uint32Array(16 * 16);
	DensityTexture.Fill(pixels, 16, DensityTexture.DotOffsets(DensityTexture.CIRCLE, 5), 1, 7, () => 0.25);
	expect(pixels.filter(p => p === 7).length).toBe(21);
	expect(pixels[4 * 16 + 4]).toBe(0);
	expect(pixels[4 * 16 + 6]).toBe(7);
	expect(pixels[6 * 16 + 6]).toBe(7);
});

it('Fill hace reaparecer del otro lado los puntos que pasan el borde', () => {
	const pixels = new Uint32Array(8 * 8);
	DensityTexture.Fill(pixels, 8, DensityTexture.DotOffsets(DensityTexture.SQUARE, 3), 1, 7, () => 0.99);
	expect(pixels.filter(p => p === 7).length).toBe(9);
	expect(pixels[7 * 8 + 7]).toBe(7);
	expect(pixels[0]).toBe(7);
	expect(pixels[8 + 1]).toBe(7);
});

it('Fill con la cantidad de puntos de una cobertura la alcanza, incluso con superposición', () => {
	DensityTexture.STYLES.forEach((style) => {
		const size = DensityTexture.SIZE;
		const pixels = new Uint32Array(size * size);
		const coverage = DensityTexture.CoverageOfLevel(style, 50);
		const offsets = DensityTexture.DotOffsets(style.Shape, style.Dot);
		DensityTexture.Fill(pixels, size, offsets, DensityTexture.DotCount(coverage, offsets.length), 7, seededRandom());
		const painted = pixels.filter(p => p === 7).length / pixels.length;
		expect(Math.abs(painted - coverage) < coverage * 0.05).toBe(true);
	});
});

it('Fill sin puntos no pinta nada', () => {
	const pixels = new Uint32Array(1000);
	DensityTexture.Fill(pixels, 10, DensityTexture.DotOffsets(DensityTexture.SQUARE, 2), 0, 7, Math.random);
	expect(pixels.filter(p => p === 7).length).toBe(0);
});

it('Resolve genera una sola vez por clave y usa la caché que se le da', () => {
	let created = 0;
	const create = () => { created++; return 'data:' + created; };
	const cacheA = {};
	const cacheB = {};
	const styleA = DensityTexture.StyleOf(3);
	const styleB = DensityTexture.StyleOf(9);
	expect(DensityTexture.Resolve(cacheA, styleA, 10, '#ff0000', 1, create)).toBe('data:1');
	expect(DensityTexture.Resolve(cacheA, styleA, 10, '#ff0000', 1, create)).toBe('data:1');
	expect(DensityTexture.Resolve(cacheA, styleA, 11, '#ff0000', 1, create)).toBe('data:2');
	expect(DensityTexture.Resolve(cacheA, styleB, 10, '#ff0000', 1, create)).toBe('data:3');
	expect(DensityTexture.Resolve(cacheB, styleA, 10, '#ff0000', 1, create)).toBe('data:4');
});

describe('Trama de densidad: patrones por entidad y caché por indicador');

function fakeO2() {
	const made = [];
	return {
		made: made,
		pattern(w, h, build) {
			const pattern = { w: w, h: h, id: null, images: [], attr(name, value) { pattern.id = value; return pattern; } };
			build({ image(url, iw, ih) { pattern.images.push({ url: url, w: iw, h: ih }); return { style() {} }; } });
			made.push(pattern);
			return pattern;
		},
		attr() { return '7'; }
	};
}

function metricWithOpacity(opacity) {
	setupWindow();
	const metric = new ActiveMetric(makeMetricProperties({}));
	metric.CurrentOpacity = () => opacity;
	return metric;
}

function withFakeTextures(body) {
	let created = 0;
	const original = DensityTexture.CreateDataUrl;
	DensityTexture.CreateDataUrl = () => { created++; return 'data:t' + created; };
	try {
		body(() => created);
	} finally {
		DensityTexture.CreateDataUrl = original;
	}
}

it('PatternMaker arma un patrón del tamaño de la tesela con la textura dada, o vacío sin textura', () => {
	const o2 = fakeO2();
	new PatternMaker(13, 12, 1).CreatePattern(o2, { dataUrl: 'data:x' });
	new PatternMaker(13, 12, 1).CreatePattern(o2, { dataUrl: null });
	expect(o2.made[0].images).toEqual([{ url: 'data:x', w: 256 * 32, h: 256 * 32 }]);
	expect(o2.made[1].images).toEqual([]);
});

it('la proporción de una entidad es valor sobre total y 0 sin total', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
	expect(composer.proportionOf({ Value: 2, Total: 100 })).toBe(0.02);
	expect(composer.proportionOf({ Value: '40', Total: '100' })).toBe(0.4);
	expect(composer.proportionOf({ Value: 5, Total: 0 })).toBe(0);
	expect(composer.proportionOf({ Value: 5, Total: null })).toBe(0);
});

it('dos entidades de la misma categoría con distinta proporción quedan con clases distintas', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
	const low = composer.patternClassOf(13, 5, null, { Value: 2, Total: 100 });
	const high = composer.patternClassOf(13, 5, null, { Value: 40, Total: 100 });
	expect(low !== high).toBe(true);
	expect(low.indexOf('cs5_d')).toBe(0);
	expect(composer.patternClassOf(11, 5, null, { Value: 40, Total: 100 })).toBe('cs5');
});

it('crea un patrón por cada clase usada, con el color de su categoría y sin repetir texturas', () => {
	withFakeTextures((created) => {
		const composer = new AbstractSvgComposer({}, metricWithOpacity(0.8));
		const labels = [{ cs: 'cs1', fillColor: '#ff0000' }, { cs: 'cs2', fillColor: '#00ff00' }];
		const o2 = fakeO2();
		const used = ['cs1_d3', 'cs2_d3', 'cs1_d0'];
		composer.appendPatterns(o2, labels, 13, 12, 1, used);
		composer.appendPatterns(o2, labels, 13, 12, 2, used);
		expect(created()).toBe(2);
		expect(o2.made.map(p => p.id)).toEqual(['p7_cs1_d3', 'p7_cs2_d3', 'p7_cs1_d0', 'p7_cs1_d3', 'p7_cs2_d3', 'p7_cs1_d0']);
		expect(o2.made[2].images).toEqual([]);
	});
});

it('las clases en uso se leen de las entidades de un svg dibujado', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
	const styles = ['fill: url(#p7_cs1_d3);', 'fill: url(#p7_cs1_d3);', 'fill: url(#p7_cs2_d9);', null];
	const svg = { querySelectorAll() { return styles.map(style => ({ getAttribute() { return style; } })); } };
	expect(composer.patternClassesInUse(svg)).toEqual(['cs1_d3', 'cs2_d9']);
});

it('dos indicadores no comparten texturas aunque tengan igual densidad y color', () => {
	withFakeTextures(() => {
		const labels = [{ cs: 'cs1', fillColor: '#ff0000' }];
		const o2 = fakeO2();
		new AbstractSvgComposer({}, metricWithOpacity(1)).appendPatterns(o2, labels, 13, 12, 1, ['cs1_d3']);
		new AbstractSvgComposer({}, metricWithOpacity(1)).appendPatterns(o2, labels, 13, 12, 1, ['cs1_d3']);
		expect(o2.made.map(p => p.images[0].url)).toEqual(['data:t1', 'data:t2']);
	});
});

describe('Trama de densidad: disponibilidad y propagación');

function metricWithVariables(variables) {
	setupWindow();
	const metric = new ActiveMetric(makeMetricProperties({}));
	const levels = metric.properties.Versions[0].Levels;
	levels[0].Variables = variables;
	levels[0].SelectedVariableIndex = 0;
	return metric;
}

it('se ofrece solo para variables normalizadas que no son brechas ni por superficie', () => {
	const captions = (variable) => metricWithVariables([variable]).getValidPatterns().map(p => p.Caption);
	expect(captions(makeVariable({ HasTotals: true, NormalizationScale: 100 })).indexOf('Densidad') >= 0).toBe(true);
	expect(captions(makeVariable({ HasTotals: false })).indexOf('Densidad') >= 0).toBe(false);
	expect(captions(makeVariable({ HasTotals: true, IsGap: true })).indexOf('Densidad') >= 0).toBe(false);
	expect(captions(makeVariable({ HasTotals: true, Normalization: 'M' })).indexOf('Densidad') >= 0).toBe(false);
});

it('una variable que no la admite dibuja con su trama propia aunque tenga elegida la densidad', () => {
	const variable = makeVariable({ HasTotals: false, Pattern: 0, CustomPattern: 13 });
	expect(metricWithVariables([variable]).GetPattern()).toBe(0);
});

it('elegir una trama la aplica a las demás variables, series y niveles; las que no la admiten quedan como estaban', () => {
	const normalized = makeVariable({ HasTotals: true, Pattern: 0, CustomPattern: '' });
	const other = makeVariable({ HasTotals: true, Pattern: 0, CustomPattern: '' });
	const absolute = makeVariable({ HasTotals: false, Pattern: 0, CustomPattern: '' });
	const metric = metricWithVariables([normalized, other, absolute]);
	metric.ApplyPatternToAll(13);
	expect(normalized.CustomPattern).toBe(13);
	expect(other.CustomPattern).toBe(13);
	expect(absolute.CustomPattern).toBe('');
	metric.ApplyPatternToAll(0);
	expect(normalized.CustomPattern).toBe('');
	expect(other.CustomPattern).toBe('');
});

it('solo se ofrece para porcentajes: otras escalas de normalización no', () => {
	const offered = (variable) => metricWithVariables([variable]).getValidPatterns().some(p => p.Caption === 'Densidad');
	expect(offered(makeVariable({ HasTotals: true, NormalizationScale: 100 }))).toBe(true);
	expect(offered(makeVariable({ HasTotals: true, NormalizationScale: 1000 }))).toBe(false);
	expect(offered(makeVariable({ HasTotals: true, NormalizationScale: 1000000 }))).toBe(false);
	expect(offered(makeVariable({ HasTotals: true, NormalizationScale: 1 }))).toBe(false);
});

it('solo se ofrece en datasets de geografías (tipo D), no en ubicaciones ni en zonas propias', () => {
	const variable = () => makeVariable({ HasTotals: true, NormalizationScale: 100 });
	['D', 'L', 'S'].forEach((type) => {
		const metric = metricWithVariables([variable()]);
		metric.properties.Versions[0].Levels[0].Dataset.Type = type;
		const offered = metric.getValidPatterns().some(p => p.Caption === 'Densidad');
		expect(offered).toBe(type === 'D');
	});
});

it('una variable con densidad preconfigurada en un dataset que no es D se dibuja con trama plena', () => {
	const variable = makeVariable({ HasTotals: true, NormalizationScale: 100, Pattern: 13, CustomPattern: '' });
	const metric = metricWithVariables([variable]);
	metric.properties.Versions[0].Levels[0].Dataset.Type = 'L';
	expect(metric.GetPattern()).toBe(0);
});

it('elegir densidad no la aplica a variables de niveles que no son de geografías', () => {
	const geography = makeVariable({ HasTotals: true, NormalizationScale: 100, Pattern: 0, CustomPattern: '' });
	const metric = metricWithVariables([geography]);
	const version = metric.properties.Versions[0];
	const zones = makeVariable({ HasTotals: true, NormalizationScale: 100, Pattern: 0, CustomPattern: '' });
	version.Levels.push(Object.assign({}, version.Levels[0], { Dataset: Object.assign({}, version.Levels[0].Dataset, { Type: 'S' }), Variables: [zones] }));
	metric.ApplyPatternToAll(13);
	expect(geography.CustomPattern).toBe(13);
	expect(zones.CustomPattern).toBe('');
});

describe('Trama de densidad: borde de las entidades');

it('el borde mide la mitad y es la mitad de opaco que en las demás tramas con relleno', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(0.8));
	expect(composer.resolveStrokeWidth(12, 13)).toBe(composer.resolveStrokeWidth(12, 11) * 0.5);
	expect(composer.resolveStrokeWidth(16, 13)).toBe(composer.resolveStrokeWidth(16, 11) * 0.5);
	expect(composer.strokeOpacityFor(13)).toBe(0.4);
	expect(composer.strokeOpacityFor(11)).toBe(0.8);
});

it('el svg de la tesela y los estilos por categoría usan ese borde', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
	const attributes = {};
	const svg = { style: {}, setAttributeNS(ns, name, value) { attributes[name] = value; } };
	globalThis.document = { createElementNS() { return svg; } };
	composer.CreateSVG(256, 256, 12, 13, 1, {});
	expect(svg.style.strokeOpacity).toBe(0.5);
	expect(svg.style.strokeWidth).toBe(composer.resolveStrokeWidth(12, 13) * 32 + 'px');
});

it('el estilo de la textura sigue el zoom de la tesela y se cachea por estilo', () => {
	const calls = [];
	const original = DensityTexture.CreateDataUrl;
	DensityTexture.CreateDataUrl = (style) => { calls.push(style.Dot); return 'data:' + style.Dot; };
	try {
		const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
		const labels = [{ cs: 'cs1', fillColor: '#ff0000' }];
		const o2 = fakeO2();
		[3, 9, 14, 3].forEach(zoom => composer.appendPatterns(o2, labels, 13, zoom, 1, ['cs1_d3']));
		expect(calls).toEqual([2, 3, 4]);
		expect(o2.made.map(p => p.images[0].url)).toEqual(['data:2', 'data:3', 'data:4', 'data:2']);
	} finally {
		DensityTexture.CreateDataUrl = original;
	}
});

describe('Tramas simples y múltiples');

it('densidad y semáforo son las tramas múltiples; las demás, las simples', () => {
	const metric = metricWithVariables([makeVariable({ HasTotals: true, NormalizationScale: 100 })]);
	expect(metric.getValidMultiplePatterns().map(p => p.Caption)).toEqual(['Densidad', 'Semáforo']);
	const simple = metric.getValidSimplePatterns().map(p => p.Caption);
	expect(simple.slice(0, 4)).toEqual(['Pleno', 'Contorno', 'Cañería', 'Diagonal']);
	expect(simple.indexOf('Semáforo')).toBe(-1);
	expect(metric.getValidPatterns().map(p => p.Caption).slice(-2)).toEqual(['Densidad', 'Semáforo']);
});

it('las variables que no admiten densidad tampoco ofrecen semáforo: conteos simples y ubicaciones', () => {
	expect(metricWithVariables([makeVariable({ HasTotals: false, IsSimpleCount: true })]).getValidMultiplePatterns()).toEqual([]);
	const locations = metricWithVariables([makeVariable({ HasTotals: true, NormalizationScale: 100 })]);
	locations.properties.Versions[0].Levels[0].Dataset.Type = 'L';
	expect(locations.getValidMultiplePatterns()).toEqual([]);
});

describe('Trama de densidad preconfigurada en el servidor');

it('una variable con densidad como trama base la usa si admite totales', () => {
	const variable = makeVariable({ HasTotals: true, Pattern: 13, CustomPattern: '' });
	expect(metricWithVariables([variable]).GetPattern()).toBe(13);
});

it('si la variable ya no admite densidad, la trama base 13 se dibuja plena', () => {
	const variable = makeVariable({ HasTotals: false, Pattern: 13, CustomPattern: '' });
	expect(metricWithVariables([variable]).GetPattern()).toBe(0);
	const gap = makeVariable({ HasTotals: true, IsGap: true, Pattern: 13, CustomPattern: 13 });
	expect(metricWithVariables([gap]).GetPattern()).toBe(0);
});

describe('Trama de densidad: clase según proporción y superficie');

it('la misma proporción baja de nivel en un elemento rural y no cambia en uno urbano', () => {
	const composer = new AbstractSvgComposer({}, metricWithOpacity(1));
	const element = { Value: 400, Total: 1000 };
	const urban = composer.patternClassOf(13, 5, null, element, 0.5);
	const noArea = composer.patternClassOf(13, 5, null, element, undefined);
	const town = composer.patternClassOf(13, 5, null, element, 30);
	const rural = composer.patternClassOf(13, 5, null, element, 1000);
	expect(urban).toBe(noArea);
	expect(DensityTexture.ParseClass(town).level < DensityTexture.ParseClass(urban).level).toBe(true);
	expect(DensityTexture.ParseClass(town).level > 0).toBe(true);
	expect(rural).toBe('cs5_d0');
});

it('la superficie del elemento sale de las propiedades de la geometría y falta en las zonas propias', () => {
	setupWindow();
	const composer = new DataShapeComposer({}, new ActiveMetric(makeMetricProperties({})));
	expect(composer.areaKm2Of({ properties: { areaKm2: 12.5 } })).toBe(12.5);
	expect(composer.areaKm2Of({})).toBe(null);
});

describe('Trama de densidad: conservación al cambiar de nivel');

it('al cambiar de nivel la variable del nuevo nivel conserva la densidad elegida', () => {
	const departments = makeVariable({ HasTotals: true, NormalizationScale: 100, Pattern: 0, CustomPattern: '' });
	const tracts = makeVariable({ HasTotals: true, NormalizationScale: 100, Pattern: 0, CustomPattern: '' });
	const metric = metricWithVariables([departments]);
	const version = metric.properties.Versions[0];
	version.Levels.push(Object.assign({}, version.Levels[0], { Variables: [tracts], SelectedVariableIndex: 0 }));
	metric.ApplyPatternToAll(13);
	version.SelectedLevelIndex = 1;
	expect(metric.GetPattern()).toBe(13);
});
