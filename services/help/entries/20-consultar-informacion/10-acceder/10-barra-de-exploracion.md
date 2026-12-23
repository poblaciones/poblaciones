---
title: La barra de exploración
summary: Las tres funciones para consultar el catálogo, la posición de la barra y los atajos de teclado.
keywords: barra, explorar, filtrar, buscar, atajos, teclado, Ctrl E, Ctrl F, Ctrl B, mover la barra
goto: map
code: frontend/src/map/
updated: 2026-12-22
---
El visor permite incorporar información al mapa por medio de la barra de exploración, que ofrece tres funciones:

- **Explorar (+)**: busca indicadores y regiones (delimitaciones) y los agrega al mapa.
- **Filtrar**: acota la información a una zona geográfica (ej. la provincia de Catamarca, el partido de San Martín, el barrio de Palermo). También permite mostrar en el mapa los límites de esas zonas.
- **Buscar**: encuentra indicadores, zonas y lugares por medio de texto libre.

::: image barra-de-exploracion-y-selector-de.png
summary: Barra de exploración y selector de mapa
captured: 2026-12-18
:::

Se mantiene abierto un solo panel por vez: al abrir otro, el anterior se cierra. Los paneles se cierran con el botón (×), con la tecla Esc o con un clic fuera de ellos. Al volver a abrirlos, conservan la categoría o la última búsqueda realizada.

## Posición de la barra

La barra puede ubicarse arriba, en el medio o abajo, siempre sobre el borde izquierdo del visor. Para moverla, se la arrastra desde la marca que aparece al situar el puntero sobre ella. Durante el arrastre se resaltan las zonas de destino.

Cuando la barra está en la parte inferior, el botón de indicadores pasa a ser el último, y el selector de mapa se corre hacia la derecha para no superponerse.

## Atajos de teclado

| Teclas | Acción |
| --- | --- |
| + | Abre el panel Explorar |
| Ctrl + E | Abre el panel Explorar |
| Ctrl + F | Abre el panel Filtrar |
| Ctrl + B | Abre el panel Buscar |
| Flechas arriba y abajo, y Enter | Recorren y eligen los elementos de los paneles |
