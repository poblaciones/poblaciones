---
title: Categorías, series y variables
summary: Qué muestra el panel y cómo cambiar de año o de variable.
keywords: categorías, series, años, variables, criterios, totales, habitantes, hogares, área
goto: map
code: frontend/src/map/components/
updated: 2026-12-23
---
Cuando se agregan indicadores o delimitaciones, en la zona derecha de la pantalla se presenta un resumen y las acciones relacionadas: la cantidad de zonas representadas (departamentos, radios, etc.) y los valores de los indicadores.

## Categorías

Cuando los elementos están agrupados en categorías, estas sirven para colorear las zonas según sus valores. En un mapa de puntos (como establecimientos educativos o de salud), los íconos se pintan del color de su categoría.

::: image categorias-de-un-indicador.webp
summary: Categorías de un indicador en el panel, con la cantidad de departamentos y de hogares de cada una
captured: 2026-12-22
width: 50
:::

## Series

Un indicador disponible para distintos años (por ejemplo, 2001, 2010 y 2022) se puede ver como serie. Cada indicador tiene su propio selector de años.

::: image indicador-en-2001.webp
summary: Indicador de necesidades básicas insatisfechas en 2001
captured: 2026-12-22
width: 50
caption: 2001
:::

::: image indicador-en-2022.webp
summary: El mismo indicador en 2022
captured: 2026-12-22
width: 50
caption: 2022
:::

Los totales de Habitantes, Hogares y Área, en la parte superior del panel, tienen además su propia serie.

::: image selector-de-anos-de-los-totales.webp
summary: Totales de la región con su selector de años, arriba del indicador
captured: 2026-12-22
width: 50
:::

## Múltiples variables

Algunos indicadores se pueden consultar según distintas variables o criterios. La densidad de población, por ejemplo, se puede ver como población total o por rangos de edad.

::: image variables-de-un-indicador.webp
summary: Lista de variables del indicador de nivel educativo, abierta sobre el mapa
captured: 2026-12-22
size: 540
crop: 44 0 56 100
:::

## Particiones

Algunos indicadores separan sus resultados en grupos, por ejemplo por sexo. El selector aparece junto a las variables, y al elegir un grupo el mapa y el panel muestran solamente sus valores.

::: image selector-de-particion.webp
summary: Selector de partición del indicador de desocupación
captured: 2026-12-22
width: 50
:::

## Varios indicadores

Cada indicador que se agrega suma su bloque al panel, con sus propias categorías, años y menú. El botón (×) del bloque lo quita del mapa.

::: image dos-indicadores-en-el-panel.webp
summary: Panel con dos indicadores activos
captured: 2026-12-22
width: 50
:::
