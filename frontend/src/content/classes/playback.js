// En la pestaña se reproduce un solo video o videografía a la vez: el que empieza detiene al anterior.
let current = null;

/** «stop» detiene a «owner» cuando otro empieza a reproducirse. */
export function takePlayback(owner, stop) {
	const previous = current;
	current = { owner: owner, stop: stop };
	if (previous !== null && previous.owner !== owner) {
		previous.stop();
	}
}

export function releasePlayback(owner) {
	if (current !== null && current.owner === owner) {
		current = null;
	}
}

/** Incluye a cualquier elemento «video» o «audio» de la página, también los del cuerpo de una novedad. */
export function watchMediaElements(root) {
	// «play» no se propaga: se lo toma en la fase de captura.
	root.addEventListener('play', (event) => {
		const media = event.target;
		takePlayback(media, () => media.pause());
	}, true);
}
