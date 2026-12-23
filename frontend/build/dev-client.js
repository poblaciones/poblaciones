/* eslint-disable */
require('eventsource-polyfill')
var hotClient = require('webpack-hot-middleware/client?noInfo=true&reload=true&autoConnect=false')

// El rango es el que abre dev-server.js: 41 puertos a partir del de la página más 10.
var reloadPort = Number(window.location.port) + 10 + Math.floor(Math.random() * 41)
hotClient.setOptionsAndConnect({
  path: 'https://' + window.location.hostname + ':' + reloadPort + '/__webpack_hmr'
})

hotClient.subscribe(function (event) {
  if (event.action === 'reload') {
    window.location.reload()
  }
})
