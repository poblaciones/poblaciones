<template>
	<NotFoundPage v-if="hasFailed" />
	<div v-else-if="person">
		<div class="ct-cover">
			<div class="ct-wrap">
				<h1>{{ person.Caption }}</h1>
				<p class="ct-people">
					<router-link v-for="institution in person.Institutions" :key="institution.Slug" :to="'/institucion/' + institution.Slug">{{ institution.Caption }}</router-link>
				</p>
			</div>
		</div>
		<div class="ct-wrap ct-section">
			<ViewSelector v-model="view" />
			<template v-if="view === 'types'">
				<section v-if="person.Works.length > 0">
					<h2>Cartografías</h2>
					<div class="ct-grid"><WorkCard v-for="work in person.Works" :key="work.Id" :work="work" /></div>
				</section>
				<section v-if="person.Videos.length > 0">
					<h2>Videos</h2>
					<div class="ct-grid"><VideoCard v-for="video in person.Videos" :key="video.Id" :video="video" /></div>
				</section>
				<section v-if="person.Metrics.length > 0">
					<h2>Indicadores</h2>
					<ShowMore v-slot="{ visible }" :items="person.Metrics" :initial="50">
						<ul class="ct-plain-list">
							<li v-for="metric in visible" :key="metric.Id + '-' + metric.WorkId">
								<router-link :to="'/cartografia/' + metric.WorkId">{{ metric.Caption }}</router-link>
							</li>
						</ul>
					</ShowMore>
				</section>
			</template>
			<div v-else class="ct-grid">
				<WorkCard v-for="work in person.Works" :key="'work' + work.Id" :work="work" />
				<VideoCard v-for="video in person.Videos" :key="'video' + video.Id" :video="video" />
			</div>
			<section v-if="person.Authors.length > 0">
				<h2>{{ authorsTitle }}</h2>
				<p class="ct-people">
					<router-link v-for="author in person.Authors" :key="author.Slug" :to="'/autor/' + author.Slug">{{ author.Caption }}</router-link>
				</p>
			</section>
		</div>
	</div>
	<DataLoading v-else fills-page />
</template>

<script>
import Api from '../classes/Api';
import pageTitle from '../classes/pageTitle';
import WorkCard from '../components/WorkCard.vue';
import VideoCard from '../components/VideoCard.vue';
import ViewSelector from '../components/ViewSelector.vue';
import { readViewPreference } from '../classes/viewPreference';
import NotFoundPage from './NotFoundPage.vue';
import DataLoading from '../components/DataLoading.vue';
import ShowMore from '../components/ShowMore.vue';

export default {
	name: 'PersonPage',
	components: { ShowMore, DataLoading, WorkCard, VideoCard, ViewSelector, NotFoundPage },
	mixins: [pageTitle],
	data() {
		return {
			slug: this.$route.params.slug,
			isAuthor: this.$route.name === 'author',
			person: null,
			view: readViewPreference(),
			hasFailed: false
		};
	},
	computed: {
		title() {
			if (this.person) {
				return this.person.Caption;
			}
			return '';
		},
		authorsTitle() {
			if (this.isAuthor) {
				return 'Publica con';
			}
			return 'Personas';
		}
	},
	created() {
		let request;
		if (this.isAuthor) {
			request = Api.getAuthor(this.slug);
		} else {
			request = Api.getInstitution(this.slug);
		}
		request.then((person) => {
			this.person = person;
		}).catch((error) => {
			this.hasFailed = true;
			throw error;
		});
	},
	activated() {
		this.view = readViewPreference();
	}
};
</script>
