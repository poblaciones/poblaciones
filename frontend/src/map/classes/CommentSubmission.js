export default CommentSubmission;

// Estado del envío de un comentario al buzón de la cartografía.
// logged: hay sesión. captchaSolved: ya se resolvió la verificación en esta sesión de PHP.
function CommentSubmission(logged, captchaSolved) {
	this.logged = !!logged;
	this.captchaSolved = !!captchaSolved;
	this.anonymous = false;
	this.name = '';
	this.email = '';
}

// La verificación se pide una sola vez por sesión, solo a quien no inició sesión.
CommentSubmission.prototype.RequiresCaptcha = function () {
	if (this.logged) {
		return false;
	}
	return !this.captchaSolved;
};

CommentSubmission.prototype.SolveCaptcha = function () {
	this.captchaSolved = true;
};

CommentSubmission.prototype.CanSend = function () {
	return !this.RequiresCaptcha();
};

// Con sesión se envía con la cuenta, salvo que se pida enviar de forma anónima.
CommentSubmission.prototype.SendsAsAccount = function () {
	return this.logged && !this.anonymous;
};

CommentSubmission.prototype.SendAnonymously = function () {
	this.anonymous = true;
};

CommentSubmission.prototype.ReturnToAccount = function () {
	this.anonymous = false;
};

CommentSubmission.prototype.ContactFieldsVisible = function () {
	return !this.SendsAsAccount();
};

CommentSubmission.prototype.CanReturnToAccount = function () {
	return this.logged && this.anonymous;
};

// Datos opcionales de contacto: solo se envían si no se usa la cuenta.
CommentSubmission.prototype.Contact = function () {
	if (this.SendsAsAccount()) {
		return { Name: '', Email: '' };
	}
	return { Name: this.name.trim(), Email: this.email.trim() };
};
