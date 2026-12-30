// Convierte en imagen las carátulas que dibuja el reproductor: la lámina se copia dentro de un SVG, que el navegador
// sabe pintar en un canvas. Funciona porque las tipografías y las imágenes del reproductor van incluidas en su texto.

// Las mismas medidas que exige el servidor.
const COVER_WIDTH = 450;
const COVER_HEIGHT = 800;
const SHEET_WIDTH = 1080;
// La lámina del reproductor es vertical, de 9 por 16.
const SHEET_HEIGHT = SHEET_WIDTH * 16 / 9;
const QUALITY = 0.8;
// El reproductor termina de acomodar la lámina en tareas posteriores al dibujo.
const SETTLE_MS = 150;

export async function createCoverPhotographer(player) {
	const css = await playerStyles();
	const stage = document.createElement('div');
	stage.style.cssText = 'position: fixed; left: -10000px; top: 0; width: ' + COVER_WIDTH + 'px; height: ' + COVER_HEIGHT + 'px;';
	document.body.appendChild(stage);

	return {
		/** Devuelve la carátula como JPEG en base64. */
		async take(cover) {
			await player.dibujarPortada(stage, cover);
			await new Promise((resolve) => setTimeout(resolve, SETTLE_MS));
			const image = await photograph(stage.querySelector('.sintesis-lamina'), css);
			player.desmontar(stage);
			return image;
		},
		close() {
			player.desmontar(stage);
			stage.remove();
		}
	};
}

async function playerStyles() {
	const link = document.querySelector('link[href*="sintesis.css"]');
	const response = await fetch(link.href);
	if (!response.ok) {
		throw new Error('No se pudo leer la hoja de estilos del reproductor.');
	}
	return response.text();
}

async function photograph(sheet, css) {
	const copy = sheet.cloneNode(true);
	copy.style.transform = 'none';
	replaceCanvases(sheet, copy);

	const style = document.createElement('style');
	style.textContent = css;
	const wrapper = document.createElement('div');
	wrapper.className = 'sintesis sintesis-portada';
	wrapper.style.cssText = 'width: ' + SHEET_WIDTH + 'px; border-radius: 0;';
	wrapper.appendChild(style);
	wrapper.appendChild(copy);

	const svg = new XMLSerializer().serializeToString(svgContaining(wrapper));

	const picture = new Image();
	picture.src = 'data:image/svg+xml;charset=utf-8,' + encodeURIComponent(svg);
	await picture.decode();

	const canvas = document.createElement('canvas');
	canvas.width = COVER_WIDTH;
	canvas.height = COVER_HEIGHT;
	canvas.getContext('2d').drawImage(picture, 0, 0, COVER_WIDTH, COVER_HEIGHT);
	return canvas.toDataURL('image/jpeg', QUALITY).split(',')[1];
}

function svgContaining(content) {
	// El intérprete de HTML asigna a cada elemento su espacio de nombres.
	const container = document.createElement('div');
	container.innerHTML = '<svg><foreignObject></foreignObject></svg>';
	const svg = container.firstChild;
	svg.setAttribute('width', COVER_WIDTH);
	svg.setAttribute('height', COVER_HEIGHT);
	svg.setAttribute('viewBox', '0 0 ' + SHEET_WIDTH + ' ' + SHEET_HEIGHT);
	const frame = svg.firstChild;
	frame.setAttribute('width', SHEET_WIDTH);
	frame.setAttribute('height', SHEET_HEIGHT);
	frame.appendChild(content);
	return svg;
}

/** Lo dibujado en un canvas no se copia con el elemento. */
function replaceCanvases(original, copy) {
	const sources = original.querySelectorAll('canvas');
	const targets = copy.querySelectorAll('canvas');
	for (let position = 0; position < sources.length; position++) {
		const image = document.createElement('img');
		image.src = sources[position].toDataURL();
		image.style.cssText = sources[position].style.cssText;
		image.width = sources[position].width;
		image.height = sources[position].height;
		targets[position].replaceWith(image);
	}
}
