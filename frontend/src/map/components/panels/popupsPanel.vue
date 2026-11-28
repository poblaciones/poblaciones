<template>
	<div>
		<WorkMetadata ref="showFuente" :backgroundColor="backgroundColor" />
		<ClippingMetadata ref="showClippingMetadata" :backgroundColor="backgroundColor" />
		<BasemapMetadata ref="showBasemapMetadata" :backgroundColor="backgroundColor" />
		<CompareMetadata ref="showCompareMetadata" :backgroundColor="backgroundColor" />
		<MetricDownload ref="showMetricDownload" :backgroundColor="backgroundColor" />
		<AnnotationItem ref="showAnnotationItem" :backgroundColor="backgroundColor" />
		<AnnotationsLogin ref="showAnnotationsLogin" :backgroundColor="backgroundColor" />
		<CommentSend ref="showCommentSend" :backgroundColor="backgroundColor" />
		<ListConfig ref="showListConfig" :backgroundColor="backgroundColor" />
		<ImportItems ref="showImportItems" :backgroundColor="backgroundColor" />
		<ExportItems ref="showExportItems" :backgroundColor="backgroundColor" />
		<ConfirmAction ref="showConfirmAction" :backgroundColor="backgroundColor" />
		<BlockEdit ref="showBlockEdit" :backgroundColor="backgroundColor" />
		<BoundaryDownload ref="showBoundaryDownload" :backgroundColor="backgroundColor" />
		<Embedding ref="showEmbedding" :backgroundColor="backgroundColor" />
		<BoundaryCustomize ref="showBoundaryCustomize" :backgroundColor="backgroundColor" />
		<MetricCustomize ref="showCustomize" :backgroundColor="backgroundColor" />
		<AddMetric ref="addMetric" :backgroundColor="backgroundColor" />
		<TableView ref="showTableView" />

		<Tour ref="showTour"></Tour>

		<AddMetric2 ref="addMetric2" :backgroundColor="backgroundColor" />
	</div>
</template>

<script>
import WorkMetadata from '@/map/components/popups/workMetadata';
import ClippingMetadata from '@/map/components/popups/clippingMetadata';
import BasemapMetadata from '@/map/components/popups/basemapMetadata';
import CompareMetadata from '@/map/components/popups/compareMetadata';
import MetricCustomize from '@/map/components/popups/metricCustomize';
import AnnotationItem from '@/map/components/popups/annotationItem';
import AnnotationsLogin from '@/map/components/popups/annotationsLogin';
import CommentSend from '@/map/components/popups/commentSend';
import ListConfig from '@/map/components/popups/listConfig';
import ImportItems from '@/map/components/popups/importItems';
import ExportItems from '@/map/components/popups/exportItems';
import ConfirmAction from '@/map/components/popups/confirmAction';
import BlockEdit from '@/map/components/popups/blockEdit';
import BoundaryCustomize from '@/map/components/popups/boundaryCustomize';
import AddMetric2 from '@/map/components/popups/addMetric2';
import AddMetric from '@/map/components/popups/addMetric';
import MetricDownload from '@/map/components/popups/metricDownload';
import BoundaryDownload from '@/map/components/popups/boundaryDownload';
import Embedding from '@/map/components/popups/embedding';
import Tour from '@/map/components/popups/tour';
import TableView from '@/map/components/popups/tableView';

export default {
	name: 'popupsPanel',
	components: {
		BoundaryDownload,
		AddMetric,
		AddMetric2,
		AnnotationItem,
		AnnotationsLogin,
		CommentSend,
		ListConfig,
		ImportItems,
		ExportItems,
		ConfirmAction,
		BlockEdit,
		WorkMetadata,
		Tour,
		Embedding,
		ClippingMetadata,
		BasemapMetadata,
		CompareMetadata,
		BoundaryCustomize,
		MetricCustomize,
		MetricDownload,
		TableView,
	},
	props: [
		'backgroundColor',
	],
	mounted() {
		window.Popups.MetricDownload = this.$refs.showMetricDownload;
		window.Popups.BoundaryDownload = this.$refs.showBoundaryDownload;
		window.Popups.Embedding = this.$refs.showEmbedding;
		window.Popups.WorkMetadata = this.$refs.showFuente;
		window.Popups.ClippingMetadata = this.$refs.showClippingMetadata;
		window.Popups.BasemapMetadata = this.$refs.showBasemapMetadata;
		window.Popups.Tour = this.$refs.showTour;
		window.Popups.CompareMetadata = this.$refs.showCompareMetadata;
		window.Popups.BoundaryCustomize = this.$refs.showBoundaryCustomize;
		window.Popups.MetricCustomize = this.$refs.showCustomize;
		window.Popups.AnnotationItem = this.$refs.showAnnotationItem;
		window.Popups.AnnotationsLogin = this.$refs.showAnnotationsLogin;
		window.Popups.CommentSend = this.$refs.showCommentSend;
		window.Popups.ListConfig = this.$refs.showListConfig;
		window.Popups.ImportItems = this.$refs.showImportItems;
		window.Popups.ExportItems = this.$refs.showExportItems;
		window.Popups.ConfirmAction = this.$refs.showConfirmAction;
		window.Popups.BlockEdit = this.$refs.showBlockEdit;
		window.Popups.AddMetric = this.$refs.addMetric;
		window.Popups.TableView = this.$refs.showTableView;
	},
	methods: {

	},
};
// https://vuejs.org/v2/guide/transitions.html
</script>

<style scoped>

.fade-enter-active, .fade-leave-active {
	transition: opacity .35s
}
.fade-enter, .fade-leave-to /* .fade-leave-active below version 2.1.8 */ {
	opacity: 0
}

</style>
