---
title: El selector de mapa base
summary: Elegir el mapa de fondo y activar relieve, cursos de agua, rutas y límites.
keywords: mapa base, satélite, calles, simple, blanco, relieve, etiquetas, rutas, trenes, límites, ríos
goto: map
code: frontend/src/map/
updated: 2026-12-23
---
El selector de mapa, en la esquina inferior izquierda del visor, muestra una miniatura del tipo de mapa al que se cambiaría con un clic. Permite elegir el mapa de fondo y activar detalles de referencia que se dibujan junto con los indicadores.

::: image boton-del-selector-de-mapa-base.png
summary: Botón del selector de mapa base
captured: 2026-12-18
:::

Un clic sobre el botón cambia el tipo de mapa (de Simple o Calles a Satélite, y de Satélite o Blanco a Simple). Si el puntero permanece sobre el botón, se despliega el panel de detalles. En dispositivos táctiles, el clic abre el panel. El panel se cierra con el botón (×), con la tecla Esc, con un clic fuera de él o, en dispositivos táctiles, deslizándolo hacia abajo.

::: image panel-de-detalles-del-mapa.png
summary: Panel de detalles del mapa
captured: 2026-12-18
size: 340
:::

## Tipo de mapa

- **Simple**: el predeterminado, con tonos suavizados en gris.
- **Satélite**: imágenes satelitales.
- **Calles**: el detalle de las calles, con contrastes más marcados que Simple.
- **Blanco**: sin mapa de fondo, para ver la información sin cartografía de contexto.

::: image mapa-de-calles.webp
summary: Mapa de calles
captured: 2026-12-22
width: 33
caption: Calles
:::

::: image mapa-satelital.webp
summary: Mapa satelital
captured: 2026-12-22
width: 33
caption: Satélite
:::

::: image mapa-en-blanco.webp
summary: Mapa en blanco
captured: 2026-12-22
width: 33
caption: Blanco
:::

## Detalles del mapa

La parte superior del panel lista la información de referencia. Un clic sobre la fila la activa o la desactiva:

- **Etiquetas**: nombres de los lugares.
- **Relieve**: relieve del terreno en sombreado de grises.
- **Cursos de agua y espejos de agua**: ríos y arroyos, lagos y lagunas.
- **Líneas de tren**: red ferroviaria.
- **Rutas nacionales y provinciales**: red vial de cada jurisdicción.
- **Provincias, Departamentos y Municipios**: límites de esas divisiones.

La información de referencia se puede combinar y superponer con los indicadores. Por ejemplo, con Rutas nacionales y Relieve junto al indicador de establecimientos de salud con internación se aprecia cómo se distribuyen respecto de las vías de acceso y las características del territorio.

::: image rutas-y-relieve-con-establecimientos.png
summary: Rutas y relieve junto a un indicador de salud
captured: 2026-12-18
size: 640
:::
