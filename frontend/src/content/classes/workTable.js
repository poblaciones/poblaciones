// Convierte la respuesta de un indicador en columnas, filas y resúmenes.
import { formatNumber, formatPercent } from './formats';

/** «%», «‰» o el «cada N» de una variable normalizada. */
export function unitOf(table) {
	if (!table.IsNormalized) {
		return '';
	}
	if (table.Scale === 100) {
		return '%';
	}
	if (table.Scale === 1000) {
		return '‰';
	}
	if (table.Scale !== 1) {
		return 'cada ' + formatNumber(table.Scale);
	}
	return '';
}

export function writeValue(table, value) {
	if (value === null) {
		return 'sin dato';
	}
	let decimals = table.Decimals;
	if (table.IsNormalized && decimals < 1) {
		decimals = 1;
	}
	const unit = unitOf(table);
	if (unit === '') {
		return formatNumber(value, decimals);
	}
	return formatNumber(value, decimals) + ' ' + unit;
}

export function tableColumns(table) {
	const columns = [{ caption: table.LevelCaption, type: 'text' }];
	if (table.IsCategorical) {
		table.Categories.forEach(function (category) {
			columns.push({ caption: category.Caption + ' (%)', type: 'number', decimals: 1 });
		});
		return columns;
	}
	let caption = 'Resultado';
	if (unitOf(table) !== '') {
		caption = 'Resultado (' + unitOf(table) + ')';
	}
	columns.push({ caption: caption, type: 'number', decimals: Math.max(table.Decimals, 1) });
	if (table.IsNormalized) {
		columns.push({ caption: table.DataCaption || 'Cantidad', type: 'number', decimals: 2 });
		columns.push({ caption: table.NormalizationCaption || 'Base', type: 'number', decimals: 2 });
	}
	return columns;
}

export function tableCells(table, caption, row) {
	if (table.IsCategorical) {
		const sum = row.Counts.reduce((total, count) => total + count, 0);
		return [caption].concat(row.Counts.map((count) => shareOf(count, sum)));
	}
	const cells = [caption, row.Value];
	if (table.IsNormalized) {
		cells.push(row.Amount, row.Base);
	}
	return cells;
}

function shareOf(count, sum) {
	if (sum > 0) {
		return count / sum * 100;
	}
	return null;
}

/** Tarjeta del total del país. */
export function totalSummary(table) {
	if (!table.Total) {
		return null;
	}
	if (table.IsCategorical) {
		const sum = table.Total.Counts.reduce((total, count) => total + count, 0);
		return table.Categories.map((category, index) => ({
			label: category.Caption,
			value: formatPercent(shareOf(table.Total.Counts[index], sum))
		}));
	}
	let detail = '';
	if (table.IsNormalized) {
		detail = formatNumber(table.Total.Amount, 2) + ' de ' + formatNumber(table.Total.Base, 2);
	}
	return [{ label: detail, value: writeValue(table, table.Total.Value) }];
}

/** Máximo, promedio simple y mínimo entre los ítems. */
export function extremesSummary(table) {
	const rows = table.Rows.filter((row) => !table.IsCategorical && row.Value !== null);
	if (rows.length === 0) {
		return null;
	}
	const sorted = rows.slice().sort((a, b) => b.Value - a.Value);
	const average = rows.reduce((total, row) => total + row.Value, 0) / rows.length;
	const highest = sorted[0];
	const lowest = sorted[sorted.length - 1];
	return [
		{ label: 'Máximo: ' + highest.Caption, value: writeValue(table, highest.Value) },
		{ label: 'Promedio simple', value: writeValue(table, average) },
		{ label: 'Mínimo: ' + lowest.Caption, value: writeValue(table, lowest.Value) }
	];
}
