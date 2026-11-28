// Carga el speech.js real de common (CommonJS que usa alias de webpack).
import { createRequire } from 'node:module';
import path from 'node:path';
import { commonRoot } from './commonjs-alias.mjs';

const require = createRequire(import.meta.url);
export default require(path.join(commonRoot, 'js', 'speech.js'));
