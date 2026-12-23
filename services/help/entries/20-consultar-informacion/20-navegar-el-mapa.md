---
title: Navegar el mapa
summary: Zoom, desplazamiento, ficha de información, selección de una zona y herramientas del botón derecho.
keywords: zoom, desplazar, ficha, seleccionar zona, StreetView, Google Maps, OpenStreetMap, coordenadas, medir, Claude, ChatGPT
goto: map
code: frontend/src/map/
updated: 2026-12-23
---
El visor permite desplazarse por el mapa, cambiar la escala y consultar información de zonas específicas.

## Zoom y desplazamiento

La rueda del mouse acerca o aleja la vista. Para cambiar de ubicación, mantenga presionado el botón principal del mouse y desplácese en la dirección deseada.

::: image botones-del-mouse-para-acercar-y.png
summary: Botones del mouse para acercar y desplazar el mapa
captured: 2026-12-18
size: 220
:::

## Ficha de información

Al hacer clic sobre un elemento visible en el mapa se despliega, en el margen izquierdo, un panel con su ficha: los atributos del elemento seleccionado (una escuela, un departamento, un hospital). En el encabezado, el clic sobre el tipo de elemento lo agrega como indicador.

::: image ficha-de-un-elemento.webp
summary: Ficha de una escuela abierta sobre el mapa
captured: 2026-12-22
crop: 0 0 69 72
size: 660
:::

## Selección de una zona

Al hacer clic sobre la etiqueta de una zona (el nombre de una localidad o de un departamento), esta pasa a ser la selección activa. El mapa la destaca y el panel de estadísticas muestra su información.

::: image zona-seleccionada.webp
summary: Zona seleccionada, destacada en el mapa y con sus totales en el panel
captured: 2026-12-22
size: 740
crop: 16 6 84 80
:::

## Herramientas

Al hacer clic con el botón derecho sobre un punto del mapa se despliega un menú:

- **Abrir en StreetView**: vista a nivel de calle en Google Maps, donde hay cobertura.
- **Abrir en Google Maps** y **Abrir en OpenStreetMap**.
- **Consultar a Claude y ChatGPT**: pide a esos asistentes una síntesis de información sobre el punto.
- **Mostrar dirección**: calle y altura, cuando están disponibles.
- **Mostrar coordenadas**: latitud y longitud.
- **Medir (metros)**: marque dos puntos y se muestra la distancia entre ellos. La tecla Esc cancela.

::: image menu-del-boton-derecho.webp
summary: Menú del botón derecho sobre el mapa
captured: 2026-12-22
width: 50
size: 380
:::
