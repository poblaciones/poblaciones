<template>
	<div class="ct-wrap ct-section">
		<h1 class="ct-search-title">Resultados para <strong>{{ text }}</strong></h1>
		<DataLoading v-if="!result" fills-page />
		<p v-else-if="isEmpty" class="ct-message">No se encontraron resultados.</p>
		<template v-else>
			<section v-if="result.Places.length > 0">
				<h2>Lugares</h2>
				<ShowMore v-slot="{ visible }" :key="'places-' + text" :items="result.Places">
					<ul class="ct-plain-list">
						<li v-for="place in visible" :key="place.Id">
							<router-link :to="'/lugar/' + place.Id">{{ place.Caption }}</router-link> <span class="ct-soft">{{ place.Description }}</span>
						</li>
					</ul>
				</ShowMore>
			</section>
			<section v-if="result.People.length > 0">
				<h2>Autores e instituciones</h2>
				<p class="ct-people">
					<router-link v-for="person in result.People" :key="person.Type + person.Slug" :to="personPath(person)">{{ person.Caption }}</router-link>
				</p>
			</section>
			<section v-if="result.Figures.length > 0">
				<h2>Cifras de {{ result.Figures[0].PlaceCaption }}</h2>
				<div class="ct-comparisons">
					<router-link v-for="(figure, index) in result.Figures" :key="index" class="ct-summary-card" :to="'/lugar/' + figure.PlaceId">
						<h4>{{ figure.Label }}, {{ figure.Edition }}</h4>
						<p><strong>{{ write(figure) }}</strong></p>
					</router-link>
				</div>
			</section>
			<PlaceVideographies v-if="result.Places.length > 0" :key="result.Places[0].Id" :place-id="Number(result.Places[0].Id)" />
			<section v-if="result.Indicators.length > 0">
				<h2>Indicadores</h2>
				<ShowMore v-slot="{ visible }" :key="'indicators-' + text" :items="result.Indicators">
					<ul class="ct-plain-list">
						<li v-for="indicator in visible" :key="indicator.Id">
							<a :href="address(indicator.Url)" target="_blank" rel="noopener">{{ indicator.Caption }}</a> <span class="ct-soft">{{ indicator.Editions }}</span>
						</li>
					</ul>
				</ShowMore>
			</section>
			<section v-if="result.Works.length > 0">
				<h2>Cartografías</h2>
				<div class="ct-grid"><WorkCard v-for="work in result.Works" :key="work.Id" :work="work" /></div>
			</section>
			<section v-if="result.Videos.length > 0">
				<h2>Videos</h2>
				<div class="ct-grid"><VideoCard v-for="video in result.Videos" :key="video.Id" :video="video" /></div>
			</section>
		</template>
	</div>
</template>

<script>
import { recordUsage } from '@/common/framework/usageEvents';
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import { personPath, writeFigure } from '../classes/searchLinks';
import WorkCard from '../components/WorkCard.vue';
import VideoCard from '../components/VideoCard.vue';
import PlaceVideographies from '../components/PlaceVideographies.vue';
import ShowMore from '../components/ShowMore.vue';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'SearchPage',
	components: { DataLoading, WorkCard, VideoCard, PlaceVideographies, ShowMore },
	mixins: [pageTitle],
	data() {
		return { text: this.$route.query.q || '', result: null };
	},
	computed: {
		title() {
			return 'Resultados para ' + this.text;
		},
		isEmpty() {
			return Object.values(this.result).every((group) => group.length === 0);
		}
	},
	watch: {
		// La página se identifica por su dirección sin parámetros: otra búsqueda la reutiliza.
		'$route.query.q'(text) {
			if (this.$route.name === 'search' && text && text !== this.text) {
				this.text = text;
				this.search();
			}
		}
	},
	created() {
		this.search();
	},
	methods: {
		search() {
			this.result = null;
			if (this.text !== '') {
				const text = this.text;
				Api.search(text, false).then((result) => {
					if (text === this.text) {
						this.result = result;
						const found = Object.values(result).reduce((total, group) => total + group.length, 0);
						recordUsage({ t: 'search', q: text, found: found, origin: 'site' });
					}
				});
			}
		},
		personPath(person) {
			return personPath(person);
		},
		write(figure) {
			return writeFigure(figure);
		},
		address(url) {
			return window.host + url;
		}
	}
};
</script>
