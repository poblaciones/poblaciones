---
title: Colores del mapa
summary: Paletas, gradientes, colores e íconos por categoría, tramas y copia de la simbología.
keywords: colores, paleta, secuenciales, divergentes, nominales, personalizada, invertir, gradiente, tramas, ícono por categoría, copiar simbología, pegar
goto: cartographies
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
Los colores se eligen en el mismo cuadro de simbología. **Paleta** toma una serie de colores preparada, y **Gradiente**, dos extremos a partir de los cuales se calculan los intermedios.

## Paletas

| Familia | Para qué sirve |
| --- | --- |
| Básicas | Las combinaciones de uso habitual |
| Secuenciales | Un valor que va de menor a mayor, con un color que se intensifica |
| Divergentes | Valores que se apartan de un punto medio en dos direcciones |
| Nominales | Categorías sin orden entre sí |
| Personalizada | Los colores elegidos uno por uno |

::: image lista-de-paletas.webp
summary: Lista de paletas agrupadas por familia
captured: 2026-12-22
width: 50
size: 300
:::

**Invertir paleta** da vuelta el orden de los colores.

::: image paleta-secuencial.webp
summary: Paleta secuencial aplicada
captured: 2026-12-22
width: 50
caption: Paleta secuencial
crop: 2 42 47 44
:::

::: image paleta-invertida.webp
summary: La misma paleta invertida
captured: 2026-12-22
width: 50
caption: Invertida
crop: 2 42 47 44
:::

## Gradiente

Elija los dos colores de los extremos. El botón entre ambos los intercambia.

::: image gradiente.webp
summary: Simbología con un gradiente de dos colores
captured: 2026-12-22
width: 80
:::

## Color e ícono de una categoría

Haga clic en el color de una categoría para cambiarlo. En los datasets de puntos, desde el mismo selector se elige un ícono para esa categoría.

::: image selector-de-color.webp
summary: Selector de color de una categoría
captured: 2026-12-22
width: 80
:::

## Tramas

En los datasets de zonas, **Estilo** define cómo se rellenan: pleno, solo contorno o con tramas (cañerías, líneas diagonales, horizontales, verticales o puntos). Las tramas permiten superponer un indicador sobre otro sin ocultarlo.

::: image estilos-de-trama.webp
summary: Lista de estilos de relleno
captured: 2026-12-22
width: 50
size: 260
:::

Con una trama diagonal, el indicador se ve de esta manera.

::: image mapa-con-trama.webp
summary: Indicador representado con trama diagonal
captured: 2026-12-22
size: 630
crop: 34 6 66 76
:::

Las **tramas múltiples** (densidad y semáforo) combinan varias variables y se ofrecen para porcentajes en geografías.

## Copiar y pegar

Para repetir la simbología de una variable en otra, use **Copiar simbología** en el cuadro de origen y **Pegar simbología** en el de destino. **Pegar coloreo** trae solamente los colores y conserva los cortes.
