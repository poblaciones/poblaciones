---
title: Cómo agrupar los valores
summary: Un solo color, cortes automáticos o manuales, o las categorías de una columna.
keywords: simbología, segmentación, simple, jenks, ntiles, manual, categorías, cortes, redondeo
goto: cartographies
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
La simbología define en qué grupos se reparten los valores. Se abre con el primer ícono de **Acciones**, en la solapa **Indicadores**.

| Modalidad | Qué hace | Cuándo conviene |
| --- | --- | --- |
| Simple | Un único color para todos los elementos | Para mostrar dónde está algo, como los hospitales |
| Jenks | Cortes naturales, que reúnen valores parecidos | Cuando los datos forman grupos separados |
| Ntiles | Grupos con un número similar de casos | Para comparar quintiles o deciles |
| Manual | Los cortes los indica usted | Para usar umbrales establecidos o repetirlos entre mapas |
| Categorías | Las categorías salen de las etiquetas de una columna | Para datos como sector estatal o privado |

**Jenks**, **Ntiles** y **Manual** requieren un valor numérico: con un conteo de elementos se ofrecen solo **Simple** y **Categorías**. Si la variable está normalizada, los cortes se aplican a los valores normalizados.

## Cortes automáticos

En **Jenks** y **Ntiles** se indica la cantidad de categorías (hasta 10) y el **Redondeo** de los límites.

::: image cortes-jenks.webp
summary: Simbología en modalidad Jenks
captured: 2026-12-22
width: 50
caption: Jenks
crop: 2 42 47 44
:::

::: image cortes-ntiles.webp
summary: La misma variable en modalidad Ntiles, con otros límites
captured: 2026-12-22
width: 50
caption: Ntiles
crop: 2 42 47 44
:::

## Cortes manuales

En **Manual**, el ícono de edición de cada categoría permite fijar su límite.

::: image cortes-manuales.webp
summary: Simbología en modalidad Manual
captured: 2026-12-22
width: 80
:::

## Categorías de una columna

Elija la columna en **Variable de categorías**. Las categorías y sus nombres se modifican en el [diccionario](help:crear-cartografias/datasets/diccionario#categorias).

::: image categorias-de-una-columna.webp
summary: Simbología con las categorías de la columna nivel
captured: 2026-12-22
width: 80
:::
