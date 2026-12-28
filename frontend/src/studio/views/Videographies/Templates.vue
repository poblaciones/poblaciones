<template>
	<div class="columns">
		<invoker ref="invoker"></invoker>
		<div class="templates">
			<mp-select label="Tema" :list="topics" :modelKey="true" :allowNull="true" nullLabel="Todo" v-model="topicKey"></mp-select>
			<div class="list">
				<div v-for="topic in shownTopics" :key="topic.Id">
					<div class="md-subheading">{{ topic.Caption }}</div>
					<div v-for="template in topic.Templates" :key="template.Id" class="template">
						<md-switch class="md-primary" :model="isEnabled(template)" @change="setEnabled(template, $event)">
							{{ template.Caption }}
						</md-switch>
						<md-button class="md-dense" :disabled="!place || !isEnabled(template)" @click="preview(topic.Id, template.Key)">Ver</md-button>
					</div>
				</div>
			</div>
		</div>
		<div class="preview">
			<div class="md-subheading">Vista previa</div>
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
			<p v-else>Elija un lugar y después «Ver» en una plantilla habilitada.</p>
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
		return { templates: [], topicKey: null, search: '', places: [], place: null, shownTopic: null };
	},
	computed: {
		topics() {
			const topics = [];
			for (const template of this.templates) {
				let topic = topics.find((item) => item.Id === template.TopicKey);
				if (!topic) {
					topic = { Id: template.TopicKey, Caption: template.Topic, Templates: [] };
					topics.push(topic);
				}
				topic.Templates.push(template);
			}
			return topics;
		},
		shownTopics() {
			if (this.topicKey === null) {
				return this.topics;
			}
			return this.topics.filter((topic) => topic.Id === this.topicKey);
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
		isEnabled(template) {
			return Boolean(Number(template.IsEnabled));
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo plantillas', window.Db, window.Db.GetVideographyTemplates).then(function (result) {
				loc.templates = result.Templates;
			});
		},
		setEnabled(template, isEnabled) {
			var loc = this;
			const change = { id: template.Id, enabled: isEnabled };
			// Si el cambio se rechaza, el interruptor vuelve a mostrar el estado guardado.
			this.$refs.invoker.doSave(window.Db, window.Db.SetVideographyTemplateEnabled, change).finally(function () {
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

	.templates {
		flex: 1;
		min-width: 280px;
		max-width: 500px;
	}

	.list {
		max-height: 60vh;
		overflow-y: auto;
		padding: 8px 12px;
		border: 1px solid #d5dce0;
		border-radius: 6px;
		background: #fff;
	}

	.template {
		display: flex;
		align-items: center;
		justify-content: space-between;
		gap: 8px;
	}

	.preview {
		width: 372px;
		position: sticky;
		top: 16px;
		padding: 16px;
		border-radius: 8px;
		background: #e8eef2;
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
