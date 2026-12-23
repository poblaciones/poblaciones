---
title: Descargar datos y consultar metadatos
summary: Formatos de descarga, información complementaria, fuente y modo de citado.
keywords: descargar, csv, Excel, SPSS, Stata, R, shapefile, metadatos, fuente, citar, ARK, adjuntos, diccionario
goto: map
code: frontend/src/map/components/
updated: 2026-12-23
---
## Descarga de datos

En el panel de estadísticas, el enlace **Descargar** de cada indicador despliega las opciones de descarga.

::: image cuadro-descargar.png
summary: Cuadro Descargar
captured: 2026-12-18
size: 540
:::

Con una zona seleccionada, el cuadro la indica en **Selección** y cada contenido despliega sus formatos.

::: image formatos-de-descarga.webp
summary: Lista de formatos del botón Dataset en el cuadro Descargar
captured: 2026-12-22
size: 480
:::

- **Datos**: el dataset del indicador en texto (csv), Excel (xlsx), SPSS (sav), Stata (dta) o R (rdata).
- **Información espacial** (dataset con polígonos): los mismos formatos, además de Shapefile.
- **Metadatos**: PDF con las fuentes y la elaboración del dato, atribución institucional y autorías, variables del dataset, licencias y contacto.
- **Diccionario de datos**: variables, nombres completos y etiquetas de valores, en Excel.
- **Archivos adjuntos** incorporados a la cartografía.

## Consulta de metadatos

El enlace **Fuente**, junto a los indicadores y a los datos generales de la selección, abre una síntesis de los metadatos: título de la cartografía, autores y fechas de publicación, descripción y dirección para compartir (enlace estable y enlace ARK).

::: image acceso-a-fuente-desde-el-panel.png
summary: Acceso a Fuente desde el panel
captured: 2026-12-18
:::

También ofrece el modo de citado sugerido y los enlaces de descarga del PDF de metadatos completos y de los adjuntos.

::: image sintesis-de-la-fuente.webp
summary: Síntesis de metadatos que abre el enlace Fuente
captured: 2026-12-22
size: 620
:::
