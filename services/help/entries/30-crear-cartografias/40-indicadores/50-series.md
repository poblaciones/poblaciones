---
title: Series de datos
summary: Sumar una nueva edición a un indicador ya publicado.
keywords: series, edición, vincular, indicador existente
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-22
---
Una serie reúne las mediciones de un mismo indicador en distintos años, que en el mapa se eligen con botones al pie del panel.

::: image serie-en-el-mapa.webp
summary: Indicador con los años 2001, 2010 y 2022 al pie del panel
captured: 2026-12-22
width: 50
:::

Para agregar una edición a un indicador ya publicado (por ejemplo, datos de 2026 de un relevamiento publicado en 2020), al crear el indicador elija **Elegir un indicador existente**.

::: image agregar-indicador.webp
summary: Cuadro Agregar indicador, con el botón Elegir un indicador existente
captured: 2026-12-22
width: 50
:::

En la lista, seleccione el indicador al que quiere sumarle la edición.

::: image seleccionar-indicador.webp
summary: Lista de indicadores propios con sus años
captured: 2026-12-22
width: 50
:::

Para sumar a una serie un indicador ya creado, en **Cambiar nombre y vincular indicador** (el ícono del lápiz, en la fila del indicador) use la opción **Vincular**, en la parte inferior del cuadro.

::: image vincular-indicador.webp
summary: Cuadro del indicador, con el botón Vincular abajo a la izquierda
captured: 2026-12-22
width: 50
:::

## Desvincular

En el mismo cuadro, **Desvincular** saca la edición de la serie y la convierte en un indicador independiente. Hágalo antes de cambiar el nombre de una sola edición: al renombrar un indicador que está en serie, cambia el nombre de todas.

Si la serie no se puede comparar, el cuadro ofrece **¿Por qué no es comparable?**, que detalla la diferencia entre las variables.
