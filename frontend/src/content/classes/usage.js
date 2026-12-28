// Cada suceso se cuenta una sola vez por reproducción; el tráfico estimado se informa al cerrar.
export function createUsageTracker(videoId, send, sendOnExit) {
	const reported = {};
	let furthestFraction = 0;

	function reportOnce(event) {
		if (!reported[event]) {
			reported[event] = true;
			send(videoId, event, 0);
		}
	}

	return {
		playing() {
			reportOnce('play');
		},
		progress(fraction) {
			furthestFraction = Math.max(furthestFraction, Math.min(1, fraction));
			if (furthestFraction >= 0.5) {
				reportOnce('half');
			}
			if (furthestFraction >= 0.98) {
				reportOnce('end');
			}
		},
		close(isLeavingPage) {
			if (reported.play && !reported.bytes) {
				reported.bytes = true;
				if (isLeavingPage) {
					sendOnExit(videoId, 'bytes', furthestFraction);
				} else {
					send(videoId, 'bytes', furthestFraction);
				}
			}
		}
	};
}
