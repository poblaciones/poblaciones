/** Cuántas series tienen datos en cada año. */
export function seriesByYear(timeline) {
	const byYear = new Map(timeline.Years.map((year) => [year, []]));
	for (const series of timeline.Series) {
		for (const year of new Set(series.Editions.map((edition) => edition.Year))) {
			byYear.get(year).push(series);
		}
	}
	return byYear;
}

/** Los años que se ofrecen en el inicio: el primero, el último y los que reúnen más series. */
export function highlightedYears(timeline, count) {
	if (timeline.Years.length <= count) {
		return timeline.Years;
	}
	const byYear = seriesByYear(timeline);
	const first = timeline.Years[0];
	const last = timeline.Years[timeline.Years.length - 1];
	const others = timeline.Years.slice(1, -1)
		.sort((one, other) => byYear.get(other).length - byYear.get(one).length)
		.slice(0, count - 2);
	return [first, ...others.sort((one, other) => one - other), last];
}

// Un primer año muy anterior al resto va aparte del eje, para no comprimir los demás.
const ISOLATED_GAP = 50;
const ISOLATED_POSITION = 3;
const AXIS_START = 9;
const AXIS_END = 97;

/** Devuelve la función que ubica un año en el eje, de 0 a 100. */
export function axisOf(years) {
	const isIsolated = years.length > 2 && years[1] - years[0] > ISOLATED_GAP;
	let start = years[0];
	if (isIsolated) {
		start = years[1];
	}
	const span = Math.max(1, years[years.length - 1] - start);
	return function (year) {
		if (isIsolated && year === years[0]) {
			return ISOLATED_POSITION;
		}
		return AXIS_START + (year - start) / span * (AXIS_END - AXIS_START);
	};
}
