import color from '@/common/framework/color';

export default DensityTexture;

// Texturas de la trama «Densidad»: puntos al azar sobre un mosaico del tamaño de la tesela, en cantidad creciente
// con la proporción de cada entidad (valor sobre total), hasta el 50 % de la superficie para que las capas
// superpuestas se vean intercaladas. El tamaño y la forma del punto dependen del zoom.
function DensityTexture() {
}

DensityTexture.SIZE = 256;

// Cantidad de densidades distintas: cada una es una textura propia, así que se cuantiza la proporción.
DensityTexture.LEVELS = 50;

// El borde de los polígonos se afina y se aclara en esta trama: con el ancho y la opacidad normales, el borde de
// una entidad de densidad baja domina sobre sus pocos puntos.
DensityTexture.BORDER_WIDTH_FACTOR = 0.5;
DensityTexture.BORDER_OPACITY_FACTOR = 0.5;

DensityTexture.SQUARE = 'square';
DensityTexture.CIRCLE = 'circle';

// Estilos por franja de zoom. El de zoom bajo cubre poco y con curva plana (exponente menor a 1): con pocos
// píxeles por entidad, una cobertura alta teñiría todo el mapa y una lineal haría invisibles a las proporciones
// bajas. Los otros son lineales: el 100 % cubre la mitad y el 15 % cubre el 7,5 %. Desde el zoom 12 el punto
// mide 5 px y como cuadrado se lee como una grilla de bloques: allí es circular.
DensityTexture.STYLES = [
	{ Id: 'a', MaxZoom: 6, Dot: 2, Shape: DensityTexture.SQUARE, MaxCoverage: 0.04, Exponent: 0.6 },
	{ Id: 'b', MaxZoom: 11, Dot: 3, Shape: DensityTexture.SQUARE, MaxCoverage: 0.5, Exponent: 1 },
	{ Id: 'c', MaxZoom: Infinity, Dot: 4, Shape: DensityTexture.CIRCLE, MaxCoverage: 0.5, Exponent: 1 }
];

DensityTexture.StyleOf = function (zoom) {
	for (var n = 0; n < DensityTexture.STYLES.length; n++) {
		if (zoom <= DensityTexture.STYLES[n].MaxZoom) {
			return DensityTexture.STYLES[n];
		}
	}
	return DensityTexture.STYLES[DensityTexture.STYLES.length - 1];
};

// Los niveles se reparten con raíz cuadrada de la proporción: con el atenuado por habitantes, las proporciones
// efectivas llegan a décimas de por mil, y una escala lineal de 50 pasos las redondearía todas a cero o a uno.
DensityTexture.LEVEL_EXPONENT = 0.5;

// Habitantes por km² desde los cuales el área no atenúa los puntos (el servidor ya llama «denso» a un elemento de
// más de 1.000) y hasta los cuales se atenúa del todo. Los 135 partidos de Buenos Aires (censo 2022) van de 1,3
// a 9.156, con mediana cerca de 12: la escala es logarítmica porque abarca cuatro órdenes de magnitud.
DensityTexture.FULL_POPULATION_DENSITY = 1000;
DensityTexture.EMPTY_POPULATION_DENSITY = 1;

// Factor entre 0 y 1 según los habitantes por km² de un elemento (la base de la normalización sobre su
// superficie). Sin superficie conocida no atenúa.
DensityTexture.PopulationFactor = function (total, areaKm2) {
	var people = Number(total);
	var area = Number(areaKm2);
	if (!(area > 0) || isNaN(people)) {
		return 1;
	}
	var density = people / area;
	if (density >= DensityTexture.FULL_POPULATION_DENSITY) {
		return 1;
	}
	if (density <= DensityTexture.EMPTY_POPULATION_DENSITY) {
		return 0;
	}
	var span = Math.log(DensityTexture.FULL_POPULATION_DENSITY / DensityTexture.EMPTY_POPULATION_DENSITY);
	return Math.log(density / DensityTexture.EMPTY_POPULATION_DENSITY) / span;
};

// Nivel de densidad (0 a LEVELS) de una proporción entre 0 y 1, igual en todos los zooms para que las clases de
// las entidades no cambien al acercarse. Toda proporción positiva tiene al menos nivel 1.
DensityTexture.LevelOf = function (proportion) {
	if (!(proportion > 0)) {
		return 0;
	}
	var scaled = Math.pow(Math.min(1, proportion), DensityTexture.LEVEL_EXPONENT) * DensityTexture.LEVELS;
	return Math.max(1, Math.round(scaled));
};

// Fracción de la superficie pintada de un nivel con un estilo.
DensityTexture.CoverageOfLevel = function (style, level) {
	var exponent = style.Exponent / DensityTexture.LEVEL_EXPONENT;
	return style.MaxCoverage * Math.pow(level / DensityTexture.LEVELS, exponent);
};

// Clase de patrón de una categoría con un nivel: «cs12_d7».
DensityTexture.ClassOf = function (cs, level) {
	return cs + '_d' + level;
};

DensityTexture.ParseClass = function (patternClass) {
	var at = patternClass.lastIndexOf('_d');
	return { cs: patternClass.substring(0, at), level: parseInt(patternClass.substring(at + 2), 10) };
};

DensityTexture.IsLittleEndian = function () {
	return new Uint8Array(new Uint32Array([1]).buffer)[0] === 1;
};

// Un píxel RGBA como entero de 32 bits en el orden de bytes de la plataforma.
DensityTexture.PackColor = function (colorHex, opacity, littleEndian) {
	var parts = color.ParseColorParts(colorHex);
	var alpha = Math.round(Math.max(0, Math.min(1, opacity)) * 255);
	if (littleEndian) {
		return ((alpha << 24) | (parts[2] << 16) | (parts[1] << 8) | parts[0]) >>> 0;
	}
	return ((parts[0] << 24) | (parts[1] << 16) | (parts[2] << 8) | alpha) >>> 0;
};

// Píxeles de un punto, como desplazamientos desde la esquina del cuadrado de lado dot que lo contiene. El círculo
// toma los píxeles cuyo centro cae dentro del disco de diámetro dot.
DensityTexture.DotOffsets = function (shape, dot) {
	var offsets = [];
	var radius = dot / 2;
	for (var dy = 0; dy < dot; dy++) {
		for (var dx = 0; dx < dot; dx++) {
			var include = true;
			if (shape === DensityTexture.CIRCLE) {
				var fromCenterX = dx + 0.5 - radius;
				var fromCenterY = dy + 0.5 - radius;
				include = fromCenterX * fromCenterX + fromCenterY * fromCenterY <= radius * radius;
			}
			if (include) {
				offsets.push({ dx: dx, dy: dy });
			}
		}
	}
	return offsets;
};

// Cantidad de puntos al azar que dan esa cobertura. Como los puntos se superponen, la cobertura real es
// 1 - exp(-n * píxeles del punto / área); se despeja n para que el 50 % pintado sea el 50 % y no el 39 %.
DensityTexture.DotCount = function (coverage, dotPixels) {
	if (!(coverage > 0)) {
		return 0;
	}
	var area = DensityTexture.SIZE * DensityTexture.SIZE;
	return Math.max(1, Math.round(-Math.log(1 - coverage) * area / dotPixels));
};

// Pinta count puntos con la forma de dotOffsets en posiciones al azar de un mosaico de lado size. Los que pasan
// el borde reaparecen del otro lado, para que el mosaico repetido no deje costuras. random devuelve números en
// [0, 1).
DensityTexture.Fill = function (pixels, size, dotOffsets, count, packedColor, random) {
	for (var n = 0; n < count; n++) {
		var x0 = Math.floor(random() * size);
		var y0 = Math.floor(random() * size);
		for (var i = 0; i < dotOffsets.length; i++) {
			var x = (x0 + dotOffsets[i].dx) % size;
			var y = (y0 + dotOffsets[i].dy) % size;
			pixels[y * size + x] = packedColor;
		}
	}
};

DensityTexture.CreateDataUrl = function (style, level, colorHex, opacity) {
	var size = DensityTexture.SIZE;
	var canvas = document.createElement('canvas');
	canvas.width = size;
	canvas.height = size;
	var context = canvas.getContext('2d');
	var image = context.createImageData(size, size);
	var pixels = new Uint32Array(image.data.buffer);
	var packed = DensityTexture.PackColor(colorHex, opacity, DensityTexture.IsLittleEndian());
	var dotOffsets = DensityTexture.DotOffsets(style.Shape, style.Dot);
	var count = DensityTexture.DotCount(DensityTexture.CoverageOfLevel(style, level), dotOffsets.length);
	DensityTexture.Fill(pixels, size, dotOffsets, count, packed, Math.random);
	context.putImageData(image, 0, 0);
	return canvas.toDataURL('image/png');
};

// Devuelve la textura de la caché dada, generándola la primera vez. La caché es de quien la pasa (una por
// indicador agregado al mapa): con una global, dos capas con la misma densidad y color pintarían los mismos
// puntos y no se verían intercaladas.
DensityTexture.Resolve = function (cache, style, level, colorHex, opacity, create) {
	var key = style.Id + level + '|' + colorHex + '|' + opacity;
	if (!(key in cache)) {
		cache[key] = create(style, level, colorHex, opacity);
	}
	return cache[key];
};
