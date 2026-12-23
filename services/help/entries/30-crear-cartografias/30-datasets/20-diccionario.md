---
title: El diccionario de variables
summary: Definir nombre, tipo, etiquetas y categorías de cada variable.
keywords: diccionario, variable, tipo, medida, etiqueta, categorías, auto-recodificar, eliminar variable, ficha de resumen
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
El diccionario reúne la definición de cada variable: nombre, tipo, texto descriptivo y etiquetas de sus valores. Se accede con la opción **Diccionario** de la solapa **Datos**.

::: image cuadro-del-diccionario.webp
summary: Cuadro del diccionario de un dataset
captured: 2026-12-22
size: 800
crop: 0 0 100 45
:::

El listado tiene una fila por variable, en el orden en que se presentan; las flechas de la derecha cambian ese orden.

| Columna | Contenido |
| --- | --- |
| Variable | Nombre con que se la identifica al definir fórmulas |
| Resumen | Si se muestra en la ficha de resumen del elemento |
| Tipo | Numérica o de texto |
| Ancho y Decimales | Dígitos y decimales con que se representan los números |
| Etiqueta | Descripción de hasta 255 caracteres |
| Categorías | Cantidad de etiquetas de valor definidas |
| Columnas | Ancho con que se muestra en la grilla |
| Alineación | Izquierda, derecha o centrado |
| Medida | Nominal, ordinal o continua (las de texto admiten las dos primeras) |

La medida indica la precisión con que se puede operar con los valores, y de ella dependen las modalidades de segmentación disponibles al definir la simbología.

## Modificar una variable

**Modificar** abre el cuadro de edición de la variable seleccionada, con los mismos atributos del listado. La opción **Mostrar en ficha de resumen** define si integra la ficha que se abre al hacer clic sobre un elemento del mapa. Permite publicar un dataset con variables de trabajo (códigos, totales intermedios) sin que aparezcan allí.

::: image cuadro-para-modificar-una-variable.png
summary: Cuadro para modificar una variable
captured: 2026-12-18
size: 600
:::

El mismo cuadro se abre desde el menú de cada columna de la grilla, con **Modificar**; las etiquetas de valor, con **Categorías**.

::: image menu-de-una-columna.png
summary: Menú de una columna de la solapa Datos
captured: 2026-12-18
size: 300
:::

## Categorías

**Categorías** abre las etiquetas de valor de la variable. Cada etiqueta vincula un valor con el texto que lo representa. Se agregan una por una o se importan desde CSV o Excel, y se exportan a esos formatos. El orden del listado es el que se usa en el mapa y en el panel de estadísticas.

::: image cuadro-de-categorias.png
summary: Cuadro de categorías de una variable
captured: 2026-12-18
size: 600
:::

Las etiquetas son lo que lee quien mira el mapa: aparecen como categorías en el panel, con su color y su cantidad.

::: image categorias-en-el-panel.webp
summary: Panel del mapa con las categorías de la variable y sus cantidades
captured: 2026-12-22
width: 50
:::

En las variables de texto, **Auto-recodificar** genera una variable numérica con una etiqueta por cada texto distinto, y pide el nombre y la etiqueta de la variable nueva.

## Eliminar variables

**Eliminar** quita las variables seleccionadas junto con sus datos. Para recuperar los valores hay que volver a importar el archivo.
