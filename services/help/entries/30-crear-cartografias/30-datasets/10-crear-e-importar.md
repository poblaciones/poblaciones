---
title: Crear un dataset e importar datos
summary: Crear el dataset, subir el archivo y revisar la grilla de datos.
keywords: nuevo dataset, importar, csv, xlsx, gpkg, kml, kmz, shapefile, spss, stata, filas, columnas, descargar
goto: cartographies
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
Las cartografías contienen información sobre puntos o zonas geográficas, de naturaleza muy variada: escuelas, emprendimientos, puntos conflictivos de circulación, municipios. De cada uno se espera una referencia geográfica y atributos que lo caractericen (en una escuela, su gestión, si es rural o urbana, su nombre y su domicilio).

Los datasets son cada uno de los listados de una cartografía. Una sobre educación puede tener, por ejemplo, uno de escuelas primarias, otro de secundarias y otro de universidades.

## Crear un dataset

Con la opción **Nuevo dataset** se indica un nombre y se lo crea.

::: image nuevo-dataset.webp
summary: Pantalla Nuevo dataset, con el nombre y el botón Crear dataset
captured: 2026-12-22
width: 80
:::

## Importar datos

Los datos se importan desde archivos de texto separado por comas (.csv), Excel (.xlsx), GeoPackage (.gpkg), KML y KMZ, ESRI Shapefile (.zip), SPSS (.sav), R y Stata.

::: image boton-importar.webp
caption: 1. Presionar Importar
summary: Dataset vacío con el botón Importar
captured: 2026-12-22
width: 50
:::

::: image cuadro-importar.webp
caption: 2. Elegir el archivo y aceptar
summary: Cuadro Importar datos con el archivo elegido
captured: 2026-12-22
width: 50
:::

Al aceptar, las filas quedan en la solapa **Datos**.

::: image datos-importados.webp
summary: Solapa Datos con las filas importadas
captured: 2026-12-22
size: 740
:::

## Volver a importar

Para actualizar los datos, vuelva a importar sobre el mismo dataset: no hace falta crear otro ni definir de nuevo sus indicadores.

Cuando el dataset ya tiene columnas, el cuadro ofrece **Mantener etiquetas de variables coincidentes**. Activado, las columnas que conservan su nombre mantienen las etiquetas y categorías que ya se habían definido, aunque el archivo nuevo no las traiga. Conviene dejarlo así, salvo que las etiquetas del archivo nuevo sean las correctas.

::: image mantener-etiquetas.webp
summary: Cuadro Importar datos con la opción de mantener las etiquetas
captured: 2026-12-22
width: 50
:::

## La solapa Datos

Muestra el contenido en una grilla, con una fila por elemento y una columna por variable. Desde allí se revisa lo cargado y se corrige sin volver a importar el archivo.

::: image grilla-de-datos.webp
summary: Grilla de la solapa Datos
captured: 2026-12-22
:::

- Para modificar un valor, haga doble clic sobre la celda.
- **Nueva fila** y **Nueva columna** agregan elementos y variables.
- **Importar** suma filas o columnas a lo ya cargado.
- **Borrar filas** quita las filas seleccionadas. Para recuperarlas hay que volver a importar el archivo.
- **Descargar** exporta el contenido en CSV, Excel, SPSS, Stata y R; en los datasets de polígonos, también en GeoPackage y Shapefile.

El encabezado de cada columna tiene un menú para ordenar, calcular, auto-recodificar, modificar la definición de la variable, editar sus categorías y eliminarla.
