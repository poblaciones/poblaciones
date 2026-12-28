// Se pasa con --import: instala los hooks que permiten cargar los fuentes sin webpack.
import { register } from 'node:module';

register('./_alias-hooks.mjs', import.meta.url);
