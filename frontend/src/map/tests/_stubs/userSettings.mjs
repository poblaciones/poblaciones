// Carga el userSettings.js real de common, con el doble de axiosClient (disponible como axiosDouble).
import { createRequire } from 'node:module';
import path from 'node:path';
import { commonRoot } from './commonjs-alias.mjs';

const require = createRequire(import.meta.url);
export default require(path.join(commonRoot, 'js', 'userSettings.js'));
export const axiosDouble = require('./axiosClient.cjs');
