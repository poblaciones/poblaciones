<template>
	<div>
		<youtube-popup ref="youtubePopup"></youtube-popup>
		<md-dialog class="mp-dialog-lg" :md-active.sync="isActive" :md-click-outside-to-close="false">
			<md-dialog-title>Importar videos</md-dialog-title>
			<md-dialog-content>
				<section-help>
					Cada zip trae un video con su carátula, sus datos y sus textos para redes. Revise qué cambia antes de importar:
					los videos nuevos quedan en borrador y los que ya están conservan su dirección y su estado.
				</section-help>
				<video-import-card v-for="item in items" :key="item.id" :item="item" :types="types" :topics="topics"
													 @confirmed="onConfirmed" @youtube="openYoutube"></video-import-card>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button :disabled="isBusy" @click="close">{{ closeCaption }}</md-button>
				<md-button v-if="readyItems.length > 0" class="md-primary" data-testid="importar.confirmar" :disabled="!canImport" @click="importAll">
					{{ importCaption }}
				</md-button>
			</md-dialog-actions>
		</md-dialog>
	</div>
</template>

<script>
import SectionHelp from '../../components/SectionHelp';
import VideoImportCard from './VideoImportCard';
import YoutubePopup from './YoutubePopup';
import { readAsDataUrl } from '../../classes/fileReading';
import { uploadInChunks } from '../../classes/fileUpload';
import { changedFields, fileMetadata, findByKey, findExistingVideo, hasSameFile, importOrder, longVideoNotice, MATCH_KEY, mergedVideo,
	pendingFields, readVideoPackage, videoFromPackage } from '../../classes/videoPackage';

function createItem(file, id) {
	return {
		id: id, fileName: file.name, state: 'reading', error: '', progress: 0,
		package: null, manifest: null, imported: null, warnings: [], pending: [], longVideoNotice: '',
		match: null, candidate: null, isSameVideo: null, isResolved: false,
		existing: null, changes: [], accepted: [], isSameFile: false, replacesCover: true,
		coverUrls: [], coverIndex: 0, publishes: false, saved: null, longVideo: null
	};
}

export default {
	name: 'VideoImportPopup',
	components: { SectionHelp, VideoImportCard, YoutubePopup },
	props: {
		types: { type: Array, required: true },
		topics: { type: Array, required: true }
	},
	data() {
		return {
			isActive: false,
			isBusy: false,
			items: [],
			videos: []
		};
	},
	computed: {
		readyItems() {
			return this.items.filter((item) => item.state === 'ready');
		},
		canImport() {
			return !this.isBusy && this.readyItems.every((item) => item.isResolved);
		},
		importCaption() {
			if (this.readyItems.length === 1) {
				return 'Importar el video';
			}
			return 'Importar ' + this.readyItems.length + ' videos';
		},
		closeCaption() {
			if (this.readyItems.length > 0) {
				return 'Cancelar';
			}
			return 'Cerrar';
		}
	},
	beforeDestroy() {
		this.releaseCovers();
	},
	methods: {
		async show(files, videos) {
			this.releaseCovers();
			this.videos = videos;
			this.items = files.map(createItem);
			this.isActive = true;
			this.isBusy = true;
			for (let index = 0; index < files.length; index++) {
				await this.stopOnError(this.items[index], () => this.readPackage(this.items[index], files[index]));
			}
			this.updateLongVideoNotices();
			this.isBusy = false;
		},
		close() {
			this.isActive = false;
			this.releaseCovers();
			this.items = [];
		},
		releaseCovers() {
			for (const item of this.items) {
				item.coverUrls.forEach((url) => URL.revokeObjectURL(url));
			}
		},
		/** Un error detiene ese video, queda a la vista en su tarjeta, y los demás siguen. */
		async stopOnError(item, action) {
			try {
				await action();
			} catch (error) {
				console.error(error);
				item.state = 'failed';
				item.error = this.messageOf(error);
			}
		},
		messageOf(error) {
			if (error.response && error.response.data && error.response.data.error && error.response.data.error.message) {
				return error.response.data.error.message;
			}
			return error.message;
		},
		async readPackage(item, file) {
			const videoPackage = await readVideoPackage(file);
			const manifest = videoPackage.manifest;
			if (this.items.some((other) => other.manifest !== null && other.manifest.key === manifest.key)) {
				throw new Error('Otro de los zip elegidos trae el mismo video.');
			}
			const linkableSources = await window.Db.GetLinkableSources(manifest.video.work_ids || [], manifest.video.boundary_ids || []);
			const result = videoFromPackage(videoPackage, { types: this.types, topics: this.topics, linkableSources: linkableSources });
			// Las porciones del zip no necesitan reactividad.
			item.package = Object.freeze(videoPackage);
			item.manifest = manifest;
			item.imported = result.video;
			item.warnings = result.warnings;
			item.pending = pendingFields(result.video);
			item.coverUrls = videoPackage.covers.map((cover) => URL.createObjectURL(cover));

			const found = findExistingVideo(this.videos, manifest);
			item.match = found.match;
			item.candidate = found.video;
			if (found.match === null) {
				item.isResolved = true;
			} else if (found.match === MATCH_KEY) {
				item.isSameVideo = true;
				await this.compareWithExisting(item);
			}
			item.state = 'ready';
		},
		updateLongVideoNotices() {
			const keys = this.readyItems.map((item) => item.manifest.key);
			for (const item of this.readyItems) {
				item.longVideoNotice = longVideoNotice(item.manifest, this.videos, keys);
			}
		},
		onConfirmed(item) {
			return this.stopOnError(item, async () => {
				if (item.isSameVideo) {
					await this.compareWithExisting(item);
				} else {
					item.existing = null;
					item.isSameFile = false;
					item.replacesCover = true;
					item.isResolved = true;
				}
			});
		},
		async compareWithExisting(item) {
			item.isResolved = false;
			const existing = await window.Db.GetVideo(item.candidate.Id);
			item.changes = changedFields(existing, item.imported);
			item.accepted = item.changes.map((field) => field.property);
			item.isSameFile = hasSameFile(existing, item.manifest.files.web);
			item.existing = existing;
			item.isResolved = true;
		},
		async importAll() {
			this.isBusy = true;
			for (const item of importOrder(this.readyItems)) {
				await this.stopOnError(item, () => this.importItem(item));
			}
			this.isBusy = false;
			this.$emit('completed');
		},
		async importItem(item) {
			item.state = 'importing';
			let bucketId = null;
			if (!item.isSameFile) {
				bucketId = await uploadInChunks(item.package.video, (progress) => { item.progress = progress; });
			}
			let cover = null;
			if (item.replacesCover) {
				cover = await readAsDataUrl(item.package.covers[item.coverIndex]);
			}
			const video = mergedVideo(item.existing, item.imported, item.accepted);
			item.saved = await window.Db.ImportVideo(video, bucketId, cover, fileMetadata(item.manifest), item.publishes);
			this.videos = await window.Db.GetVideos();
			if (item.manifest.long_video) {
				item.longVideo = findByKey(this.videos, item.manifest.long_video.key) || null;
			}
			item.state = 'done';
		},
		openYoutube(item) {
			const topicNames = this.topics.filter((topic) => item.saved.TopicIds.includes(Number(topic.Id))).map((topic) => topic.Caption);
			this.$refs.youtubePopup.show(item.saved, topicNames, item.longVideo);
		}
	}
};
</script>
