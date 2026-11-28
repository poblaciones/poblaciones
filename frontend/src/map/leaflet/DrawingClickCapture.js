export default DrawingClickCapture;

// Durante un dibujo (zona circular o anotación), el cursor queda en cruz sobre todo el mapa, también sobre las
// etiquetas (clase drawing-active), y los clics sobre elementos hijos se redirigen al mapa para que no los tome
// una etiqueta o un overlay.
function DrawingClickCapture(container) {
	this.container = container;
	this.handler = null;
}

DrawingClickCapture.prototype.Start = function () {
	var container = this.container;
	container.classList.add('drawing-active');
	if (this.handler !== null) {
		return;
	}
	this.handler = function (e) {
		if (e.target !== container) {
			e.stopPropagation();
			var newEvent = new MouseEvent('click', {
				bubbles: true,
				cancelable: true,
				clientX: e.clientX,
				clientY: e.clientY
			});
			container.dispatchEvent(newEvent);
		}
	};
	container.addEventListener('click', this.handler, true);
};

DrawingClickCapture.prototype.Stop = function () {
	this.container.classList.remove('drawing-active');
	if (this.handler !== null) {
		this.container.removeEventListener('click', this.handler, true);
		this.handler = null;
	}
};
