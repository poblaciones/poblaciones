import { formatBytes } from '../../classes/fileReading';

const times = { property: 'Times', caption: 'Veces', sortType: 'number' };
const searchColumns = [{ property: 'q', caption: 'Búsqueda' }, { property: 'originText', caption: 'Origen' }, times];

const PAGE_NAMES = {
	home: 'Inicio', place: 'Ficha de lugar', placeList: 'Tabla de lugares', work: 'Cartografía', boundary: 'Delimitación',
	video: 'Video', videos: 'Videos', topic: 'Tema', search: 'Resultados de búsqueda', catalog: 'Catálogo',
	timeline: 'Línea de tiempo', news: 'Novedades', author: 'Autoría', institution: 'Institución'
};

const ORIGIN_NAMES = { site: 'Sitio', viewer: 'Visor' };

export function pageName(name) {
	return PAGE_NAMES[name] || name;
}

function withOrigin(row) {
	return Object.assign({ originText: ORIGIN_NAMES[row.origin] || row.origin }, row);
}

/** Cada solapa de estadísticas reúne una o más tablas. */
export const TABS = [
	{
		caption: 'Páginas',
		tables: [
			{ key: 'PageTypes', title: 'Por tipo de página', columns: [{ property: 'typeText', caption: 'Tipo' }, times],
				row: (row) => Object.assign({ typeText: pageName(row.page) }, row) },
			{ key: 'Pages', title: 'Por dirección', columns: [{ property: 'path', caption: 'Dirección' }, times] }
		]
	},
	{
		caption: 'Videos y videografías',
		tables: [
			{
				key: 'Videos', title: 'Videos', columns: [
					{ property: 'Caption', caption: 'Video' },
					{ property: 'Plays', caption: 'Reproducciones', sortType: 'number' },
					{ property: 'Halves', caption: 'Hasta la mitad', sortType: 'number' },
					{ property: 'Ends', caption: 'Hasta el final', sortType: 'number' },
					{ property: 'Bytes', caption: 'Tráfico estimado', sortType: 'number', value: (row) => formatBytes(row.Bytes) }
				],
				row: (row) => Object.assign({}, row, { Plays: Number(row.Plays), Halves: Number(row.Halves),
					Ends: Number(row.Ends), Bytes: Number(row.Bytes) })
			},
			{
				key: 'Videographies', title: 'Videografías', columns: [
					{ property: 'Place', caption: 'Lugar' },
					{ property: 'topic', caption: 'Tema' },
					{ property: 'Plays', caption: 'Reproducciones', sortType: 'number' },
					{ property: 'Halves', caption: 'Hasta la mitad', sortType: 'number' },
					{ property: 'Ends', caption: 'Hasta el final', sortType: 'number' }
				]
			}
		]
	},
	{
		caption: 'Lugares y años',
		tables: [
			{ key: 'Places', title: 'Fichas más consultadas', columns: [{ property: 'Place', caption: 'Lugar' }, times] },
			{ key: 'Years', title: 'Años elegidos', columns: [{ property: 'edition', caption: 'Año' }, times] }
		]
	},
	{
		caption: 'Láminas',
		tables: [
			{
				key: 'Slides', title: 'Láminas del inicio', columns: [
					{ property: 'Text', caption: 'Lámina' },
					{ property: 'Shown', caption: 'Veces mostrada', sortType: 'number' },
					{ property: 'Clicks', caption: 'Clics', sortType: 'number' }
				]
			}
		]
	},
	{
		caption: 'Búsquedas',
		tables: [
			{ key: 'Searches', title: 'Más frecuentes', columns: searchColumns, row: withOrigin },
			{ key: 'EmptySearches', title: 'Sin resultados', columns: searchColumns, row: withOrigin }
		]
	},
	{
		caption: 'Hacia el visor',
		tables: [
			{ key: 'MapOpenings', title: 'Desde qué página se abre el mapa', columns: [{ property: 'fromText', caption: 'Página' }, times],
				row: (row) => Object.assign({ fromText: pageName(row.from) }, row) }
		]
	}
];
