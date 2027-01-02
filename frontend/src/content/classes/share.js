/** Abre el menú de compartir del dispositivo o, donde no existe, copia la dirección. Devuelve si la copió. */
export async function shareAddress(title, url) {
	if (navigator.share) {
		try {
			await navigator.share({ title: title, url: url });
		} catch (error) {
			// Cerrar el menú sin elegir no es una falla.
			if (error.name !== 'AbortError') {
				throw error;
			}
		}
		return false;
	}
	await navigator.clipboard.writeText(url);
	return true;
}
