<template>
	<aside v-if="hasItems" class="ct-recommendations" aria-label="Sugerencias">
		<h2>Sugerencias</h2>
		<div v-for="(part, position) in parts" :key="position" class="ct-recommendations-part">
			<template v-for="item in part">
				<VideoCard v-if="item.Kind === 'video'" :key="item.Key" :video="item.Data" compact />
				<VideographyCard v-else-if="item.Kind === 'videography'" :key="item.Key" :videography="item.Data" compact />
				<WorkCard v-else-if="item.Kind === 'work'" :key="item.Key" :work="item.Data" compact />
			</template>
		</div>
		<p v-if="hasOmitted" class="ct-soft">
			Se omitió lo visto en los últimos días.
			<button type="button" class="ct-link-button" @click="showSeen">Volver a proponerlo</button>
		</p>
	</aside>
</template>

<script>
import Api from '../classes/Api';
import { recentlySeenKeys } from '../classes/seen';
import VideoCard from './VideoCard.vue';
import WorkCard from './WorkCard.vue';
import VideographyCard from './VideographyCard.vue';

const SHOWN_PER_PART = 4;
// Lo elegido en cada página se conserva: al volver se encuentran las mismas sugerencias.
const chosenByPage = new Map();

export default {
	name: 'Suggestions',
	components: { VideoCard, WorkCard, VideographyCard },
	props: {
		page: { type: String, required: true },
		id: { type: Number, required: true }
	},
	data() {
		return { parts: [], omittedKeys: [] };
	},
	computed: {
		pageKey() {
			return this.page + '/' + this.id;
		},
		hasItems() {
			return this.parts.some((part) => part.length > 0) || this.hasOmitted;
		},
		hasOmitted() {
			return this.omittedKeys.length > 0;
		}
	},
	watch: {
		pageKey() {
			this.load();
		}
	},
	created() {
		this.load();
	},
	methods: {
		load() {
			const pageKey = this.pageKey;
			Api.getSuggestions(this.page, this.id).then((result) => {
				if (pageKey === this.pageKey) {
					this.candidates = result.Parts;
					if (!chosenByPage.has(pageKey)) {
						chosenByPage.set(pageKey, this.choose(recentlySeenKeys()));
					}
					this.apply(chosenByPage.get(pageKey));
				}
			});
		},
		choose(excludedKeys) {
			const excluded = new Set(excludedKeys);
			const omitted = [];
			const keys = this.candidates.map((part) => {
				const chosen = [];
				for (const item of part) {
					if (excluded.has(item.Key)) {
						omitted.push(item.Key);
					} else if (chosen.length < SHOWN_PER_PART) {
						chosen.push(item.Key);
					}
				}
				return chosen;
			});
			return { keys: keys, omitted: omitted };
		},
		apply(choice) {
			this.parts = this.candidates.map((part, position) => part.filter((item) => choice.keys[position].includes(item.Key)));
			this.omittedKeys = choice.omitted;
		},
		showSeen() {
			const choice = this.choose([]);
			chosenByPage.set(this.pageKey, choice);
			this.apply(choice);
		}
	}
};
</script>
