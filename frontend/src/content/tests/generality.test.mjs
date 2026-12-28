// El sitio tiene que servir para otro país: ningún nombre, nivel, relevamiento ni año puede estar escrito en el código.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, it, expect } from './_harness.mjs';

const sourceRoot = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..', '..');
const FORBIDDEN = /\b(argentina|provincias?|municipios?|censos?|indec|caba|18[5-9]\d|19\d\d|20\d\d|2100)\b/i;

function listSources(folder) {
	const sources = [];
	fs.readdirSync(folder, { withFileTypes: true }).forEach(function (entry) {
		const fullPath = path.join(folder, entry.name);
		if (entry.isDirectory()) {
			if (entry.name !== 'tests') {
				sources.push(...listSources(fullPath));
			}
		} else if (/\.(js|vue)$/.test(entry.name)) {
			sources.push(fullPath);
		}
	});
	return sources;
}

function withoutComments(source) {
	return source
		.replace(/\/\*[\s\S]*?\*\//g, '')
		.replace(/<!--[\s\S]*?-->/g, '')
		.replace(/(^|\s)\/\/.*$/gm, '$1');
}

describe('Generalidad');

it('content y studio no nombran al país, sus niveles, sus relevamientos ni años', () => {
	const found = [];
	['content', 'studio'].forEach(function (moduleName) {
		listSources(path.join(sourceRoot, moduleName)).forEach(function (file) {
			const match = withoutComments(fs.readFileSync(file, 'utf8')).match(FORBIDDEN);
			if (match !== null) {
				found.push(path.relative(sourceRoot, file) + ': ' + match[0]);
			}
		});
	});
	expect(found).toEqual([]);
});
