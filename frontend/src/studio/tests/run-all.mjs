import { report } from './_harness.mjs';

await import('./context.test.mjs');
await import('./adminLinks.test.mjs');
await import('./chapters.test.mjs');
await import('./conversion.test.mjs');
await import('./videographyTexts.test.mjs');

await report();
