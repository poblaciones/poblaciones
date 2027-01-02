<template>
	<div class="ct-wrap ct-section ct-article">
		<h1>Contacto</h1>
		<p v-if="isSent" class="ct-body" role="status">El mensaje fue enviado. La respuesta llegará al correo indicado.</p>
		<DataLoading v-else-if="isLoading" fills-page />
		<div v-else-if="!isAvailable" class="ct-body">
			<p>El formulario de contacto no está disponible en este momento.</p>
			<p v-if="isAdministrator" class="ct-notice">Falta indicar en config/settings.php la dirección que recibe las consultas: App::Settings()->Content()->ContactEmail.</p>
		</div>
		<form v-else class="ct-form" @submit.prevent="send">
			<label>Nombre
				<input v-model="name" type="text" maxlength="100" required autocomplete="name">
			</label>
			<label>Correo electrónico
				<input v-model="email" type="email" maxlength="150" required autocomplete="email">
			</label>
			<label>Mensaje
				<textarea v-model="message" rows="7" maxlength="4000" required></textarea>
			</label>
			<label>{{ question }}
				<input v-model="answer" type="text" inputmode="numeric" maxlength="3" required autocomplete="off">
			</label>
			<p v-if="error" class="ct-form-error" role="alert">{{ error }}</p>
			<p><button type="submit" class="ct-button" :disabled="isSending">Enviar</button></p>
		</form>
	</div>
</template>

<script>
import Api from '../classes/Api';
import site from '../classes/site';
import { isAdministrator } from '../classes/account';
import DataLoading from '../components/DataLoading.vue';

export default {
	name: 'ContactPage',
	components: { DataLoading },
	data() {
		return { isLoading: true, isAvailable: false, isSending: false, isSent: false, question: '', name: '', email: '', message: '',
			answer: '', error: '' };
	},
	computed: {
		isAdministrator() {
			return isAdministrator(site.account);
		}
	},
	created() {
		this.loadForm();
	},
	methods: {
		loadForm() {
			return Api.getContactForm().then((form) => {
				this.isAvailable = form.Available;
				this.question = form.Question;
				this.answer = '';
			}).finally(() => {
				this.isLoading = false;
			});
		},
		send() {
			this.isSending = true;
			this.error = '';
			const fields = { name: this.name, email: this.email, message: this.message, answer: this.answer };
			Api.sendContactMessage(fields).then(() => {
				this.isSent = true;
			}, (failure) => this.showFailure(failure)).finally(() => {
				this.isSending = false;
			});
		},
		// Cada verificación sirve para un envío: después de un rechazo se pide otra.
		showFailure(failure) {
			const message = Api.publicMessage(failure);
			if (message === null) {
				throw failure;
			}
			this.error = message;
			return this.loadForm();
		}
	}
};
</script>
