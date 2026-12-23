/**
 * Acceso al documento. Es la única capa del núcleo que conoce el DOM: el resto recibe los
 * elementos o el documento por parámetro.
 */
export class Dom {
	static OnReady(documentRef, callback) {
		if (documentRef.readyState == 'loading') {
			documentRef.addEventListener('DOMContentLoaded', callback);
			return;
		}
		callback();
	}

	/**
	 * Desplaza la página lo justo para que el elemento se vea entero: hacia arriba hasta que su tope llegue al de la ventana, o
	 * hacia abajo hasta que su pie llegue al de la ventana, sin pasar el tope. Si ya se ve, no la mueve.
	 */
	static RevealInView(element) {
		const windowRef = element.ownerDocument.defaultView;
		const rectangle = element.getBoundingClientRect();
		if (rectangle.top < 0) {
			windowRef.scrollBy(0, rectangle.top);
		} else if (rectangle.bottom > windowRef.innerHeight) {
			windowRef.scrollBy(0, Math.min(rectangle.bottom - windowRef.innerHeight, rectangle.top));
		}
	}

	static QueryAll(root, selector) {
		return Array.from(root.querySelectorAll(selector));
	}

	/**
	 * Crea un elemento con sus atributos y su texto. El texto se asigna como texto, nunca como HTML.
	 */
	static Create(documentRef, tagName, attributes = {}, text = '') {
		const element = documentRef.createElement(tagName);
		for (const name of Object.keys(attributes)) {
			element.setAttribute(name, attributes[name]);
		}
		element.textContent = text;
		return element;
	}
}
