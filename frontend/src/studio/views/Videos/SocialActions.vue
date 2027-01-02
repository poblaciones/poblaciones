<template>
	<div class="socialActions">
		<md-button v-for="network in availableNetworks" :key="network.key" class="md-raised" :title="'Copia el texto y abre ' + network.caption"
							 @click="publishIn(network)">
			<i :class="network.icon" aria-hidden="true"></i> {{ network.caption }}
		</md-button>
		<md-button v-if="replyText" @click="copyReply">
			<md-icon>content_copy</md-icon> Copiar la respuesta para X
		</md-button>
		<template v-if="file">
			<md-button @click="downloadFile">
				<md-icon>download</md-icon> Descargar el video para redes
			</md-button>
			<md-button v-if="canShareFile" @click="shareFile">
				<md-icon>share</md-icon> Compartir con otra aplicación
			</md-button>
		</template>
		<div v-if="notice" class="notice" role="status">{{ notice }}</div>
	</div>
</template>

<script>
import { downloadBlob } from '../../classes/fileReading';
import { addressOfVideo, publishedAddressOf, replaceLinkMarks } from '../../classes/linkMarks';
import { completeSocial, publishingAddress } from '../../classes/socialTexts';

const NETWORKS = [
	{ key: 'instagram', caption: 'Instagram', icon: 'fab fa-instagram' },
	{ key: 'facebook', caption: 'Facebook', icon: 'fab fa-facebook' },
	{ key: 'x', caption: 'X', icon: 'fab fa-twitter' }
];

/** Un botón por red: copia el texto y abre la página donde se publica. YouTube tiene su propia ventana. */
export default {
	name: 'SocialActions',
	props: {
		video: { type: Object, required: true },
		longVideo: { type: Object, default: null },
		// El video de calidad completa. Solo está mientras el zip sigue abierto: no se guarda en el servidor.
		file: { type: Blob, default: null }
	},
	data() {
		return { notice: '' };
	},
	computed: {
		social() {
			return completeSocial(this.video.Social);
		},
		availableNetworks() {
			return NETWORKS.filter((network) => this.textFor(network.key) !== '');
		},
		replyText() {
			return this.resolve(this.social.x.reply);
		},
		shareableFile() {
			return new File([this.file], this.video.Slug + '.mp4', { type: 'video/mp4' });
		},
		canShareFile() {
			return Boolean(navigator.canShare) && navigator.canShare({ files: [this.shareableFile] });
		}
	},
	methods: {
		resolve(text) {
			return replaceLinkMarks(text, addressOfVideo(window.mainHost, this.video), publishedAddressOf(window.mainHost, this.longVideo));
		},
		textFor(networkKey) {
			return this.resolve(this.social[networkKey].text);
		},
		publishIn(network) {
			const text = this.textFor(network.key);
			this.$clipboard(text);
			this.notice = 'El texto para ' + network.caption + ' quedó copiado.';
			window.open(publishingAddress(network.key, text), '_blank');
		},
		copyReply() {
			this.$clipboard(this.replyText);
			this.notice = 'La respuesta quedó copiada.';
		},
		downloadFile() {
			downloadBlob(this.file, this.video.Slug + '_redes.mp4');
		},
		// Algunas aplicaciones reciben el archivo e ignoran el texto: también queda copiado.
		shareFile() {
			const text = this.textFor('instagram') || this.textFor('facebook');
			this.$clipboard(text);
			this.notice = 'El texto también quedó copiado.';
			navigator.share({ files: [this.shareableFile], text: text }).catch((error) => {
				if (error.name !== 'AbortError') {
					this.notice = 'No se pudo compartir: ' + error.message;
				}
			});
		}
	}
};
</script>

<style scoped>
.socialActions {
	display: flex;
	flex-wrap: wrap;
	align-items: center;
	margin-top: 16px;
}

.socialActions .md-button {
	margin: 4px;
	text-transform: none;
}

.socialActions i {
	margin-right: 6px;
}

.notice {
	flex: 1 0 100%;
	padding: 4px;
	color: #2e7d32;
	font-size: 13px;
}
</style>
