<template>
	<div class="importCard" :class="{ failed: item.error !== '' }" data-testid="importar.video">
		<div class="header">
			<img v-if="item.coverUrls.length > 0" :src="item.coverUrls[item.coverIndex]" class="cover" alt="Carátula" />
			<div class="headerText">
				<div class="caption">{{ caption }}</div>
				<div class="fileName">{{ item.fileName }}</div>
				<div class="status" data-testid="importar.estado">{{ statusText }}</div>
			</div>
		</div>

		<div v-if="item.error !== ''" class="error" role="alert">{{ item.error }}</div>
		<md-progress-bar v-if="item.state === 'importing'" md-mode="determinate" :md-value="item.progress * 100"></md-progress-bar>

		<template v-if="item.state === 'ready'">
			<div v-if="needsConfirmation" class="confirmation">
				<div>{{ matchText }}</div>
				<md-radio v-model="item.isSameVideo" class="md-primary" :value="true" @change="$emit('confirmed', item)">Es el mismo: actualizarlo</md-radio>
				<md-radio v-model="item.isSameVideo" class="md-primary" :value="false" @change="$emit('confirmed', item)">Es otro: crear un video nuevo</md-radio>
			</div>

			<ul v-if="notices.length > 0" class="notices">
				<li v-for="notice in notices" :key="notice">{{ notice }}</li>
			</ul>

			<div v-if="item.pending.length > 0" class="pending">
				Quedan textos por completar en: {{ pendingCaptions }}.
				<div v-for="field in item.pending" :key="field.property" class="pendingText">
					<template v-for="(part, index) in markedParts(field)">
						<mark v-if="part.isMark" :key="index">{{ part.text }}</mark>
						<template v-else>{{ part.text }}</template>
					</template>
				</div>
			</div>

			<div v-if="item.existing" class="changes">
				<div v-if="item.changes.length === 0">Los datos coinciden con los del sitio.</div>
				<template v-else>
					<div>Se reemplazan los campos marcados. Desmarque los que quiera conservar como están en el sitio.</div>
					<div v-for="field in item.changes" :key="field.property" class="change">
						<md-checkbox v-model="item.accepted" :value="field.property" class="md-primary">{{ field.caption }}</md-checkbox>
						<div class="values">
							<div><span class="valueLabel">En el sitio:</span> {{ readable(field, item.existing) }}</div>
							<div><span class="valueLabel">En el zip:</span> {{ readable(field, item.imported) }}</div>
						</div>
					</div>
				</template>
				<div v-if="item.isSameFile">El archivo de video es el mismo y no se vuelve a subir.</div>
				<md-checkbox v-model="item.replacesCover" class="md-primary">Reemplazar la carátula</md-checkbox>
			</div>

			<div v-if="item.coverUrls.length > 1 && item.replacesCover" class="covers">
				<div>Carátula</div>
				<button v-for="(url, index) in item.coverUrls" :key="url" type="button" :class="{ chosen: index === item.coverIndex }"
								:aria-label="'Carátula ' + (index + 1)" @click="item.coverIndex = index">
					<img :src="url" alt="" />
				</button>
			</div>

			<md-checkbox v-if="item.isResolved && !item.existing" v-model="item.publishes" class="md-primary">Publicar al importar</md-checkbox>
		</template>

		<social-actions v-if="item.state === 'done'" :video="item.saved" :longVideo="item.longVideo" :file="item.package.socialVideo"></social-actions>
		<md-button v-if="item.state === 'done'" @click="$emit('youtube', item)">Preparar para YouTube</md-button>
	</div>
</template>

<script>
import SocialActions from './SocialActions';
import { MATCH_KEY, MATCH_SOURCE } from '../../classes/videoPackage';
import { sourceLabel } from '../../classes/sources';
import { formatDate } from '../../classes/fileReading';
import { formatTime } from '../../classes/chapters';

const MAXIMUM_TEXT = 160;
const STATUS_TEXTS = { reading: 'Leyendo…', importing: 'Importando…', done: 'Importado', failed: 'No se importa' };

/** La vista previa de un zip, y las acciones para publicarlo una vez importado. */
export default {
	name: 'VideoImportCard',
	components: { SocialActions },
	props: {
		item: { type: Object, required: true },
		types: { type: Array, required: true },
		topics: { type: Array, required: true }
	},
	computed: {
		caption() {
			if (this.item.imported) {
				return this.item.imported.Caption;
			}
			return this.item.fileName;
		},
		statusText() {
			if (this.item.state !== 'ready') {
				return STATUS_TEXTS[this.item.state];
			}
			if (!this.item.isResolved) {
				return 'Requiere confirmación';
			}
			if (this.item.existing) {
				return 'Actualización de un video del sitio';
			}
			return 'Video nuevo';
		},
		needsConfirmation() {
			return this.item.match !== null && this.item.match !== MATCH_KEY;
		},
		matchText() {
			let reason = 'por el título';
			if (this.item.match === MATCH_SOURCE) {
				reason = 'por el nombre del archivo';
			}
			return 'Coincide ' + reason + ' con «' + this.item.candidate.Caption + '», que ya está en el sitio.';
		},
		notices() {
			if (this.item.longVideoNotice === '') {
				return this.item.warnings;
			}
			return [this.item.longVideoNotice].concat(this.item.warnings);
		},
		pendingCaptions() {
			return this.item.pending.map((field) => field.caption).join(', ');
		}
	},
	methods: {
		readable(field, video) {
			const text = this.textOfField(field.property, video[field.property]);
			if (text === '') {
				return '(vacío)';
			}
			if (text.length > MAXIMUM_TEXT) {
				return text.substring(0, MAXIMUM_TEXT) + '…';
			}
			return text;
		},
		textOfField(property, value) {
			if (value === null || value === undefined) {
				return '';
			}
			if (property === 'TypeId') {
				return this.captionById(this.types, value);
			}
			if (property === 'TopicIds') {
				return value.map((id) => this.captionById(this.topics, id)).join(', ');
			}
			if (property === 'Date') {
				return formatDate(value);
			}
			if (property === 'Sources') {
				return value.map((source) => sourceLabel({
					WorkId: source.WorkId, Caption: source.Caption || source.WorkCaption || source.BoundaryCaption
				})).join('; ');
			}
			if (property === 'Chapters') {
				return value.map((chapter) => formatTime(Number(chapter.Second)) + ' ' + chapter.Caption).join('; ');
			}
			if (property === 'Social') {
				return this.socialSummary(value);
			}
			return String(value);
		},
		captionById(list, id) {
			const found = list.find((element) => Number(element.Id) === Number(id));
			if (found) {
				return found.Caption;
			}
			return '(ya no está disponible)';
		},
		socialSummary(social) {
			const texts = [];
			for (const network of Object.values(social)) {
				texts.push(network.text || network.title || '');
			}
			return texts.filter((text) => text !== '').join(' | ');
		},
		markedParts(field) {
			const text = this.textWithMarks(this.item.imported[field.property]);
			return text.split(/(<COMPLETAR[^>]*>)/).filter((part) => part !== '').map(function (part) {
				return { text: part, isMark: part.startsWith('<COMPLETAR') };
			});
		},
		// En los datos compuestos solo se muestran los textos que tienen la marca.
		textWithMarks(value) {
			if (typeof value === 'string') {
				return value;
			}
			const found = [];
			for (const element of Object.values(value || {})) {
				const text = this.textWithMarks(element);
				if (text.includes('<COMPLETAR')) {
					found.push(text);
				}
			}
			return found.join('\n');
		}
	}
};
</script>

<style scoped>
.importCard {
	margin-bottom: 14px;
	padding: 12px;
	border: 1px solid #d8d8d8;
	border-radius: 6px;
}

.failed {
	border-color: #c62828;
}

.header {
	display: flex;
	gap: 12px;
}

.cover {
	width: 84px;
	height: 84px;
	border-radius: 4px;
	object-fit: cover;
}

.headerText {
	min-width: 0;
}

.caption {
	font-size: 16px;
	font-weight: 500;
}

.fileName {
	color: #777777;
	font-size: 12px;
	overflow-wrap: anywhere;
}

.status {
	margin-top: 4px;
	font-size: 13px;
}

.error {
	margin-top: 8px;
	color: #c62828;
}

.confirmation,
.pending {
	margin-top: 10px;
	padding: 8px 10px;
	border-radius: 4px;
	background-color: #fff6df;
}

.pendingText {
	max-height: 90px;
	margin-top: 6px;
	overflow: auto;
	font-size: 12px;
	white-space: pre-wrap;
}

.pendingText mark {
	background-color: #ffc400;
}

.notices {
	margin: 10px 0 0;
	padding-left: 18px;
}

.changes {
	margin-top: 10px;
}

.change {
	display: flex;
	flex-wrap: wrap;
	align-items: flex-start;
	border-top: 1px solid #eeeeee;
}

.change .md-checkbox {
	flex: 0 0 220px;
	margin: 8px 12px 8px 0;
}

.values {
	flex: 1 1 260px;
	min-width: 0;
	padding: 8px 0;
	font-size: 12.5px;
	overflow-wrap: anywhere;
}

.valueLabel {
	color: #777777;
}

.covers {
	margin-top: 10px;
}

.covers button {
	margin: 4px 6px 0 0;
	padding: 0;
	border: 2px solid transparent;
	background: none;
	cursor: pointer;
}

.covers button.chosen {
	border-color: #448aff;
}

.covers img {
	display: block;
	height: 72px;
}
</style>
