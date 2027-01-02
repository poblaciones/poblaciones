import { report } from './_harness.mjs';

await import('./routes.test.mjs');
await import('./viewerQueue.test.mjs');
await import('./reels.test.mjs');
await import('./generality.test.mjs');
await import('./classes.test.mjs');
await import('./videography.test.mjs');
await import('./videographyLoader.test.mjs');
await import('./coverBatcher.test.mjs');

await report();
