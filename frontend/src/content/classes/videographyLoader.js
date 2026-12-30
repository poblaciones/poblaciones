// Reúne lo que hace falta para reproducir una videografía. Sin dependencias, para poder probarlo.

// Cada locución compuesta ocupa varios megabytes en memoria.
const KEPT_LOADS = 6;

export function createVideographyLoader({ loadPlayer, getScript, voiceFolder }) {
	const loads = new Map();

	async function request(videography) {
		const [player, response] = await Promise.all([
			loadPlayer(),
			getScript(videography.PlaceId, videography.Topic, videography.Hash)
		]);
		let narration;
		if (response.Script !== null && response.VoiceIndexVersion) {
			narration = await player.cargarLocucion(response.Script, voiceFolder(), response.VoiceIndexVersion);
		}
		return { player: player, script: response.Script, narration: narration };
	}

	return function load(videography) {
		const key = videography.PlaceId + '/' + videography.Topic + '/' + videography.Hash;
		if (!loads.has(key)) {
			const pending = request(videography).then(undefined, (error) => {
				// Para que un nuevo intento vuelva a pedirla.
				loads.delete(key);
				throw error;
			});
			loads.set(key, pending);
			if (loads.size > KEPT_LOADS) {
				loads.delete(loads.keys().next().value);
			}
		}
		return loads.get(key);
	};
}
