---
title: Nombre y ficha de cada elemento
summary: El nombre que identifica a cada elemento, su código, la ficha de resumen y las imágenes.
keywords: identificación, nombre, descripción, código, ficha de resumen, imágenes, etiquetas, CUEAnexo
goto: cartographies
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
En la solapa **Identificación**, la tarjeta **Información adicional** define cómo se reconoce cada elemento y qué se muestra al hacer clic sobre él.

::: image ficha-en-el-mapa.webp
summary: Ficha de una escuela abierta sobre el mapa, con su nombre y sus datos
captured: 2026-12-22
size: 610
crop: 0 8 64 74
:::

La tarjeta reúne las variables que definen ese comportamiento.

::: image informacion-adicional.webp
summary: Tarjeta Información adicional de la solapa Identificación
captured: 2026-12-22
size: 800
:::

## Nombre

**Variable con la descripción de los elementos** es la columna cuyo valor se muestra al pasar sobre un elemento y como título de su ficha.

## Código

**Variable con el código de los elementos** es un dato que identifica a cada elemento y se mantiene entre años, como el CUEAnexo de una escuela. No admite repetidos. Permite [comparar las series](help:crear-cartografias/indicadores/comparacion) elemento por elemento.

## Ficha de resumen

- **Mostrar ficha de resumen al seleccionarse los elementos en el mapa**: activa la ficha. Qué columnas aparecen se define en el [diccionario](help:crear-cartografias/datasets/diccionario#modificar-una-variable).
- **Omitir elementos sin valores en la ficha de resumen**: no muestra los atributos que están vacíos.

## Imágenes

Si una columna contiene la dirección web de una imagen para cada elemento, indíquela en **Imágenes**: la ficha la muestra en su encabezado.

## Nombres en el mapa de base

En los datos públicos, **Incluir en las etiquetas públicas del mapa de base** suma los nombres de los elementos a las etiquetas del mapa.
