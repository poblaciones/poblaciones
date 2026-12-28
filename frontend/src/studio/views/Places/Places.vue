<template>
	<div class="md-layout">
		<div class="md-layout-item md-size-100 sections" role="tablist">
			<md-button v-for="item in sections" :key="item.Id" role="tab" :aria-selected="String(item.Id === section)"
								 :class="{ 'md-raised md-primary': item.Id === section }" @click="section = item.Id">{{ item.Caption }}</md-button>
		</div>
		<div class="md-layout-item md-size-100">
			<levels v-if="section === 'levels'"></levels>
			<measures v-else-if="section === 'measures'"></measures>
			<editions v-else-if="section === 'editions'"></editions>
			<calculation v-else-if="section === 'calculation'"></calculation>
			<place-check v-else></place-check>
		</div>
	</div>
</template>

<script>
import Levels from './Levels';
import Measures from './Measures';
import Editions from './Editions';
import Calculation from './Calculation';
import PlaceCheck from './PlaceCheck';

export default {
	name: 'Places',
	components: { Levels, Measures, Editions, Calculation, PlaceCheck },
	data() {
		return {
			section: this.$route.query.section || 'levels',
			sections: [
				{ Id: 'levels', Caption: 'Niveles' },
				{ Id: 'measures', Caption: 'Medidas' },
				{ Id: 'editions', Caption: 'Ediciones' },
				{ Id: 'calculation', Caption: 'Recalcular' },
				{ Id: 'check', Caption: 'Comprobar un lugar' }
			]
		};
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.sections {
		display: flex;
		flex-wrap: wrap;
		border-bottom: 1px solid #ddd;
		margin-bottom: 12px;
	}
</style>
