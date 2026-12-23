/**
 * Las marcas del Markdown de la ayuda aplicadas a la selección de un área de texto. Cada operación recibe el texto y la
 * selección (`{ value, start, end }`) y devuelve el texto nuevo con la selección que corresponde.
 */
export class TextFormatting {
	/** Encierra la selección (o, si no hay, un texto de ejemplo, que queda seleccionado). */
	static Wrap(state, before, after, placeholder) {
		let selected = state.value.substring(state.start, state.end);
		if (selected == '') {
			selected = placeholder;
		}
		const value = state.value.substring(0, state.start) + before + selected + after + state.value.substring(state.end);
		const start = state.start + before.length;
		return { value: value, start: start, end: start + selected.length };
	}

	/** Antepone una marca a cada línea alcanzada por la selección (`## `, `- `). */
	static PrefixLines(state, prefix) {
		return TextFormatting.#MapLines(state, (line) => prefix + line.replace(/^(## |### |- |\d+\. )/, ''));
	}

	/** Numera las líneas alcanzadas por la selección (`1. `, `2. `…). */
	static NumberLines(state) {
		let number = 0;
		return TextFormatting.#MapLines(state, (line) => {
			number++;
			return number + '. ' + line.replace(/^(- |\d+\. )/, '');
		});
	}

	static #MapLines(state, transform) {
		const lineStart = state.value.lastIndexOf('\n', state.start - 1) + 1;
		let lineEnd = state.value.indexOf('\n', state.end);
		if (lineEnd < 0) {
			lineEnd = state.value.length;
		}
		const lines = state.value.substring(lineStart, lineEnd).split('\n').map(transform);
		const replaced = lines.join('\n');
		return {
			value: state.value.substring(0, lineStart) + replaced + state.value.substring(lineEnd),
			start: lineStart,
			end: lineStart + replaced.length,
		};
	}
}
