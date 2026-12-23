---
title: Niveles de agregación (multinivel)
summary: Ofrecer un mismo indicador por provincia, departamento, radio o punto.
keywords: multinivel, niveles, sumarizar dataset, vincular, completar nivel, escalas
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
Un indicador puede tener información para distintas escalas. Al acercar o alejar el mapa, o al elegir un nivel, se ve con mayor o menor detalle.

Se pueden subir los datasets de cada nivel por separado y vincularlos después, pero la forma más directa es cargar el de mayor detalle (escuelas, radios) y generar los niveles superiores con **Sumarizar dataset**.

## Sumarizar un dataset

La opción está junto a **Duplicar dataset** y crea un dataset nuevo con los valores agrupados por un nivel geográfico superior. Se indican:

::: image boton-sumarizar-dataset.png
summary: Botón Sumarizar dataset
captured: 2026-12-18
:::

- **Geografía**: el nivel al que se agrupa. En un dataset georreferenciado por códigos se ofrecen los niveles superiores y se propone el inmediato; en uno de ubicaciones o polígonos, cualquier geografía, y cada fila se asigna al elemento en que se ubica.
- **Variables a sumarizar**: las numéricas. Se agrupan por suma, de modo que para obtener un porcentaje en el nivel superior hay que sumarizar las variables que lo componen.
- **[n - Cantidad]**: agrega la cantidad de filas de cada grupo. Se ofrece en datasets de ubicaciones o polígonos.

::: image cuadro-sumarizar-dataset.png
summary: Cuadro Sumarizar dataset
captured: 2026-12-18
size: 640
:::

El dataset nuevo contiene la variable «Código» y las sumarizadas. Las filas que no se ubican en un elemento de la geografía elegida no se incluyen. Los indicadores del origen pasan al nuevo como un nivel adicional y los dos datasets quedan vinculados en la solapa **Multinivel**.

No se trasladan las variables que filtran por una categoría, las que requieren una variable no sumarizada ni, en ubicaciones o polígonos, las que usan el conteo de filas. Con **Cantidad** se crea un indicador con el nombre del dataset de origen, que expresa la cantidad cada 100.000 habitantes y reemplaza a los conteos simples.

## Niveles con fuentes o cálculos propios

Cuando los niveles vienen de fuentes distintas o no son una suma simple (por ejemplo, una tasa publicada por el organismo de origen), se carga un dataset por nivel, cada uno georreferenciado por código, y se vinculan en forma manual.

## Configurar multinivel

En la solapa **Multinivel** se activan los datasets que representan el mismo indicador en otros niveles.

::: image solapa-multinivel.png
summary: Solapa Multinivel
captured: 2026-12-18
size: 700
:::

Los datasets vinculados se identifican con un mismo color en la lista de **Datasets**.

::: image datasets-vinculados-con-un-color.png
summary: Datasets vinculados, identificados con un color
captured: 2026-12-18
:::

## Completado automático

Si ya definió los indicadores en un nivel y agrega el dataset de otro, no hace falta repetir el trabajo: en la solapa **Indicadores** del nuevo, **Completar nivel** toma la definición existente y la aplica a sus columnas.

::: image boton-completar-nivel.png
summary: Botón Completar nivel
captured: 2026-12-18
size: 600
:::
