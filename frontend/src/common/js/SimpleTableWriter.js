// Excel de una tabla plana: encabezados, filas con los números como números y, al final, la fuente.
export default {
	/**
	 * @param columns [{ caption, isNumber }]
	 * @param rows filas en el orden en que se ven; los valores sin dato van en null
	 */
	async download(fileName, columns, rows, footer) {
		// ExcelJS es grande: se carga recién al exportar.
		const ExcelJS = (await import(/* webpackChunkName: "exceljs" */ 'exceljs')).default;
		const workbook = new ExcelJS.Workbook();
		const sheet = workbook.addWorksheet('Datos');
		sheet.addRow(columns.map((column) => column.caption)).font = { bold: true };
		rows.forEach((row) => sheet.addRow(row));
		columns.forEach(function (column, index) {
			sheet.getColumn(index + 1).width = columnWidth(column);
		});
		if (footer) {
			sheet.addRow([]);
			sheet.addRow([footer]);
		}
		const content = await workbook.xlsx.writeBuffer();
		saveFile(content, fileName + '.xlsx');
	}
};

function columnWidth(column) {
	if (column.isNumber) {
		return 18;
	}
	return 40;
}

function saveFile(content, fileName) {
	const link = document.createElement('a');
	link.href = URL.createObjectURL(new Blob([content]));
	link.download = fileName;
	link.click();
	URL.revokeObjectURL(link.href);
}
