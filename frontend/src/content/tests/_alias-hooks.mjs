// Carga los fuentes reales bajo Node: resuelve el alias '@/' y los imports sin extensión,
// y de cada .vue sirve solamente el bloque <script>.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const sourceRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');

function resolveWithExtension(basePath) {
	for (const candidate of [basePath, basePath + '.js', basePath + '.vue']) {
		if (fs.existsSync(candidate) && fs.statSync(candidate).isFile()) {
			return pathToFileURL(candidate).href;
		}
	}
	throw new Error('No se encontró el fuente: ' + basePath);
}

export function resolve(specifier, context, nextResolve) {
	if (specifier.startsWith('@/')) {
		return { url: resolveWithExtension(path.join(sourceRoot, specifier.substring(2))), shortCircuit: true };
	}
	const isRelative = specifier.startsWith('./') || specifier.startsWith('../');
	if (isRelative && context.parentURL && context.parentURL.startsWith('file://')) {
		const parentFolder = path.dirname(fileURLToPath(context.parentURL));
		return { url: resolveWithExtension(path.resolve(parentFolder, specifier)), shortCircuit: true };
	}
	return nextResolve(specifier, context);
}

export function load(url, context, nextLoad) {
	const isProjectSource = url.startsWith('file://') && fileURLToPath(url).startsWith(sourceRoot + path.sep)
		&& !url.includes('/node_modules/');
	if (isProjectSource && url.endsWith('.vue')) {
		const script = fs.readFileSync(fileURLToPath(url), 'utf8').match(/<script>([\s\S]*?)<\/script>/);
		if (script === null) {
			throw new Error('El .vue no contiene bloque <script>: ' + url);
		}
		return { format: 'module', source: script[1], shortCircuit: true };
	}
	if (isProjectSource && url.endsWith('.js')) {
		let source = fs.readFileSync(fileURLToPath(url), 'utf8');
		// Los módulos comunes usan «module.exports»: webpack los admite y Node no, en un módulo ES.
		if (source.includes('module.exports =')) {
			source = source.replace(/^const (\w+) = require\(('[^']+')\);/gm, 'import $1 from $2;');
			source = 'const module = { exports: {} };\n' + source + '\nexport default module.exports;';
		}
		return { format: 'module', source: source, shortCircuit: true };
	}
	return nextLoad(url, context);
}
