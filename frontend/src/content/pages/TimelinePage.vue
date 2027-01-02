<template>
	<div v-if="timeline">
		<div class="ct-wrap ct-section">
			<h1>Línea de tiempo</h1>
			<p v-if="year === null" class="ct-message">Todavía no hay datos fechados.</p>
			<template v-else>
				<div ref="years" class="ct-years" role="group" aria-label="Elegir un año">
					<button v-for="option in yearOptions" :key="option.year" type="button" :aria-pressed="String(option.year === year)"
						:class="{ 'ct-current': option.year === year }" :aria-label="option.year + ': ' + option.label" @click="select(option.year)">
						<i v-for="color in option.colors" :key="color" :style="{ background: color }"></i>
						<span>{{ option.year }}</span>
					</button>
				</div>
				<p class="ct-timeline-summary">
					<span aria-live="polite">{{ summary }}</span>
					<label>Comparar con
						<select v-model="against">
							<option :value="null">ningún año</option>
							<option v-for="other in otherYears" :key="other" :value="other">{{ other }}</option>
						</select>
					</label>
				</p>
			</template>
		</div>

		<section v-if="works.length > 0" class="ct-wrap">
			<div class="ct-grid">
				<WorkCard v-for="work in works" :key="work.Id" :work="work" />
			</div>
		</section>

		<section v-if="multiEdition.length > 0" class="ct-wrap ct-section">
			<h2>Series con más de una edición</h2>
			<div class="ct-series-panel">
				<ShowMore v-slot="{ visible }" :items="multiEdition" :initial="20">
					<div v-for="series in visible" :key="series.id" class="ct-series">
						<router-link :to="series.path">{{ series.caption }}</router-link>
						<svg viewBox="0 0 100 10" preserveAspectRatio="none" aria-hidden="true">
							<path d="M0 5H100" stroke="#cbd8dd" vector-effect="non-scaling-stroke"></path>
							<path :d="series.dots" :stroke="series.color" stroke-width="13" stroke-linecap="round" vector-effect="non-scaling-stroke"></path>
						</svg>
						<small>{{ series.years }}</small>
					</div>
				</ShowMore>
			</div>
		</section>
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { paletteOf } from '../classes/palette';
import { scrollToShow } from '../classes/strip';
import { seriesByYear, axisOf } from '../classes/timeline';
import WorkCard from '../components/WorkCard.vue';
import DataLoading from '../components/DataLoading.vue';
import ShowMore from '../components/ShowMore.vue';

export default {
	name: 'TimelinePage',
	components: { DataLoading, ShowMore, WorkCard },
	mixins: [pageTitle],
	data() {
		return { timeline: null, year: null, against: null, title: 'Línea de tiempo' };
	},
	computed: {
		byYear() {
			return seriesByYear(this.timeline);
		},
		yearOptions() {
			return this.timeline.Years.map((year) => {
				const series = this.byYear.get(year);
				const colors = [...new Set(series.map((item) => paletteOf(item.Palette).medio))];
				return { year: year, colors: colors, label: countOfSeries(series.length) };
			});
		},
		otherYears() {
			return this.timeline.Years.filter((year) => year !== this.year);
		},
		selectedSeries() {
			const series = this.byYear.get(this.year) || [];
			if (this.against === null) {
				return series;
			}
			return series.filter((item) => item.Editions.some((edition) => edition.Year === this.against));
		},
		summary() {
			if (this.against === null) {
				return countOfSeries(this.selectedSeries.length) + ' con datos en ' + this.year + '.';
			}
			return countOfSeries(this.selectedSeries.length) + ' con datos en ' + this.year + ' y en ' + this.against + '.';
		},
		works() {
			const ids = new Set();
			for (const series of this.selectedSeries) {
				for (const edition of series.Editions) {
					if (edition.Year === this.year || edition.Year === this.against) {
						ids.add(edition.WorkId);
					}
				}
			}
			return this.timeline.Works.filter((work) => ids.has(work.Id));
		},
		multiEdition() {
			const position = axisOf(this.timeline.Years);
			return this.timeline.Series.map((series) => {
				const years = [...new Set(series.Editions.map((edition) => edition.Year))].sort((one, other) => one - other);
				return {
					id: series.Id,
					caption: series.Caption,
					color: paletteOf(series.Palette).medio,
					path: '/cartografia/' + series.Editions[series.Editions.length - 1].WorkId,
					dots: years.map((year) => 'M' + position(year) + ' 5h0.01').join(''),
					years: years.join(', '),
					count: years.length
				};
			}).filter((series) => series.count > 1);
		}
	},
	created() {
		Api.getTimeline().then((timeline) => {
			this.timeline = timeline;
			this.year = this.initialYear(timeline.Years);
			this.$nextTick(this.showSelectedYear);
		});
	},
	methods: {
		initialYear(years) {
			const asked = Number(this.$route.query.anio);
			if (years.includes(asked)) {
				return asked;
			}
			if (years.length === 0) {
				return null;
			}
			return years[years.length - 1];
		},
		// El más reciente está al final y puede quedar fuera de la vista.
		showSelectedYear() {
			const rail = this.$refs.years;
			if (rail) {
				const button = rail.querySelector('.ct-current');
				rail.scrollLeft = scrollToShow(rail, { left: button.offsetLeft - rail.offsetLeft, width: button.offsetWidth });
			}
		},
		select(year) {
			this.year = year;
			if (this.against === year) {
				this.against = null;
			}
		}
	}
};

function countOfSeries(count) {
	if (count === 1) {
		return '1 serie';
	}
	return count + ' series';
}
</script>
