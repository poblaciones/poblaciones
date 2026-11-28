<template>
	<Modal :title="title" ref="dialog" @ok="onSave" @cancel="onCancel" @hidden="onHidden" :clickOutsideToClose="false"
				 :showCancel="true" :showOk="true" okText="Guardar" okClass="mp-btn mp-btn--solid" :maxWidth="480" :backgroundColor="backgroundColor">
		<div class="fld">
			<label class="fld-label" for="blockText">{{ label }}</label>
			<div class="fld-value">
				<textarea id="blockText" ref="text" rows="5" v-model="text" maxlength="4000"></textarea>
				<div v-if="textMissing" class="beError" role="alert">El texto es obligatorio.</div>
			</div>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';

	// Alta y edición de un bloque de un comentario. show() devuelve una promesa con el texto guardado,
	// o con null si se cancela o se cierra.
	export default {
		name: 'blockEdit',
		components: {
			Modal
		},
		props: [
			'backgroundColor'
		],
		data() {
			return {
				title: '',
				label: '',
				text: '',
				textMissing: false,
				result: null,
				closePromise: null
			};
		},
		methods: {
			// options: title, label y text (el texto actual al editar; vacío al responder).
			show(options) {
				var loc = this;
				this.title = options.title;
				this.label = options.label;
				this.text = options.text || '';
				this.textMissing = false;
				this.result = null;
				this.$refs.dialog.show();
				setTimeout(function () {
					loc.$refs.text.focus();
					loc.$refs.text.select();
				}, 100);
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			onSave() {
				var trimmed = this.text.trim();
				if (trimmed === '') {
					this.textMissing = true;
					return;
				}
				this.result = trimmed;
				this.$refs.dialog.close();
				this.onHidden();
			},
			onCancel() {
				this.result = null;
				this.$refs.dialog.close();
				this.onHidden();
			},
			// El modal avisa cualquier cierre (botón, X o clic afuera); la promesa se resuelve una sola vez.
			onHidden() {
				if (this.closePromise) {
					this.closePromise(this.result);
					this.closePromise = null;
				}
			}
		}
	};
</script>

<style scoped>
	.fld-value textarea {
		box-sizing: border-box;
		width: 100%;
		padding: 6px 10px;
		border: 1px solid var(--mp-outline);
		border-radius: var(--mp-radius-md);
		font: inherit;
		resize: vertical;
	}
	.beError {
		margin-top: 4px;
		color: #a3302a;
		font-size: 12px;
	}
</style>
