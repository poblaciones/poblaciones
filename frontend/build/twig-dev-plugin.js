const HtmlWebpackPlugin = require('html-webpack-plugin');

// En desarrollo la página no pasa por Twig: se completa lo que allí pone el servidor.
const DEV_VALUES = { page_title: 'Poblaciones', application_name: 'Poblaciones' };

function withoutTwig(html) {
	return html
		.replace(/\{%\s*if[\s\S]*?\{%\s*endif\s*%\}/g, '')
		.replace(/\{\{\s*(\w+)[^}]*\}\}/g, (expression, name) => DEV_VALUES[name] || '');
}

class TwigDevPlugin {
	constructor(fileName) {
		this.fileName = fileName;
	}

	apply(compiler) {
		compiler.hooks.compilation.tap('TwigDevPlugin', (compilation) => {
			HtmlWebpackPlugin.getHooks(compilation).beforeEmit.tap('TwigDevPlugin', (data) => {
				if (data.outputName === this.fileName) {
					data.html = withoutTwig(data.html);
				}
				return data;
			});
		});
	}
}

module.exports = TwigDevPlugin;
