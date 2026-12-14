<template>
	<div style="width: 100%;">

		<div class="thinScroll" style="overflow-y: auto">
			<div v-if="clipping.Region.Summary" v-show="!clipping.Region.Summary.Empty" class="mp-surface mp-surface--padded"
					 style="padding-bottom: 11px; margin-bottom: 0px; border-radius: unset!important ">
				<Clipping :clipping="clipping" :frame="frame" v-show="showPopulationTotals" />
				<div v-if="metrics.length > 0" style="height: 0.2rem;"></div>
				<template v-for="group in groups">
					<MetricItem :metric="group.leader" :members="group.members" :metrics="metrics" :clipping="clipping"
											:key="group.leader.uid" v-if="group.leader.IsLocked" />
				</template>
				<draggable v-model="propGroups" @end="itemMoved" handle=".dragHandle">
					<transition-group name="fade">
						<template v-for="group in groups">
							<MetricItem :metric="group.leader" :members="group.members" :clipping="clipping" :metrics="metrics"
													:key="group.leader.uid" v-if="!group.leader.IsLocked" />
						</template>
					</transition-group>
				</draggable>
			</div>
		</div>
	</div>
</template>

<script>
import MetricItem from './metricItem';
import Clipping from '@/map/components/widgets/summary/clipping';
import draggable from 'vuedraggable';
import arr from '@/common/framework/arr';
import MetricGroups from '@/map/classes/MetricGroups';

export default {
	name: 'summaryPanel',
	components: {
		MetricItem,
		Clipping,
		draggable
	},
	props: [
		'clipping',
		'frame',
		'config',
		'work',
		'user',
		'toolbarStates',
		'metrics'
	],
	data() {
		return {
			propGroups: MetricGroups.Build(this.metrics),
			so: null,
			back: null
		};
		},
	computed: {
		// Cada indicador con varias variables mostradas es un solo elemento del panel, y se arrastra entero.
		groups() {
			return MetricGroups.Build(this.metrics);
		},
		Embedded() {
			return window.Embedded;
		},
		showPopulationTotals() {
			if (!this.Embedded.Active) {
				return true;
			}
			return !window.SegMap.Clipping.FrameHasNoClipping();
		}
	},
	mounted() {
	},
	methods: {
		itemMoved(evt) {
			if (evt.oldIndex !== evt.newIndex) {
				window.SegMap.ChangeGroupIndex(evt.oldIndex, evt.newIndex);
			}
		},
		showSeparatorLine(item) {
			if (this.isFirst(item)) {
				return this.showPopulationTotals;
			} else {
				return !item.IsLocked;
			}
		},
		isFirst(item) {
			return this.metrics[0] === item;
		},
		removeMetric(index) {
			arr.RemoveAt(this.metrics, index);
		},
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
