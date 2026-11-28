export default DrawingHint;

const OFFSET_PX = 18;

// Tooltip que sigue al cursor dentro del mapa. No captura eventos del mouse.
function DrawingHint(container) {
	this.container = container;
	this.element = document.createElement('div');
	this.element.className = 'mp-draw-hint';
	this.element.style.display = 'none';
	container.appendChild(this.element);
	this.visible = false;
	var self = this;
	this.onMove = function (event) {
		self.moveTo(event);
	};
	this.onLeave = function () {
		self.element.style.display = 'none';
	};
	container.addEventListener('mousemove', this.onMove);
	container.addEventListener('mouseleave', this.onLeave);
}

DrawingHint.prototype.Show = function (text) {
	this.visible = true;
	this.element.textContent = text;
};

DrawingHint.prototype.SetText = function (text) {
	this.element.textContent = text;
};

DrawingHint.prototype.Hide = function () {
	this.visible = false;
	this.element.style.display = 'none';
};

DrawingHint.prototype.Dispose = function () {
	this.container.removeEventListener('mousemove', this.onMove);
	this.container.removeEventListener('mouseleave', this.onLeave);
	this.container.removeChild(this.element);
};

DrawingHint.prototype.moveTo = function (event) {
	if (this.visible === false) {
		return;
	}
	var bounds = this.container.getBoundingClientRect();
	var x = event.clientX - bounds.left + OFFSET_PX;
	var y = event.clientY - bounds.top + OFFSET_PX;
	this.element.style.display = 'block';
	if (x + this.element.offsetWidth > bounds.width) {
		x = event.clientX - bounds.left - OFFSET_PX - this.element.offsetWidth;
	}
	if (y + this.element.offsetHeight > bounds.height) {
		y = event.clientY - bounds.top - OFFSET_PX - this.element.offsetHeight;
	}
	this.element.style.left = Math.max(0, x) + 'px';
	this.element.style.top = Math.max(0, y) + 'px';
};
