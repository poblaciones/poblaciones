---
title: Permitir la comparación de series
summary: Qué debe cumplir un indicador para que se pueda comparar entre años.
keywords: comparar, series, misma fórmula, puntos porcentuales, variación
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
Para que se pueda comparar un indicador entre períodos (por ejemplo, 2010 y 2022), sus variables deben ser idénticas en todos los puntos de la serie: la misma fórmula, con los mismos nombres de variables para los valores y la normalización. Basta una diferencia en un nombre de columna para que la comparación no se ofrezca.

::: image variable-y-normalizacion-de-un-indicador.png
summary: Variable y normalización de un indicador
captured: 2026-12-18
size: 520
:::

En el mapa, la comparación se activa con **Comparar**, a la derecha de las series en el panel de estadísticas.

::: image comparacion-en-el-mapa.webp
summary: Variación entre dos años dibujada en el mapa, con su panel
captured: 2026-12-22
size: 810
crop: 16 6 84 84
:::

## Valores absolutos y tasas

La diferencia se expresa como variación porcentual entre los períodos elegidos.

## Valores porcentuales

En indicadores clasificados por proporciones (ej. hogares con Necesidades Básicas Insatisfechas), se muestra la variación en puntos porcentuales, con la cantidad de hogares y de unidades geográficas de cada categoría.

::: image diferencia-en-puntos.webp
summary: Panel con las diferencias expresadas en puntos porcentuales
captured: 2026-12-22
width: 50
:::
