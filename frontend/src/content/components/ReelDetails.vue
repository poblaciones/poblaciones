<template>
	<div class="ct-reel-details">
		<div class="ct-reel-actions">
			<button type="button" :class="{ 'ct-current': hasLiked }" :aria-pressed="String(hasLiked)" aria-label="Me gusta" @click="toggleLike">
				<svg viewBox="0 0 24 24" aria-hidden="true" stroke="currentColor" stroke-width="1.8" stroke-linejoin="round">
					<path d="M12 20.3S3.5 15.4 3.5 9.3A4.6 4.6 0 0 1 12 6.9a4.6 4.6 0 0 1 8.5 2.4c0 6.1-8.5 11-8.5 11z" />
				</svg>
				<span>{{ likesCaption }}</span>
			</button>
			<button type="button" aria-label="Compartir" @click="share">
				<svg viewBox="0 0 24 24" aria-hidden="true" fill="currentColor">
					<path d="M14 5l7.5 7-7.5 7v-4.3C8.5 14.7 5 16.3 2.5 19.5 3.3 14.5 6.5 10 14 9.2z" />
				</svg>
				<span>{{ shareCaption }}</span>
			</button>
		</div>
		<div class="ct-reel-caption">
			<button v-if="author" type="button" class="ct-reel-author" @click="openAuthor">
				<span class="ct-reel-avatar">
					<svg v-if="isVideography" viewBox="0 0 24 24" aria-hidden="true" fill="currentColor">
						<path d="M12 2a7 7 0 0 0-7 7c0 5 7 13 7 13s7-8 7-13a7 7 0 0 0-7-7zm0 9.5a2.5 2.5 0 1 1 0-5 2.5 2.5 0 0 1 0 5z" />
					</svg>
					<img v-else-if="avatarImage" :src="avatarImage" alt="">
					<template v-else>{{ initial }}</template>
				</span>
				<strong>{{ author.Caption }}</strong>
			</button>
			<button type="button" class="ct-reel-title" @click="$emit('leave')">{{ title }}</button>
		</div>
	</div>
</template>

<script>
import Api from '../classes/Api';
import { loadInstitutionImage } from '../classes/institutionImages';
import { isLiked, rememberLike, visitorId } from '../classes/likes';
import { formatNumber } from '../classes/formats';
import { shareAddress } from '../classes/share';
import { pathOfAuthor, sharePathOfItem } from '../classes/viewerQueue';
import { videographyTitle } from '../classes/videography';

const COPIED_NOTICE_MILLISECONDS = 2200;

/** Sobre la pieza que se reproduce: «me gusta», compartir, quién la firma y su título. */
export default {
	name: 'ReelDetails',
	props: {
		item: { type: Object, required: true }
	},
	data() {
		return { info: null, avatarImage: null, hasLiked: isLiked(window.localStorage, this.item.Key), isSending: false, hasCopied: false };
	},
	computed: {
		isVideography() {
			return this.item.Kind === 'videography';
		},
		title() {
			if (this.isVideography) {
				return videographyTitle(this.item.Data);
			}
			return this.item.Data.Caption;
		},
		/** El lugar hace de autor de una videografía. */
		author() {
			if (this.isVideography) {
				return { Caption: this.item.Data.lugar.nombre };
			}
			return this.info && this.info.Author;
		},
		initial() {
			return this.author.Caption.charAt(0).toUpperCase();
		},
		piece() {
			if (this.isVideography) {
				return { kind: 'videography', id: this.item.Data.PlaceId, topic: this.item.Data.Topic };
			}
			return { kind: 'video', id: this.item.Data.Id };
		},
		likesCaption() {
			if (this.info !== null && this.info.Likes > 0) {
				return formatNumber(this.info.Likes);
			}
			return 'Me gusta';
		},
		shareCaption() {
			if (this.hasCopied) {
				return 'Enlace copiado';
			}
			return 'Compartir';
		}
	},
	created() {
		Api.getReelInfo(this.piece).then((info) => {
			this.info = info;
			if (info.Author !== null && info.Author.ImageId !== null) {
				return loadInstitutionImage(info.Author).then((image) => {
					this.avatarImage = image;
				});
			}
			return null;
		});
	},
	beforeDestroy() {
		window.clearTimeout(this.noticeTimer);
	},
	methods: {
		toggleLike() {
			if (this.isSending) {
				return;
			}
			const liked = !this.hasLiked;
			this.isSending = true;
			this.hasLiked = liked;
			Api.setLike(this.piece, visitorId(window.localStorage), liked).then((result) => {
				rememberLike(window.localStorage, this.item.Key, liked);
				this.info = { ...this.info, Likes: result.Likes };
			}).catch((error) => {
				this.hasLiked = !liked;
				throw error;
			}).finally(() => {
				this.isSending = false;
			});
		},
		share() {
			const href = this.$router.resolve(sharePathOfItem(this.item)).href;
			shareAddress(this.title, window.location.origin + href).then((wasCopied) => {
				this.hasCopied = wasCopied;
				window.clearTimeout(this.noticeTimer);
				this.noticeTimer = window.setTimeout(() => {
					this.hasCopied = false;
				}, COPIED_NOTICE_MILLISECONDS);
			});
		},
		openAuthor() {
			if (this.isVideography) {
				this.$emit('leave');
			} else {
				this.$emit('open', pathOfAuthor(this.author));
			}
		}
	}
};
</script>
