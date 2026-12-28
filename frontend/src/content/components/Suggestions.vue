<template>
	<!-- El marcador reserva la columna, para que el contenido principal no cambie de ancho al llegar las sugerencias. -->
	<aside v-if="isLoading" class="ct-recommendations" aria-busy="true" aria-label="Cargando sugerencias">
		<h2>Sugerencias</h2>
		<div class="ct-recommendations-part">
			<div v-for="position in placeholderCount" :key="position" class="ct-placeholder-card">
				<span class="ct-placeholder ct-placeholder-image"></span>
				<span class="ct-placeholder-lines">
					<span class="ct-placeholder"></span>
					<span class="ct-placeholder"></span>
				</span>
			</div>
		</div>
	</aside>
	<aside v-else-if="hasItems" class="ct-recommendations" aria-label="Sugerencias">
		<h2>Sugerencias</h2>
		<div v-for="(part, position) in parts" :key="position" class="ct-recommendations-part">
			<template v-for="item in part">
				<VideoCard v-if="item.Kind === 'video'" :key="item.Key" :video="item.Data" compact />
				<VideographyCard v-else-if="item.Kind === 'videography'" :key="item.Key" :videography="item.Data" compact />
				<WorkCard v-else-if="item.Kind === 'work'" :key="item.Key" :work="item.Data" compact />
			</template>
		</div>
		<p v-if="offersOmitted" class="ct-soft">
			Se omitió lo visto en los últimos días.
			<button type="button" class="ct-link-button" @click="showSeen">Volver a proponerlo</button>
		</p>
	</aside>
</template>

<script>
import Api from '../classes/Api';
import site from '../classes/site';
import { isAdministrator } from '../classes/account';
import { recentlySeenKeys } from '../classes/seen';
import VideoCard from './VideoCard.vue';
import WorkCard from './WorkCard.vue';
import VideographyCard from './VideographyCard.vue';

const SHOWN_PER_PART = 4;
const PLACEHOLDER_CARDS = 4;
// Lo recibido y lo elegido en cada página se conservan: al volver, o al cambiar de año en un lugar,
// se muestran las mismas sugerencias sin pedirlas de nuevo.
const candidatesByPage = new Map();
const chosenByPage = new Map();

export default {
	name: 'Suggestions',
	components: { VideoCard, WorkCard, VideographyCard },
	props: {
		page: { type: String, required: true },
		id: { type: Number, required: true }
	},
	data() {
		return { parts: [], omittedKeys: [], isLoading: false, placeholderCount: PLACEHOLDER_CARDS };
	},
	computed: {
		pageKey() {
			return this.page + '/' + this.id;
		},
		hasItems() {
			return this.parts.some((part) => part.length > 0) || this.offersOmitted;
		},
		// El aviso de lo omitido es para quien administra el sitio.
		offersOmitted() {
			return this.omittedKeys.length > 0 && isAdministrator(site.account);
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
			if (candidatesByPage.has(pageKey)) {
				this.isLoading = false;
				this.show(candidatesByPage.get(pageKey));
			} else {
				this.isLoading = true;
				Api.getSuggestions(this.page, this.id).then((result) => {
					candidatesByPage.set(pageKey, result.Parts);
					if (pageKey === this.pageKey) {
						this.show(result.Parts);
					}
				}).finally(() => {
					if (pageKey === this.pageKey) {
						this.isLoading = false;
					}
				});
			}
		},
		show(candidates) {
			this.candidates = candidates;
			if (!chosenByPage.has(this.pageKey)) {
				chosenByPage.set(this.pageKey, this.choose(recentlySeenKeys()));
			}
			this.apply(chosenByPage.get(this.pageKey));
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
