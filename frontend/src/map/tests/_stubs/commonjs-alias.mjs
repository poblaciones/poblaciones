// Permite cargar módulos CommonJS reales de common que requieren con el alias '@/common/' de webpack.
// Los módulos de red se reemplazan por dobles de prueba (carpeta _stubs).
import Module from 'node:module';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const stubsDir = path.dirname(fileURLToPath(import.meta.url));
export const commonRoot = path.resolve(stubsDir, '..', '..', '..', 'common');

const doubles = {
	'@/common/js/axiosClient': path.join(stubsDir, 'axiosClient.cjs')
};

if (Module._commonAliasInstalled !== true) {
	const originalResolve = Module._resolveFilename;
	Module._resolveFilename = function (request, ...rest) {
		if (doubles[request]) {
			return doubles[request];
		}
		if (request.startsWith('@/common/')) {
			return originalResolve.call(this, path.join(commonRoot, request.substring('@/common/'.length)), ...rest);
		}
		return originalResolve.call(this, request, ...rest);
	};
	Module._commonAliasInstalled = true;
}
