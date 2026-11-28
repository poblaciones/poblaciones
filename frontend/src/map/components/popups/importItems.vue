<template>
	<Modal :title="heading" ref="dialog" @hidden="onHidden" :showOk="false" :clickOutsideToClose="false" :maxWidth="640" :backgroundColor="backgroundColor">
		<div v-if="importedCount > 0" class="iiDone">
			<i class="fas fa-check-circle iiDoneIcon" aria-hidden="true" />
			<div class="iiDoneTitle">Se importaron {{ importedCount }} elementos</div>
			<div class="iiHint">Ya están en la lista «{{ listName }}».</div>
			<button type="button" class="mp-btn" @click="close">Cerrar</button>
		</div>

		<div v-else>
			<div class="iiIntro">Los elementos se agregan a la lista «{{ listName }}», que admite solo {{ admits }}. Se validan antes de importar.</div>

			<div class="iiTabs" role="tablist">
				<button v-for="format in formats" :key="format.Key" type="button" role="tab" class="iiTab"
								:class="{ 'is-active': format.Key === helpKey }" :aria-selected="$ariaPressed(format.Key === helpKey)"
								@click="helpKey = format.Key">
					{{ format.Label }}
				</button>
			</div>
			<div class="iiHelp" role="tabpanel">
				<div>{{ help.Summary }}</div>
				<table class="iiColumns">
					<tbody>
						<tr v-for="column in help.Columns" :key="column.Name">
							<td class="iiColumnName">{{ column.Name }}</td>
							<td>{{ column.Note }}</td>
							<td class="iiHint">{{ requiredText(column) }}</td>
						</tr>
					</tbody>
				</table>
				<pre class="iiExample">{{ example }}</pre>
				<button type="button" class="iiLink" @click="downloadModel">Descargar archivo modelo ({{ help.Label }})</button>
			</div>

			<div class="fld">
				<label class="fld-label" for="importFile">Archivo</label>
				<div class="fld-value">
					<input id="importFile" type="file" :accept="accepted" @change="onFileChosen">
					<div v-if="error" class="iiError" role="alert">{{ error }}</div>
				</div>
			</div>

			<div v-if="preview" class="iiBox">
				<div class="iiSummary">{{ summary }}</div>
				<table v-if="preview.Sample.length > 0" class="iiTable">
					<caption class="iiHint">Primeros elementos</caption>
					<thead><tr><th>Fila</th><th>Título</th></tr></thead>
					<tbody>
						<tr v-for="item in preview.Sample" :key="item.Row">
							<td>{{ item.Row }}</td><td>{{ item.Caption }}</td>
						</tr>
					</tbody>
				</table>
				<table v-if="preview.Errors.length > 0" class="iiTable">
					<caption class="iiHint">Filas con errores</caption>
					<thead><tr><th>Fila</th><th>Motivo</th></tr></thead>
					<tbody>
						<tr v-for="item in preview.Errors" :key="item.Row">
							<td>{{ item.Row }}</td><td>{{ item.Message }}</td>
						</tr>
					</tbody>
				</table>
				<div v-if="omittedErrors > 0" class="iiHint">Hay {{ omittedErrors }} filas con errores más que no se listan.</div>
			</div>

			<div class="iiButtons">
				<button type="button" class="mp-btn" @click="close">Cancelar</button>
				<button type="button" class="mp-btn mp-btn--solid" :disabled="!canImport" @click="importNow">{{ importText }}</button>
			</div>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';
	import err from '@/common/framework/err';
	import ImportGuide from '@/map/classes/ImportGuide';

	// Importación de elementos a una lista desde un archivo GeoJSON, KML o CSV.
	export default {
		name: 'importItems',
		props: [
			'backgroundColor'
		],
		components: {
			Modal
		},
		data() {
			return {
				options: { List: { Id: 0, Name: '', Type: 'MARKER' } },
				helpKey: ImportGuide.FORMATS[0].Key,
				format: null,
				content: '',
				preview: null,
				error: '',
				working: false,
				importedCount: 0,
				closePromise: null
			};
		},
		computed: {
			heading() {
				return 'Importar elementos';
			},
			listName() {
				return this.options.List.Name;
			},
			formats() {
				return ImportGuide.FormatsFor(this.options.List.Type);
			},
			admits() {
				return ImportGuide.ADMITS[this.options.List.Type];
			},
			help() {
				return ImportGuide.Find(this.helpKey);
			},
			example() {
				return this.help.Example(this.options.List.Type);
			},
			accepted() {
				return ImportGuide.AcceptedExtensions();
			},
			summary() {
				return ImportGuide.SummaryText(this.preview);
			},
			omittedErrors() {
				return ImportGuide.ErrorsOmitted(this.preview);
			},
			canImport() {
				return this.preview !== null && this.preview.Valid > 0 && !this.working;
			},
			importText() {
				if (this.preview !== null && this.preview.Valid > 0) {
					return 'Importar ' + this.preview.Valid + ' elementos';
				}
				return 'Importar';
			}
		},
		methods: {
			// options: List ({ Id, Name, Type }), preview(format, content), import(format, content) y saveFile(file),
			// con file = { FileName, MimeType, Content }. Devuelve una promesa que se resuelve al cerrarse,
			// con la cantidad de elementos importados.
			show(options) {
				var loc = this;
				this.options = options;
				this.helpKey = ImportGuide.FormatsFor(options.List.Type)[0].Key;
				this.format = null;
				this.content = '';
				this.preview = null;
				this.error = '';
				this.working = false;
				this.importedCount = 0;
				this.$refs.dialog.show();
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			close() {
				this.$refs.dialog.close();
			},
			onHidden() {
				if (this.closePromise) {
					this.closePromise(this.importedCount);
					this.closePromise = null;
				}
			},
			requiredText(column) {
				if (column.Required) {
					return 'obligatoria';
				}
				return 'opcional';
			},
			downloadModel() {
				this.options.saveFile(ImportGuide.ModelFile(this.helpKey, this.options.List.Type));
			},
			onFileChosen(event) {
				var file = event.target.files[0];
				if (!file) {
					return;
				}
				var loc = this;
				var reader = new FileReader();
				reader.onload = function () {
					loc.loadContent(file.name, reader.result);
				};
				reader.readAsText(file);
			},
			// Valida el archivo en el servidor sin guardar nada.
			loadContent(fileName, text) {
				var loc = this;
				this.preview = null;
				this.error = '';
				this.format = ImportGuide.FormatFromFileName(fileName);
				if (this.format === null) {
					this.error = 'El formato del archivo no está admitido. Use CSV, GeoJSON o KML.';
					return Promise.resolve();
				}
				this.content = text;
				this.working = true;
				return this.options.preview(this.format, text).then(function (preview) {
					loc.preview = preview;
					loc.working = false;
				}).catch(function (error) {
					loc.working = false;
					err.errDialog('ImportItemsPreview', 'leer el archivo', error);
				});
			},
			importNow() {
				var loc = this;
				this.working = true;
				return this.options.import(this.format, this.content).then(function (result) {
					loc.importedCount = result.Imported;
					loc.working = false;
				}).catch(function (error) {
					loc.working = false;
					err.errDialog('ImportItems', 'importar los elementos', error);
				});
			}
		}
	};
</script>

<style scoped>
	.fld-value input[type="file"] { width: 100%; }
	.iiIntro { margin-bottom: 12px; padding: 10px 14px; border: 1px solid var(--mp-outline-soft); border-radius: 10px; background: var(--mp-hover-soft); line-height: 1.4; }
	.iiHint { color: var(--mp-text-faint); font-size: 12px; line-height: 1.4; }
	.iiError { margin-top: 4px; color: #a3302a; font-size: 12px; }
	.iiTabs { display: flex; gap: 4px; margin-bottom: 8px; }
	.iiTab { padding: 6px 12px; border: 1px solid var(--mp-outline-soft); border-radius: var(--mp-radius-md); background: var(--mp-surface); color: var(--mp-text); }
	.iiTab.is-active { border-color: var(--mp-selection-strong); font-weight: 600; }
	.iiHelp { display: flex; flex-direction: column; gap: 8px; margin-bottom: 14px; font-size: 13px; line-height: 1.4; }
	.iiColumns { border-collapse: collapse; }
	.iiColumns td { padding: 2px 10px 2px 0; vertical-align: top; }
	.iiColumnName { font-family: monospace; white-space: nowrap; }
	.iiExample { margin: 0; padding: 8px 10px; max-height: 140px; overflow: auto; border: 1px solid var(--mp-outline-soft); border-radius: 8px; background: var(--mp-hover-soft); font-size: 12px; }
	.iiLink { align-self: flex-start; padding: 0; border: 0; background: none; color: var(--mp-selection-strong); font-size: 12px; text-decoration: underline; }
	.iiBox { display: flex; flex-direction: column; gap: 10px; margin-top: 12px; padding: 12px 14px; border: 1px solid var(--mp-outline-soft); border-radius: 10px; }
	.iiSummary { font-weight: 500; }
	.iiTable { width: 100%; border-collapse: collapse; font-size: 12px; }
	.iiTable caption { text-align: left; padding-bottom: 4px; }
	.iiTable th, .iiTable td { padding: 3px 8px 3px 0; text-align: left; vertical-align: top; }
	.iiButtons { display: flex; justify-content: flex-end; gap: 8px; margin-top: 16px; }
	.iiDone { display: flex; flex-direction: column; align-items: center; gap: 10px; padding: 24px; text-align: center; }
	.iiDoneIcon { color: #0f5a36; font-size: 40px; }
	.iiDoneTitle { font-size: 15px; font-weight: 600; }
</style>
