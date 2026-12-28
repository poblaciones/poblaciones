import { report } from './_harness.mjs';

await import('./routes.test.mjs');
await import('./viewerQueue.test.mjs');
await import('./generality.test.mjs');
await import('./classes.test.mjs');

await report();
