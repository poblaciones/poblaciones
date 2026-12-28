// Geometría de los dibujos de las láminas.

const CIRCLE_GAP = 3;

/** Ubica cada círculo en el lugar libre más cercano al centro, sobre una elipse para aprovechar el ancho. */
export function packCircles(radii) {
	const placed = [];
	for (const radius of radii) {
		placed.push(freeSpot(placed, radius));
	}
	return placed;
}

function freeSpot(placed, radius) {
	for (let distance = 0; ; distance += 2) {
		for (let degrees = 0; degrees < 360; degrees += 6) {
			const angle = degrees * Math.PI / 180;
			const x = distance * 1.5 * Math.cos(angle);
			const y = distance * Math.sin(angle);
			const isFree = placed.every((other) => Math.hypot(other.x - x, other.y - y) >= other.radius + radius + CIRCLE_GAP);
			if (isFree) {
				return { x: x, y: y, radius: radius };
			}
		}
	}
}

/** Círculos de área proporcional al valor, con el recuadro que los contiene. */
export function bubblesOf(rows, largestRadius) {
	const sorted = [...rows].sort((first, second) => second.Value - first.Value);
	const maximum = sorted[0].Value;
	const radii = sorted.map((row) => Math.max(4, largestRadius * Math.sqrt(row.Value / maximum)));
	const circles = packCircles(radii).map((circle, index) => ({ ...circle, row: sorted[index] }));
	const left = Math.min(...circles.map((circle) => circle.x - circle.radius));
	const top = Math.min(...circles.map((circle) => circle.y - circle.radius));
	const right = Math.max(...circles.map((circle) => circle.x + circle.radius));
	const bottom = Math.max(...circles.map((circle) => circle.y + circle.radius));
	return { circles: circles, viewBox: [left, top, right - left, bottom - top].join(' ') };
}

/** Puntos geográficos llevados a un recuadro de 400 por 300, conservando la forma. */
export function projectPoints(points) {
	const latitude = points.reduce((sum, point) => sum + point[1], 0) / points.length;
	const stretch = Math.cos(latitude * Math.PI / 180);
	const xs = points.map((point) => point[0] * stretch);
	const ys = points.map((point) => -point[1]);
	const left = Math.min(...xs);
	const top = Math.min(...ys);
	const scale = Math.min(400 / Math.max(0.0001, Math.max(...xs) - left), 300 / Math.max(0.0001, Math.max(...ys) - top));
	return xs.map((x, index) => [(x - left) * scale, (ys[index] - top) * scale]);
}
