---
title: Usar el panel de estadísticas
summary: Leer categorías, comparar zonas, cambiar de nivel y filtrar un indicador.
keywords: panel, estadísticas, categorías, ranking, series, niveles, radios, urbano, rural, agua de red, teléfono, celular
icon: chart-bar
home: 4
cover: portada.webp
goto: map
code: frontend/src/map/
updated: 2027-01-02
---
El ejemplo mira cuántos hogares no tienen agua de red en los departamentos de Santa Fe. El panel de la derecha resume lo que se ve en el mapa. En un teléfono, se abre con el botón **Estadísticas** de la barra de exploración.

## Leer las categorías

Cada fila del panel es un color del mapa, con la cantidad de departamentos que están en esa categoría.

::: image categorias-en-el-mapa.webp
summary: Departamentos de Santa Fe coloreados según los hogares sin agua de red
captured: 2026-12-22
size: 630
crop: 34 0 66 90
:::

## Comparar zonas con el ranking

El ícono de ranking (la lista numerada), al pie del indicador, ordena las zonas de mayor a menor.

::: image iconos-del-indicador.webp
summary: Años e íconos al pie del indicador
captured: 2026-12-22
size: 420
crop: 71 79 27 6
:::

El ranking aparece debajo de las categorías.

::: image ranking.webp
summary: Panel con el ranking de departamentos
captured: 2026-12-22
size: 450
crop: 0 3 100 97
:::

## Cambiar de año

Los años al pie del indicador cambian la serie: el mapa y el panel se actualizan juntos. Para ver la variación entre dos años, ver [comparar series](help:consultar-informacion/opciones/comparar-series).

## Cambiar de nivel

El selector de nivel de la tabla pasa de departamentos a radios censales. En **Automático**, el nivel cambia solo al acercarse.

::: image selector-de-nivel.webp
summary: Selector de nivel con Provincias, Departamentos, Radios y Automático
captured: 2026-12-22
size: 480
:::

Con **Radios**, el indicador se dibuja por radio censal, lo que muestra las diferencias internas de cada departamento.

::: image nivel-de-radios.webp
summary: El mismo indicador por radio censal
captured: 2026-12-22
size: 810
crop: 16 0 84 89
:::

## Zonas rurales y zonas urbanas

En el menú del indicador, **Filtro** deja solamente las zonas urbanas o rurales.

::: image filtro-urbano-y-rural.webp
summary: Menú del indicador con las opciones de filtro urbano y rural
captured: 2026-12-22
size: 480
:::

Un clic en el ícono de una categoría la apaga en el mapa. Así se aíslan, por ejemplo, las zonas en la peor situación.

::: image categorias-apagadas.webp
summary: Mapa que muestra solo las categorías más altas
captured: 2026-12-22
size: 810
crop: 16 0 84 89
:::

## El resultado

::: image mapa-terminado.webp
summary: Indicador de agua de red por departamento, con su resumen y el ranking
captured: 2026-12-22
:::
