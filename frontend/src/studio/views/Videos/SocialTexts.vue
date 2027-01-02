<template>
	<div>
		<section-help>
			Textos para publicar el video en cada red. «{enlace_video}» y «{enlace_video_largo}» se reemplazan por las direcciones
			al copiarlos; sin un video largo publicado, se omite el renglón que lo menciona.
		</section-help>

		<div class="md-subheading">YouTube</div>
		<mp-simple-text label="Título" v-model="social.youtube.title" />
		<text-counter :value="social.youtube.title.length" :limit="limits.youtubeTitle" />
		<mp-simple-text label="Descripción" :multiline="true" :rows="6" v-model="social.youtube.description" />
		<text-counter :value="byteLength(resolve(social.youtube.description))" :limit="limits.youtubeDescription" unit="bytes" />
		<mp-simple-text label="Etiquetas" helper="Separadas por comas" v-model="tagsText" />
		<text-counter :value="tagsLength(social.youtube.tags)" :limit="limits.youtubeTags" />

		<div class="md-subheading network">Instagram</div>
		<mp-simple-text label="Texto" :multiline="true" :rows="4" v-model="social.instagram.text" />
		<text-counter :value="resolve(social.instagram.text).length" :limit="limits.instagram" />

		<div class="md-subheading network">Facebook</div>
		<mp-simple-text label="Texto" :multiline="true" :rows="4" v-model="social.facebook.text" />

		<div class="md-subheading network">X</div>
		<mp-simple-text label="Texto" :multiline="true" :rows="3" v-model="social.x.text" />
		<text-counter :value="weightedLength(resolve(social.x.text))" :limit="limits.x" />
		<mp-simple-text label="Respuesta" helper="Se publica como respuesta. Por lo general, los créditos." :multiline="true" :rows="2"
										v-model="social.x.reply" />
		<text-counter :value="weightedLength(resolve(social.x.reply))" :limit="limits.x" />

		<social-actions v-if="video.Id" :video="video" :longVideo="longVideo"></social-actions>
	</div>
</template>

<script>
import SectionHelp from '../../components/SectionHelp';
import SocialActions from './SocialActions';
import TextCounter from './TextCounter';
import { publishedAddressOf, addressOfVideo, replaceLinkMarks } from '../../classes/linkMarks';
import { byteLength, INSTAGRAM_LIMIT, splitTags, tagsLength, weightedLength, X_LIMIT, YOUTUBE_DESCRIPTION_BYTES, YOUTUBE_TAGS_LIMIT,
	YOUTUBE_TITLE_LIMIT } from '../../classes/socialTexts';

export default {
	name: 'SocialTexts',
	components: { SectionHelp, SocialActions, TextCounter },
	props: {
		// El resultado de completeSocial(), que se edita en el lugar.
		social: { type: Object, required: true },
		video: { type: Object, required: true },
		longVideo: { type: Object, default: null }
	},
	data() {
		return {
			tagsText: this.social.youtube.tags.join(', '),
			limits: {
				youtubeTitle: YOUTUBE_TITLE_LIMIT, youtubeDescription: YOUTUBE_DESCRIPTION_BYTES, youtubeTags: YOUTUBE_TAGS_LIMIT,
				instagram: INSTAGRAM_LIMIT, x: X_LIMIT
			}
		};
	},
	watch: {
		tagsText(text) {
			this.social.youtube.tags = splitTags(text);
		}
	},
	methods: {
		byteLength,
		tagsLength,
		weightedLength,
		resolve(text) {
			return replaceLinkMarks(text, addressOfVideo(window.mainHost, this.video), publishedAddressOf(window.mainHost, this.longVideo));
		}
	}
};
</script>

<style scoped>
.network {
	margin-top: 24px;
}
</style>
