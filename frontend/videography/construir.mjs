/** Arma static/videography/sintesis.js y sintesis.css: «npm install» y «npm run construir» en esta carpeta. */
import {readFile} from 'node:fs/promises';
import path from 'node:path';
import {fileURLToPath} from 'node:url';
import {build} from 'esbuild';

const aqui = path.dirname(fileURLToPath(import.meta.url));

// El isotipo se usa como máscara dentro de url(…) sin comillas: en texto plano sus paréntesis la cortarían.
const svgEnBase64 = {
  name: 'svg-en-base64',
  setup(construccion) {
    construccion.onLoad({filter: /\.svg$/}, async (pedido) => {
      const contenido = await readFile(pedido.path);
      return {contents: `export default "data:image/svg+xml;base64,${contenido.toString('base64')}"`, loader: 'js'};
    });
  },
};

const resultado = await build({
  absWorkingDir: aqui,
  entryPoints: {sintesis: 'sintesis/index.js'},
  outdir: '../static/videography',
  bundle: true,
  minify: true,
  metafile: true,
  format: 'iife',
  target: ['es2020'],
  jsx: 'automatic',
  jsxImportSource: 'preact',
  plugins: [svgEnBase64],
  loader: {'.png': 'dataurl', '.woff2': 'dataurl', '.js': 'jsx'},
  alias: {
    react: 'preact/compat',
    remotion: path.join(aqui, 'motor/remotion.jsx'),
    // Las tipografías se declaran en motor/fuentes.css, solo con los juegos de caracteres que se usan.
    '@fontsource-variable/open-sans/wdth.css': path.join(aqui, 'motor/vacio.css'),
    '@fontsource/archivo-black/400.css': path.join(aqui, 'motor/vacio.css'),
  },
});

Object.entries(resultado.metafile.outputs).forEach(([archivo, datos]) => {
  console.log(`${archivo}: ${(datos.bytes / 1024).toFixed(0)} KB`);
});
