<template>
	<Modal :title="heading" ref="dialog" @hidden="onHidden" :showOk="false" :clickOutsideToClose="false" :maxWidth="560" :backgroundColor="backgroundColor">
		<div v-if="sent" class="csSent">
			<i class="fas fa-check-circle csSentIcon" aria-hidden="true" />
			<div class="csSentTitle">Comentario enviado</div>
			<div class="csHint">{{ recipientName }} lo recibe entre los elementos recibidos de la cartografía.</div>
			<button type="button" class="mp-btn" @click="close">Cerrar</button>
		</div>

		<div v-else>
			<div class="csIntro">
				<div>{{ kindName }} en «{{ workName }}»</div>
				<div class="csHint">El tipo se decide al marcar en el mapa. Para cambiarlo, se descarta y se marca de nuevo.</div>
			</div>

			<div class="fld">
				<label class="fld-label" for="commentTitle">Título</label>
				<div class="fld-value">
					<input id="commentTitle" type="text" ref="title" v-model="title" maxlength="120" @keydown.enter.prevent="sendIfReady">
					<div v-if="titleMissing" class="csError" role="alert">El título es obligatorio.</div>
				</div>
			</div>
			<div class="fld">
				<label class="fld-label" for="commentText">Comentario</label>
				<div class="fld-value">
					<textarea id="commentText" rows="3" v-model="description"></textarea>
				</div>
			</div>

			<div v-if="submission.SendsAsAccount()" class="csBox csAccount">
				<div class="csAccountText">
					<div>Se envía como {{ userName }}</div>
					<div class="csHint">El autor ve el nombre de la cuenta.</div>
				</div>
				<button type="button" class="mp-icon-btn mp-icon-btn--ghost" title="Enviar de forma anónima" aria-label="Enviar de forma anónima" @click="submission.SendAnonymously()">
					<i class="fas fa-times" />
				</button>
			</div>

			<div v-if="submission.ContactFieldsVisible()" class="csBox">
				<div>Datos de contacto <span class="csHint">(opcionales)</span></div>
				<div class="csContact">
					<input type="text" v-model="submission.name" aria-label="Nombre" placeholder="Nombre">
					<input type="email" v-model="submission.email" aria-label="Correo electrónico" placeholder="Correo electrónico">
				</div>
				<div class="csHint">No es necesario iniciar sesión para comentar. Con un correo, el autor puede pedir aclaraciones.</div>
				<button v-if="submission.CanReturnToAccount()" type="button" class="csLink" @click="submission.ReturnToAccount()">Enviar como {{ userName }}</button>
			</div>

			<div v-if="submission.RequiresCaptcha()" class="csBox csCaptcha">
				<label for="commentCaptcha">{{ captchaQuestion }}</label>
				<div class="csCaptchaRow">
					<input id="commentCaptcha" type="text" inputmode="numeric" maxlength="3" v-model="captchaAnswer" @keydown.enter="solveCaptcha">
					<button type="button" class="csCaptchaButton" :disabled="!canSolveCaptcha" @click="solveCaptcha">Verificar</button>
				</div>
				<div class="csHint">Se pide una sola vez por sesión a quienes no iniciaron sesión.</div>
			</div>

			<div class="csButtons">
				<button type="button" class="mp-btn" @click="close">Cancelar</button>
				<button type="button" class="mp-btn mp-btn--solid" :disabled="!canSend" @click="send">Enviar</button>
			</div>
		</div>
	</Modal>
</template>

<script>
	import Modal from '@/map/components/popups/modal';
	import AnnotationTypes from '@/map/classes/AnnotationTypes';
	import err from '@/common/framework/err';
	import CommentSubmission from '@/map/classes/CommentSubmission';


	// Envío de un elemento al buzón de la cartografía. Funciona sin sesión; en ese caso se verifica una vez por sesión.
	export default {
		name: 'commentSend',
		props: [
			'backgroundColor'
		],
		components: {
			Modal
		},
		data() {
			return {
				submission: new CommentSubmission(false, false),
				options: {},
				title: '',
				description: '',
				titleMissing: false,
				captchaQuestion: '',
				captchaAnswer: '',
				solvingCaptcha: false,
				sending: false,
				sent: false
			};
		},
		computed: {
			heading() {
				return 'Enviar un comentario al autor';
			},
			kindName() {
				return AnnotationTypes.Label(this.options.Type);
			},
			workName() {
				return this.options.WorkName;
			},
			userName() {
				return this.options.UserName;
			},
			recipientName() {
				if (this.options.AuthorName) {
					return this.options.AuthorName;
				}
				return 'Quien administra la cartografía';
			},
			canSend() {
				return this.submission.CanSend() && !this.sending;
			},
			canSolveCaptcha() {
				return this.captchaQuestion !== '' && this.captchaAnswer.trim() !== '' && !this.solvingCaptcha;
			}
		},
		methods: {
			// options: Type, WorkName, AuthorName, UserName, Logged, CaptchaSolved, Geometry,
			// loadCaptcha() (promesa con { Solved, Question }), solveCaptcha(answer) (promesa) y send(payload) (promesa del envío).
			// Devuelve una promesa que se resuelve al cerrarse el popup, con true si el comentario se envió.
			show(options) {
				var loc = this;
				this.options = options;
				this.submission = new CommentSubmission(options.Logged, options.CaptchaSolved);
				this.title = '';
				this.description = '';
				this.titleMissing = false;
				this.captchaQuestion = '';
				this.captchaAnswer = '';
				this.sending = false;
				this.sent = false;
				this.$refs.dialog.show();
				if (this.submission.RequiresCaptcha()) {
					this.loadCaptcha();
				}
				return new Promise(function (resolve) {
					loc.closePromise = resolve;
				});
			},
			onHidden() {
				if (this.closePromise) {
					this.closePromise(this.sent);
					this.closePromise = null;
				}
			},
			loadCaptcha() {
				var loc = this;
				this.captchaAnswer = '';
				return this.options.loadCaptcha().then(function (challenge) {
					if (challenge.Solved) {
						loc.submission.SolveCaptcha();
						return;
					}
					loc.captchaQuestion = challenge.Question;
				}).catch(function (error) {
					err.errDialog('GetCommentCaptcha', 'obtener la verificación', error);
				});
			},
			close() {
				this.$refs.dialog.close();
			},
			solveCaptcha() {
				var loc = this;
				this.solvingCaptcha = true;
				return this.options.solveCaptcha(this.captchaAnswer.trim()).then(function () {
					loc.submission.SolveCaptcha();
					loc.solvingCaptcha = false;
				}).catch(function (error) {
					loc.solvingCaptcha = false;
					err.errDialog('SolveCommentCaptcha', 'verificar que no se trata de un robot', error);
					return loc.loadCaptcha();
				});
			},
			buildPayload() {
				return {
					Type: this.options.Type,
					Title: this.title.trim(),
					Description: this.description,
					Geometry: this.options.Geometry,
					Contact: this.submission.Contact(),
					Anonymous: !this.submission.SendsAsAccount()
				};
			},
			// Enter en el título equivale a «Enviar», solo si el botón está habilitado.
			sendIfReady() {
				if (this.canSend) {
					return this.send();
				}
				return Promise.resolve();
			},
			send() {
				if (this.title.trim() === '') {
					this.titleMissing = true;
					return Promise.resolve();
				}
				var loc = this;
				this.titleMissing = false;
				this.sending = true;
				return this.options.send(this.buildPayload()).then(function () {
					loc.sending = false;
					loc.sent = true;
				}).catch(function (error) {
					loc.sending = false;
					err.errDialog('SendComment', 'enviar el comentario', error);
				});
			}
		}
	};
</script>

<style scoped>
	.fld-value input,
	.fld-value textarea,
	.csContact input {
		box-sizing: border-box;
		width: 100%;
		padding: 6px 10px;
		border: 1px solid var(--mp-outline);
		border-radius: var(--mp-radius-md);
		font: inherit;
	}
	.fld-value textarea {
		resize: vertical;
	}
	.csIntro { margin-bottom: 12px; padding: 10px 14px; border: 1px solid var(--mp-outline-soft); border-radius: 10px; background: var(--mp-hover-soft); line-height: 1.4; }
	.csHint { color: var(--mp-text-faint); font-size: 12px; line-height: 1.4; }
	.csError { margin-top: 4px; color: #a3302a; font-size: 12px; }
	.csBox { display: flex; flex-direction: column; gap: 8px; margin-top: 12px; padding: 12px 14px; border: 1px solid var(--mp-outline-soft); border-radius: 10px; }
	.csAccount { flex-direction: row; align-items: center; }
	.csAccountText { flex: 1; }
	.csContact { display: flex; gap: 10px; }
	.csContact input { flex: 1; min-width: 0; }
	.csLink { align-self: flex-start; padding: 0; border: 0; background: none; color: var(--mp-selection-strong); font-size: 12px; text-decoration: underline; }
	.csCaptchaRow { display: flex; gap: 10px; }
	.csCaptchaRow input { width: 80px; }
	.csCaptchaButton { align-self: flex-start; padding: 6px 12px; border: 1px solid var(--mp-outline); border-radius: var(--mp-radius-md); background: var(--mp-surface); color: var(--mp-text); font-weight: 500; }
	.csButtons { display: flex; justify-content: flex-end; gap: 8px; margin-top: 16px; }
	.csSent { display: flex; flex-direction: column; align-items: center; gap: 10px; padding: 24px; text-align: center; }
	.csSentIcon { color: #0f5a36; font-size: 40px; }
	.csSentTitle { font-size: 15px; font-weight: 600; }
</style>
