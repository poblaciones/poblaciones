// Recorre por tramos las videografías, dibuja las carátulas que faltan y las sube. Sin dependencias, para poder probarlo.

export async function generateCovers(db, photographer, onProgress, isCancelled) {
	const progress = { generated: 0, reviewed: 0, total: 0 };
	let after = 0;
	let isDone = false;
	while (!isDone && !isCancelled()) {
		const step = await db.GetPendingVideographyCovers(after);
		for (const pending of step.Covers) {
			const image = await photographer.take(pending.Cover);
			const result = await db.StoreVideographyCover(pending.Id, pending.Hash, image);
			if (result.Stored) {
				progress.generated++;
			}
		}
		after = step.AfterId;
		isDone = step.Done;
		progress.reviewed += step.Processed;
		progress.total = step.Total;
		onProgress(progress);
	}
	return progress;
}
