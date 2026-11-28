<template>
	<Modal :title="title" ref="dialog" @ok="answer(true)" @cancel="answer(false)" @hidden="onHidden" :showCancel="true" :showOk="true"
				 :okText="confirmText" okClass="mp-btn mp-btn--solid caButton" cancelClass="mp-btn caButton" :clickOutsideToClose="true" :maxWidth="460" :backgroundColor="backgroundColor">
		<div class="caText">{{ text }}</div>
		<div v-if="question" class="caQuestion">{{ question }}</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';

	// Confirmación de una acción del visor. show() devuelve una promesa que se resuelve con true al confirmar
	// y con false al cancelar o cerrar.
	export default {
		name: 'confirmAction',
		components: {
			Modal
		},
		props: [
			'backgroundColor'
		],
		data() {
			return {
				title: '',
				text: '',
				question: '',
				confirmText: 'Aceptar',
				confirmed: false,
				closePromise: null
			};
		},
		methods: {
			// options: title, text, question (opcional) y confirmText (por defecto «Aceptar»).
			show(options) {
				var loc = this;
				this.title = options.title;
				this.text = options.text;
				this.question = options.question || '';
				this.confirmText = options.confirmText || 'Aceptar';
				this.confirmed = false;
				this.$refs.dialog.show();
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			answer(confirmed) {
				this.confirmed = confirmed;
				this.$refs.dialog.close();
				this.onHidden();
			},
			// El modal avisa cualquier cierre (botón, X o clic afuera); la promesa se resuelve una sola vez.
			onHidden() {
				if (this.closePromise) {
					this.closePromise(this.confirmed);
					this.closePromise = null;
				}
			}
		}
	};
</script>

<style scoped>
	.caText { padding: 5px 0 10px; font-size: 15px; line-height: 1.5; }
	.caQuestion { color: var(--mp-text); font-size: 15px; font-weight: 500; }
</style>

<!-- Los botones los dibuja el modal: la clase no se puede acotar a este componente. -->
<style>
	.caButton { min-width: 96px; padding: 9px 22px; font-size: 15px; }
</style>
