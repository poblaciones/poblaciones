<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog class="mp-dialog-md" :md-active.sync="activateDialog" :md-click-outside-to-close="true">
			<md-dialog-title>Cambios anteriores</md-dialog-title>
			<md-dialog-content>
				<p v-if="entries.length === 0">No hay cambios anteriores.</p>
				<md-table v-else>
					<md-table-row v-for="entry in entries" :key="entry.Id">
						<md-table-cell>{{ formatDateTime(entry.Date) }}</md-table-cell>
						<md-table-cell>{{ entry.UserName }}</md-table-cell>
						<md-table-cell>{{ captionOf(entry) }}</md-table-cell>
						<md-table-cell>
							<md-button class="md-primary" @click="restore(entry)">Restaurar</md-button>
						</md-table-cell>
					</md-table-row>
				</md-table>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="activateDialog = false">Cerrar</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import { formatDate } from '../classes/fileReading';

const CAPTION_COLUMNS = ['cvi_caption', 'cpa_caption', 'clk_caption', 'cvt_caption', 'crd_source'];

export default {
	name: 'HistoryPopup',
	data() {
		return {
			activateDialog: false,
			entries: []
		};
	},
	methods: {
		show(table, id) {
			var loc = this;
			this.entries = [];
			this.$refs.invoker.doMessage('Obteniendo cambios', window.Db, window.Db.GetHistory, table, id).then(function (entries) {
				loc.entries = entries;
				loc.activateDialog = true;
			});
		},
		formatDateTime(dateTime) {
			return formatDate(dateTime) + ' ' + dateTime.substring(11, 16);
		},
		captionOf(entry) {
			const previous = JSON.parse(entry.Previous);
			for (const column of CAPTION_COLUMNS) {
				if (previous[column]) {
					return previous[column];
				}
			}
			return '';
		},
		restore(entry) {
			var loc = this;
			if (!window.confirm('Se restaurará el contenido tal como estaba antes de ese cambio. ¿Continuar?')) {
				return;
			}
			this.$refs.invoker.doSave(window.Db, window.Db.RestoreHistory, entry.Id).then(function () {
				loc.activateDialog = false;
				loc.$emit('completed');
			});
		}
	}
};
</script>
