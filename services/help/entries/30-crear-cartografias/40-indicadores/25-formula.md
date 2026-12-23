---
title: Fórmula de una variable
summary: Qué columna se muestra, cómo se normaliza en porcentaje o tasa y qué filas se incluyen.
keywords: fórmula, variable, normalización, porcentaje, tasa, total, filtro de filas, condición
goto: cartographies
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-22
---
La fórmula define qué se calcula. Se abre desde la solapa **Indicadores**, con el ícono de edición que acompaña a cada fórmula.

::: image cuadro-de-formula.webp
summary: Cuadro de fórmula con la variable y la normalización
captured: 2026-12-22
width: 80
:::

## Variable

Es la columna cuyos valores se suman en cada zona, o la que define las categorías. También se puede elegir el conteo de elementos.

## Normalización

Divide la variable por un total, para comparar zonas de distinto tamaño: hogares con una carencia sobre el total de hogares, o matrícula sobre población. En **Porcentaje / tasa** se indica la escala (porcentaje, uno cada 10 mil, etc.).

## Filtro de filas

Con **Aplicar un filtro de filas**, el indicador considera solo las filas que cumplen una condición, sin quitar nada del dataset. Por ejemplo, los alumnos de las escuelas cuyo nivel es igual a «Primario».

::: image filtro-de-filas.webp
summary: Fórmula con un filtro de filas por nivel
captured: 2026-12-22
width: 80
:::

Las condiciones son: **igual a**, **diferente a**, **mayor que**, **menor que**, **mayor o igual que**, **menor o igual que**, **contiene**, **no contiene**, **es nulo o vacío** y **no es nulo ni vacío**.

::: note
El filtro del indicador no se aplica a la descarga del dataset.
:::
