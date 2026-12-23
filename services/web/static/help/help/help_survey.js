/**
 * «¿Le resultó útil este artículo?» (`[data-ay-help-survey]`, con la dirección que registra la respuesta). «Sí» se
 * registra en el momento; «No» pide un comentario, que figura en las estadísticas de la ayuda.
 */
export class HelpSurvey {
	#section;
	#http;
	#dialogs;
	#question;
	#form;
	#thanks;

	constructor(section, services) {
		this.#section = section;
		this.#http = services.http;
		this.#dialogs = services.dialogs;
		this.#question = section.querySelector('[data-ay-survey-question]');
		this.#form = section.querySelector('[data-ay-survey-form]');
		this.#thanks = section.querySelector('[data-ay-survey-thanks]');
		for (const button of section.querySelectorAll('[data-ay-survey-answer]')) {
			button.addEventListener('click', () => this.Answer(button.dataset.aySurveyAnswer == '1', button));
		}
		this.#form.addEventListener('submit', (event) => {
			event.preventDefault();
			this.SendComment();
		});
	}

	async Answer(useful, button) {
		for (const other of this.#section.querySelectorAll('[data-ay-survey-answer]')) {
			other.setAttribute('aria-pressed', String(other === button));
		}
		if (useful) {
			await this.#Send({ useful: '1' }, 'Gracias por indicarlo.');
			return;
		}
		this.#form.hidden = false;
		this.#form.querySelector('textarea').focus();
	}

	async SendComment() {
		await this.#Send({ useful: '0', comment: this.#form.elements.comment.value }, 'Gracias. El comentario quedó registrado.');
	}

	async #Send(fields, message) {
		fields.path = this.#section.dataset.path;
		try {
			await this.#http.PostForm(this.#section.dataset.ayHelpSurvey, fields);
		} catch (error) {
			if (error.name == 'ServerMessageError') {
				await this.#dialogs.Message(error.message);
				return;
			}
			throw error;
		}
		this.#question.hidden = true;
		this.#form.hidden = true;
		this.#thanks.querySelector('span').textContent = message;
		this.#thanks.hidden = false;
	}
}
