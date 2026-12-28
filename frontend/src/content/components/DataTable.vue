<template>
	<div class="ct-table-box">
		<div class="ct-table-scroll">
			<table class="ct-table">
				<thead>
					<tr>
						<th v-for="(column, index) in columns" :key="index" scope="col" :aria-sort="ariaSort(index)">
							<button type="button" @click="sortBy(index)">{{ column.caption }} <i aria-hidden="true">{{ arrow(index) }}</i></button>
						</th>
					</tr>
				</thead>
				<tbody>
					<tr v-if="total" class="ct-total">
						<template v-for="(column, index) in columns">
							<th v-if="index === 0" :key="index" scope="row">{{ total[index] }}</th>
							<td v-else :key="index">{{ write(column, total[index]) }}</td>
						</template>
					</tr>
					<tr v-for="row in visibleRows" :key="row.id">
						<template v-for="(column, index) in columns">
							<th v-if="index === 0" :key="index" scope="row">
								<router-link v-if="row.link" :to="row.link">{{ row.cells[index] }}</router-link>
								<template v-else>{{ row.cells[index] }}</template>
							</th>
							<td v-else :key="index" :style="barStyle(index, row.cells[index])">
								<span v-if="row.cells[index] === null" class="ct-soft">sin dato</span>
								<template v-else>{{ write(column, row.cells[index]) }}</template>
							</td>
						</template>
					</tr>
				</tbody>
			</table>
		</div>
		<div class="ct-actions">
			<template v-if="rows.length > visibleCount">
				<button type="button" class="ct-button ct-light" @click="showMore">Mostrar más</button>
				<span class="ct-soft">{{ visibleCount }} de {{ rows.length }}</span>
			</template>
			<button type="button" class="ct-button ct-light ct-export" @click="exportToExcel">Exportar a Excel</button>
		</div>
	</div>
</template>

<script>
import SimpleTableWriter from '@/common/js/SimpleTableWriter';
import { formatNumber, formatPercent } from '../classes/formats';

const PAGE_SIZE = 30;

export default {
	name: 'DataTable',
	props: {
		// { caption, type: 'text' | 'number' | 'percent', decimals }
		columns: { type: Array, required: true },
		// { id, link, cells }
		rows: { type: Array, required: true },
		// Celdas de la fila fija, o null.
		total: { type: Array, default: null },
		fileName: { type: String, required: true },
		sourceText: { type: String, default: '' }
	},
	data() {
		return { sortColumn: 0, isAscending: true, visibleCount: PAGE_SIZE };
	},
	computed: {
		sortedRows() {
			const index = this.sortColumn;
			let direction = -1;
			if (this.isAscending) {
				direction = 1;
			}
			// Las filas sin dato quedan al final en los dos sentidos.
			const withData = this.rows.filter((row) => row.cells[index] !== null);
			withData.sort((a, b) => this.compare(a.cells[index], b.cells[index]) * direction);
			return withData.concat(this.rows.filter((row) => row.cells[index] === null));
		},
		visibleRows() {
			return this.sortedRows.slice(0, this.visibleCount);
		},
		sortMaximum() {
			let maximum = 0;
			this.rows.forEach((row) => {
				const value = row.cells[this.sortColumn];
				if (typeof value === 'number' && value > maximum) {
					maximum = value;
				}
			});
			return maximum;
		}
	},
	methods: {
		compare(a, b) {
			if (typeof a === 'number') {
				return a - b;
			}
			return String(a).localeCompare(String(b), 'es');
		},
		// El primer clic ordena los números de mayor a menor y los textos de la A a la Z.
		sortBy(index) {
			if (this.sortColumn === index) {
				this.isAscending = !this.isAscending;
			} else {
				this.sortColumn = index;
				this.isAscending = this.columns[index].type === 'text';
			}
		},
		ariaSort(index) {
			if (this.sortColumn !== index) {
				return null;
			}
			if (this.isAscending) {
				return 'ascending';
			}
			return 'descending';
		},
		arrow(index) {
			if (this.sortColumn !== index) {
				return '';
			}
			if (this.isAscending) {
				return '↑';
			}
			return '↓';
		},
		barStyle(index, value) {
			if (index !== this.sortColumn || value === null || this.sortMaximum <= 0) {
				return null;
			}
			return { '--share': (Math.max(value, 0) / this.sortMaximum * 100) + '%' };
		},
		write(column, value) {
			if (value === null || value === undefined) {
				return '';
			}
			if (column.type === 'percent') {
				return formatPercent(value);
			}
			if (column.type === 'number') {
				return formatNumber(value, column.decimals);
			}
			return value;
		},
		showMore() {
			this.visibleCount += PAGE_SIZE;
		},
		exportToExcel() {
			const columns = this.columns.map((column) => ({ caption: column.caption, isNumber: column.type !== 'text' }));
			const rows = this.sortedRows.map((row) => row.cells);
			if (this.total) {
				rows.unshift(this.total);
			}
			SimpleTableWriter.download(this.fileName, columns, rows, this.sourceText);
		}
	}
};
</script>
