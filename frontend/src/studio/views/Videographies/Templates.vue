<template>
	<div class="columns">
		<invoker ref="invoker"></invoker>
		<div class="list">
			<div v-for="topic in topics" :key="topic.Key">
				<div class="md-subheading">{{ topic.Caption }}</div>
				<div v-for="template in topic.Templates" :key="template.Id" class="template">
					<md-checkbox :model="Boolean(Number(template.IsEnabled))" @change="setEnabled(template, $event)">
						{{ template.Caption }}
					</md-checkbox>
					<md-button class="md-dense" :disabled="!place" @click="preview(topic.Key, template.Key)">Ver</md-button>
				</div>
			</div>
		</div>
		<div class="preview">
			<md-field>
				<label>Lugar para la vista previa</label>
				<md-input v-model="search" @keyup.enter="searchPlaces"></md-input>
			</md-field>
			<md-button class="md-raised" @click="searchPlaces">Buscar</md-button>
			<ul v-if="places.length > 0" class="places">
				<li v-for="item in places" :key="item.Id">
					<button type="button" @click="choose(item)">{{ item.Caption }} ({{ item.Level }})</button>
				</li>
			</ul>
			<p v-if="place">Lugar elegido: {{ place.Caption }}.</p>
			<p v-else>Elija un lugar para poder ver las plantillas.</p>
			<div ref="stage" class="stage"></div>
			<template v-if="shownTopic">
				<md-button class="md-raised" @click="redo">Rehacer la guardada de este tema</md-button>
				<p>Rehacer descarta las frases y colores guardados para este lugar y este tema.</p>
			</template>
		</div>
	</div>
</template>

<script>
import { loadPlayer, musicAddress } from '@/content/classes/videography';

export default {
	name: 'Templates',
	data() {
		return { templates: [], search: '', places: [], place: null, shownTopic: null };
	},
	computed: {
		topics() {
			const topics = [];
			for (const template of this.templates) {
				let topic = topics.find((item) => item.Key === template.TopicKey);
				if (!topic) {
					topic = { Key: template.TopicKey, Caption: template.Topic, Templates: [] };
					topics.push(topic);
				}
				topic.Templates.push(template);
			}
			return topics;
		}
	},
	mounted() {
		this.loadData();
	},
	beforeDestroy() {
		if (this.player) {
			this.player.desmontar(this.$refs.stage);
		}
	},
	methods: {
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo plantillas', window.Db, window.Db.GetVideographyTemplates).then(function (result) {
				loc.templates = result.Templates;
			});
		},
		setEnabled(template, isEnabled) {
			var loc = this;
			const change = { id: template.Id, enabled: isEnabled };
			this.$refs.invoker.doSave(window.Db, window.Db.SetVideographyTemplateEnabled, change).then(function () {
				loc.loadData();
			});
		},
		searchPlaces() {
			var loc = this;
			if (this.search.trim() === '') {
				return;
			}
			this.$refs.invoker.doMessage('Buscando', window.Db, window.Db.SearchVideographyPlaces, this.search).then(function (result) {
				loc.places = result.Places;
			});
		},
		choose(place) {
			this.place = place;
			this.places = [];
		},
		preview(topic, template) {
			var loc = this;
			const args = { placeId: this.place.Id, topic: topic, template: template };
			this.$refs.invoker.doMessage('Componiendo', window.Db, window.Db.PreviewVideography, args).then(function (result) {
				loc.shownTopic = topic;
				loc.play(result.Script);
			});
		},
		redo() {
			var loc = this;
			if (!window.confirm('¿Rehacer la videografía guardada?')) {
				return;
			}
			const args = { placeId: this.place.Id, topic: this.shownTopic };
			this.$refs.invoker.doMessage('Rehaciendo', window.Db, window.Db.RedoVideography, args).then(function (result) {
				loc.play(result.Script);
			});
		},
		play(script) {
			loadPlayer(window.host).then((player) => {
				this.player = player;
				player.desmontar(this.$refs.stage);
				player.montar(this.$refs.stage, script, { musica: musicAddress(script.estilo.musica, window.host), comenzar: true, sonido: false });
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.columns {
		display: flex;
		flex-wrap: wrap;
		gap: 32px;
		align-items: flex-start;
	}

	.list {
		flex: 1;
		min-width: 280px;
	}

	.template {
		display: flex;
		align-items: center;
		justify-content: space-between;
	}

	.preview {
		width: 340px;
		position: sticky;
		top: 16px;
	}

	.places button {
		border: 0;
		background: none;
		padding: 2px 0;
		cursor: pointer;
		color: #05607d;
		text-align: left;
	}

	.stage {
		width: 100%;
	}
</style>
