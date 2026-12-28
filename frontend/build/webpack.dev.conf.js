const { VueLoaderPlugin } = require('vue-loader')
var utils = require('./utils');
var webpack = require('webpack');
var config = require('../config');
var merge = require('webpack-merge');
var baseWebpackConfig = require('./webpack.base.conf');
var HtmlWebpackPlugin = require('html-webpack-plugin');
var TwigDevPlugin = require('./twig-dev-plugin');

process.traceDeprecation = true;
// add hot-reload related code to entry chunks
Object.keys(baseWebpackConfig.entry).forEach(function (name) {
	baseWebpackConfig.entry[name] = ['./build/dev-client'].concat(baseWebpackConfig.entry[name]);
});

module.exports = merge(baseWebpackConfig, {
	mode: 'development',
	module: {
		rules: utils.styleLoaders({ sourceMap: config.dev.cssSourceMap })
	},

	// cheap-module-eval-source-map is faster for development
	devtool: 'source-map',
	plugins: [
		new VueLoaderPlugin(),
		new TwigDevPlugin('content.html'),
		new webpack.DefinePlugin({
			'process.env': config.dev.env,
		}),
		// https://github.com/glenjamin/webpack-hot-middleware#installation--usage
		new webpack.HotModuleReplacementPlugin(),
		new webpack.NoEmitOnErrorsPlugin(),
		// https://github.com/ampedandwired/html-webpack-plugin
		new HtmlWebpackPlugin({
			filename: 'backoffice.html',
			template: 'backoffice.html',
			metadata: {
				maps_api: ''
			},
			chunks: ['appBackoffice'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'admins.html',
			template: 'admins.html',
			metadata: {
				maps_api: ''
			},
			chunks: ['appAdmin'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'packs.html',
			template: 'packs.html',
			metadata: {
				maps_api: ''
			},
			chunks: ['appPacks'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'studio.html',
			template: 'studio.html',
			metadata: {},
			chunks: ['appStudio'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'content.html',
			template: 'content.html',
			metadata: {
				base_path: '/content'
			},
			chunks: ['appContent'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'table.html',
			template: 'table.html',
			metadata: {

			},
			chunks: ['appTable'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'credentials.html',
			template: 'credentials.html',
			metadata: {

			},
			chunks: ['appCred'],
			inject: true
		}),
		new HtmlWebpackPlugin({
			filename: 'index.html',
			template: 'index.html',
			metadata: {
				maps_api: '',
				google_analytics_key: config.dev.env.google_analytics_key.replace(/"/g, ''),
				add_this_key: config.dev.env.add_this_key.replace(/"/g, ''),
			},
			chunks: ['app'],
			inject: true
		})
	]
});
