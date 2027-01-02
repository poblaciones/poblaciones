<template>
	<div class="md-layout">
		<invoker ref="invoker"></invoker>
		<video-popup ref="videoPopup" :types="types" :topics="topics" :videos="videos" @completed="loadData"
								 @history="openHistory"></video-popup>
		<video-import-popup ref="importPopup" :types="types" :topics="topics" @completed="loadData"></video-import-popup>
		<video-types-popup ref="typesPopup" @completed="loadData"></video-types-popup>
		<history-popup ref="historyPopup" @completed="onRestored"></history-popup>

		<div class="md-layout-item md-size-100">
			<md-button @click="createNewVideo">
				<md-icon>add_circle_outline</md-icon>
				Nuevo video
			</md-button>
			<md-button data-testid="videos.importar" @click="$refs.importInput.click()">
				<md-icon>unarchive</md-icon>
				Importar
			</md-button>
			<input ref="importInput" type="file" accept=".zip,application/zip" multiple class="importInput" @change="onPackagesSelected" />
			<md-button @click="openTypes">
				<md-icon>category</md-icon>
				Tipos de video
			</md-button>
		</div>
		<div class="md-layout-item md-size-100 filters">
			<md-radio v-model="statusFilter" class="md-primary" value="">Todos</md-radio>
			<md-radio v-model="statusFilter" class="md-primary" value="D">Borradores</md-radio>
			<md-radio v-model="statusFilter" class="md-primary" value="P">Publicados</md-radio>
			<div class="typeFilter">
				<mp-select label="Tipo" :list="types" :modelKey="true" :allowNull="true" nullLabel="Todos"
									 v-model="typeFilter"></mp-select>
			</div>
		</div>
		<div class="md-layout-item md-size-100">
			<mp-grid :items="filteredVideos"
							 :columns="columns"
							 :actions="actions"
							 :rowClick="onRowClick"
							 multiSelect="optional"
							 canDelete
							 entityName="video"
							 emptyMessage="No hay videos."
							 :deleteConfirmMessage="deleteConfirmMessage"
							 @itemDelete="onDelete" />
		</div>
	</div>
</template>

<script>
import arr from '@/common/framework/arr';
import VideoPopup from './VideoPopup';
import VideoImportPopup from './VideoImportPopup';
import VideoTypesPopup from './VideoTypesPopup';
import HistoryPopup from '../../components/HistoryPopup';
import { formatBytes, formatDate, today } from '../../classes/fileReading';
import { formatTime } from '../../classes/chapters';

export default {
	name: 'Videos',
	components: {
		VideoPopup,
		VideoImportPopup,
		VideoTypesPopup,
		HistoryPopup
	},
	data() {
		return {
			videos: [],
			types: [],
			topics: [],
			statusFilter: '',
			typeFilter: null
		};
	},
	computed: {
		filteredVideos() {
			return this.videos.filter((video) => {
				const matchesStatus = (this.statusFilter === '' || video.Status === this.statusFilter);
				const matchesType = (this.typeFilter === null || video.TypeId === this.typeFilter);
				return matchesStatus && matchesType;
			});
		},
		columns() {
			return [
				{ property: 'Caption', caption: 'Título' },
				{ property: 'TypeCaption', caption: 'Tipo' },
				{ property: 'Topics', caption: 'Temas' },
				{ property: 'Date', caption: 'Fecha', value: function (video) { return formatDate(video.Date); } },
				{
					property: 'DurationSeconds', caption: 'Duración', sortType: 'number',
					value: function (video) {
						if (video.DurationSeconds === null) {
							return '';
						}
						return formatTime(Number(video.DurationSeconds));
					}
				},
				{
					property: 'FileBytes', caption: 'Peso', sortType: 'number',
					value: function (video) { return formatBytes(video.FileBytes); }
				},
				{
					property: 'Status', caption: 'Estado', type: 'status', sortable: false,
					icon: function (video) {
						if (video.Status === 'P') {
							return 'public';
						}
						return 'edit_note';
					},
					tooltip: function (video) {
						if (video.Status === 'P') {
							return 'Publicado';
						}
						return 'Borrador';
					},
					icons: [
						{ icon: 'videocam_off', tooltip: 'Falta el archivo o la carátula', show: function (video) { return !video.File || !video.Cover; } },
						{ icon: 'smartphone', tooltip: 'Vertical', show: function (video) { return Number(video.IsVertical) === 1; } },
						{ icon: 'smart_display', tooltip: 'Está en YouTube', show: function (video) { return !!video.YoutubeId; } }
					]
				}
			];
		},
		actions() {
			var loc = this;
			return [
				{ icon: 'edit', caption: 'Modificar', onClick: function (grid, video) { loc.openVideo(video.Id); } },
				{ icon: 'public', caption: 'Publicar', multiSelect: true, onClick: function (grid, videos) { loc.publish(videos); } },
				{ icon: 'history', caption: 'Cambios anteriores', onClick: function (grid, video) { loc.openHistory(video.Id); } }
			];
		}
	},
	mounted() {
		var loc = this;
		this.loadData().then(function () {
			if (loc.$route.query.id) {
				loc.openVideo(Number(loc.$route.query.id));
			}
		});
	},
	methods: {
		loadData() {
			var loc = this;
			const requests = function () {
				return Promise.all([window.Db.GetVideos(), window.Db.GetVideoTypes(), window.Db.GetTopics()]);
			};
			return this.$refs.invoker.doMessage('Obteniendo videos', window.Db, requests).then(function (results) {
				loc.videos = results[0].map(loc.withNumericIds);
				loc.types = results[1];
				loc.topics = results[2].map(loc.withNumericIds);
			});
		},
		withNumericIds(item) {
			const result = Object.assign({}, item);
			for (const property of ['Id', 'TypeId', 'LongVideoId']) {
				if (result[property] !== null && result[property] !== undefined) {
					result[property] = Number(result[property]);
				}
			}
			return result;
		},
		createNewVideo() {
			var typeId = null;
			if (this.types.length > 0) {
				typeId = this.types[0].Id;
			}
			this.$refs.videoPopup.show({
				Id: null, TypeId: typeId, LongVideoId: null, Caption: '', Slug: '', Summary: '', Description: '', Credits: '',
				Status: 'D', Date: today(), YoutubeId: '', File: null, Cover: null, IsVertical: 0, DurationSeconds: null,
				TopicIds: [], Sources: [], Chapters: [], Social: null, Subtitles: null, LongVideoKey: null
			});
		},
		onPackagesSelected(event) {
			const files = Array.from(event.target.files);
			event.target.value = '';
			if (files.length > 0) {
				this.$refs.importPopup.show(files, this.videos);
			}
		},
		openVideo(videoId) {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo video', window.Db, window.Db.GetVideo, videoId).then(function (video) {
				loc.$refs.videoPopup.show(loc.withNumericIds(video));
			});
		},
		onRowClick(grid, video) {
			this.openVideo(video.Id);
		},
		openTypes() {
			this.$refs.typesPopup.show();
		},
		openHistory(videoId) {
			this.$refs.historyPopup.show('content_video', videoId);
		},
		onRestored() {
			this.$refs.videoPopup.close();
			this.loadData();
		},
		asList(itemOrItems) {
			if (Array.isArray(itemOrItems)) {
				return itemOrItems;
			}
			return [itemOrItems];
		},
		publish(itemOrItems) {
			var loc = this;
			const ids = this.asList(itemOrItems).map(function (video) { return video.Id; });
			this.$refs.invoker.doSave(window.Db, window.Db.PublishVideos, ids).then(function (result) {
				if (result.Skipped.length > 0) {
					alert('No se publicaron, porque les falta el archivo o la carátula:\n' + result.Skipped.join('\n'));
				}
				loc.loadData();
			});
		},
		deleteConfirmMessage(itemOrItems) {
			const videos = this.asList(itemOrItems);
			if (videos.length === 1) {
				return 'Se eliminará el video \'' + videos[0].Caption + '\' y su archivo. El archivo no se puede recuperar.';
			}
			return 'Se eliminarán ' + videos.length + ' videos y sus archivos. Los archivos no se pueden recuperar.';
		},
		onDelete(itemOrItems) {
			var loc = this;
			const videos = this.asList(itemOrItems);
			const deleteAll = async function () {
				for (const video of videos) {
					await window.Db.DeleteVideo(video);
					arr.Remove(loc.videos, video);
				}
			};
			this.$refs.invoker.doSave(window.Db, deleteAll);
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.filters {
		display: flex;
		align-items: center;
		flex-wrap: wrap;
	}

	.importInput {
		display: none;
	}

	.typeFilter {
		width: 240px;
		margin-left: 40px;
	}
</style>
