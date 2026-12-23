---
title: Opciones de visualización de una variable
summary: Transparencia, ajuste poblacional, etiquetas, secuencia, leyenda y variable inicial.
keywords: opciones, transparencia, ajuste poblacional, etiquetas, valores, descripciones, secuencia, leyenda, categorías sin valores, variable predeterminada
goto: cartographies
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
El ícono de la rueda dentada de cada variable reúne las opciones de cómo se presenta, en el mapa y en el panel. Las que se ofrecen dependen de si el dataset es de puntos o de zonas.

::: image opciones-de-zonas.webp
summary: Opciones de una variable en un dataset de zonas
captured: 2026-12-22
size: 600
:::

En un dataset de puntos, el cuadro ofrece en cambio las descripciones de los elementos y su organización como secuencia.

::: image opciones-de-puntos.webp
summary: Opciones de una variable en un dataset de puntos
captured: 2026-12-22
size: 600
:::

## En el mapa

- **Transparencia** (zonas): baja, media o alta.
- **Ajuste poblacional** (zonas): atenúa las partes poco pobladas de cada polígono, para que el color destaque las habitadas. Usa estimaciones de población de WorldPop en celdas de 100 × 100 metros, y se ofrece en las geografías que las tienen.
- **Mostrar descripciones**: escribe el nombre de cada elemento. Requiere haber indicado la columna en [nombre y ficha](help:crear-cartografias/datasets/nombre-y-ficha).
- **Mostrar etiquetas con los valores**: escribe el valor sobre cada elemento.
- **Organizar los elementos como secuencia** (puntos): une los puntos en el orden que indica una columna, como las paradas de un recorrido.

::: image ajuste-poblacional-bajo.webp
summary: Mapa con ajuste poblacional bajo
captured: 2026-12-22
width: 50
caption: Ajuste bajo
:::

::: image ajuste-poblacional-alto.webp
summary: Mapa con ajuste poblacional alto
captured: 2026-12-22
width: 50
caption: Ajuste alto
:::

## En el panel

- **Leyenda**: una nota aclaratoria, de hasta 500 caracteres, que se muestra al pie del indicador.
- **Mostrar categorías sin valores**: incluye en la lista las categorías que no tienen casos en la zona que se mira.

## Variable predeterminada

Cuando el indicador tiene más de una variable, **Mostrar como variable inicial del indicador** define cuál se ve al agregarlo. En la solapa **Indicadores** figura en negrita.
