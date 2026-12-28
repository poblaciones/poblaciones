<template>
	<div>
		<invoker ref="invoker"></invoker>
		<md-dialog v-if="edited" class="mp-dialog-md" :md-active.sync="isEditing" :md-click-outside-to-close="false">
			<md-dialog-title>Texto de {{ groupOf(edited) }}</md-dialog-title>
			<md-dialog-content>
				<md-field>
					<label>Frase</label>
					<md-textarea v-model="draft"></md-textarea>
				</md-field>
				<p v-if="exampleOf(edited)">Ejemplo de uso: «{{ exampleOf(edited) }}».</p>
				<p>Las videografías ya compuestas conservan la frase anterior hasta que se las rehaga.</p>
			</md-dialog-content>
			<md-dialog-actions>
				<md-button @click="isEditing = false">Cancelar</md-button>
				<md-button @click="save('ProposeVideographyText')">Agregar como propuesta</md-button>
				<md-button class="md-primary" @click="save('UpdateVideographyText')">Guardar</md-button>
			</md-dialog-actions>
		</md-dialog>

		<div class="filters">
			<mp-select label="Estado" :list="statuses" :modelKey="true" v-model="filter.status"></mp-select>
			<mp-select label="Origen" :list="groups" :modelKey="true" v-model="filter.group"></mp-select>
			<md-field>
				<label>Buscar en el texto</label>
				<md-input v-model="filter.search"></md-input>
			</md-field>
		</div>
		<p>{{ visible.length }} textos.</p>
		<table class="texts">
			<thead>
				<tr><th>Origen</th><th>Función</th><th>Frase</th><th>Usos</th><th>Estado</th><th></th></tr>
			</thead>
			<tbody>
				<tr v-for="text in shown" :key="text.Id">
					<td>{{ groupOf(text) }}</td>
					<td>{{ text.Purpose }}<template v-if="text.Case">, {{ text.Case }}</template></td>
					<td>
						<button type="button" class="phrase" @click="edit(text)">{{ text.Text }}</button>
					</td>
					<td>{{ usesOf(text) }}</td>
					<td>{{ captionOf(text) }}</td>
					<td class="actions">
						<md-button v-if="text.Status !== 'A'" class="md-dense" @click="setStatus(text, 'A')">Aprobar</md-button>
						<md-button v-if="text.Status !== 'R'" class="md-dense" @click="setStatus(text, 'R')">Retirar</md-button>
					</td>
				</tr>
			</tbody>
		</table>
		<md-button v-if="visible.length > shown.length" class="md-raised" @click="limit += 100">Mostrar más</md-button>
	</div>
</template>

<script>
import { STATUS_CAPTIONS, filterTexts, groupOf } from '@/studio/classes/videographyTexts';

export default {
	name: 'Texts',
	data() {
		return {
			texts: [], usage: {}, filter: { status: '', group: '', search: '' }, limit: 100,
			edited: null, draft: '', isEditing: false,
			statuses: [
				{ Id: '', Caption: 'Todos' },
				{ Id: 'P', Caption: 'Propuestos' },
				{ Id: 'A', Caption: 'Aprobados' },
				{ Id: 'R', Caption: 'Retirados' }
			]
		};
	},
	computed: {
		groups() {
			const captions = Array.from(new Set(this.texts.map(groupOf))).sort();
			const groups = captions.map((caption) => ({ Id: caption, Caption: caption }));
			return [{ Id: '', Caption: 'Todos' }].concat(groups);
		},
		visible() {
			return filterTexts(this.texts, this.filter);
		},
		shown() {
			return this.visible.slice(0, this.limit);
		}
	},
	mounted() {
		this.loadData();
	},
	methods: {
		groupOf(text) {
			return groupOf(text);
		},
		captionOf(text) {
			return STATUS_CAPTIONS[text.Status];
		},
		usesOf(text) {
			const usage = this.usage[text.Text];
			if (!usage) {
				return 0;
			}
			return usage.Count;
		},
		exampleOf(text) {
			const usage = this.usage[text.Text];
			if (!usage) {
				return '';
			}
			return usage.Example;
		},
		loadData() {
			var loc = this;
			this.$refs.invoker.doMessage('Obteniendo textos', window.Db, window.Db.GetVideographyTexts).then(function (result) {
				loc.texts = result.Texts;
				loc.usage = result.Usage;
			});
		},
		edit(text) {
			this.edited = text;
			this.draft = text.Text;
			this.isEditing = true;
		},
		save(method) {
			var loc = this;
			const change = { id: this.edited.Id, text: this.draft };
			this.$refs.invoker.doSave(window.Db, window.Db[method], change).then(function () {
				loc.isEditing = false;
				loc.loadData();
			});
		},
		setStatus(text, status) {
			var loc = this;
			const change = { ids: [text.Id], status: status };
			this.$refs.invoker.doSave(window.Db, window.Db.SetVideographyTextStatus, change).then(function () {
				loc.loadData();
			});
		}
	}
};
</script>

<style rel="stylesheet/scss" lang="scss" scoped>
	.filters {
		display: flex;
		flex-wrap: wrap;
		gap: 16px;

		> * {
			flex: 1;
			min-width: 200px;
		}
	}

	.texts {
		width: 100%;
		border-collapse: collapse;

		td, th {
			padding: 6px 8px;
			border-bottom: 1px solid #eee;
			text-align: left;
			vertical-align: top;
		}
	}

	.phrase {
		border: 0;
		background: none;
		padding: 0;
		text-align: left;
		cursor: pointer;
		color: #05607d;
	}

	.actions {
		white-space: nowrap;
	}
</style>
