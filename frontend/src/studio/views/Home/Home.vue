<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>

		<div v-if="summary" class="md-layout-item md-size-100">
			<div class="storage">
				<div>Espacio usado por videos e imágenes: {{ usedText }} de {{ maximumText }}</div>
				<md-progress-bar md-mode="determinate" :md-value="usedPercent" :class="{ 'md-accent': summary.Storage.IsAlmostFull }"></md-progress-bar>
				<div v-if="summary.Storage.IsAlmostFull" class="warning">
					Queda poco espacio. Al llegar al tope no se admiten videos nuevos.
				</div>
			</div>

			<p v-if="summary.Pending.length === 0">No hay elementos pendientes.</p>
			<div v-for="group in summary.Pending" :key="group.Key" class="pendingGroup">
				<div class="md-subheading">{{ group.Caption }} ({{ group.Items.length }})</div>
				<ul>
					<li v-for="item in group.Items" :key="item.Id">
						<router-link :to="linkFor(group, item)">{{ item.Caption }}</router-link>
					</li>
				</ul>
			</div>
		</div>
	</div>
</template>

<script>
import { formatBytes } from '../../classes/fileReading';

export default {
	name: 'Home',
	data() {
		return {
			summary: null
		};
	},
	computed: {
		usedText() {
			return formatBytes(this.summary.Storage.UsedBytes);
		},
		maximumText() {
			return formatBytes(this.summary.Storage.MaximumBytes);
		},
		usedPercent() {
			return Math.min(100, 100 * this.summary.Storage.UsedBytes / this.summary.Storage.MaximumBytes);
		}
	},
	mounted() {
		var loc = this;
		this.$refs.invoker.doMessage('Obteniendo resumen', window.Db, window.Db.GetSummary).then(function (summary) {
			loc.summary = summary;
		});
	},
	methods: {
		linkFor(group, item) {
			if (group.Key === 'newsDrafts') {
				return { path: '/news', query: { id: item.Id } };
			}
			if (group.Key === 'pageDrafts') {
				return { path: '/pages', query: { id: item.Id } };
			}
			if (group.Key === 'calculationPending') {
				return { path: '/places', query: { section: 'calculation' } };
			}
			if (group.Key === 'slideProposals') {
				return { path: '/slides' };
			}
			if (group.Key === 'measureProposals') {
				return { path: '/places', query: { section: 'measures', id: item.Id } };
			}
			return { path: '/videos', query: { id: item.Id } };
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.storage {
		max-width: 600px;
		margin: 16px 0 24px 0;
	}

	.warning {
		color: #c62828;
		margin-top: 4px;
	}

	.pendingGroup {
		margin-bottom: 16px;
	}
</style>
