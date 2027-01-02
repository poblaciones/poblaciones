---
title: Editar un indicador
summary: Nombre, variables, fórmula y normalización.
keywords: renombrar, vincular, eliminar indicador, agregar variable, fórmula, normalización, porcentaje, tasa, teléfono, celular
code: frontend/src/backoffice/views/Metric/
updated: 2027-01-02
---
Cada indicador del listado tiene íconos para sus acciones: cambiar el nombre y vincular, eliminar, agregar una variable, modificar la fórmula, definir la simbología, elegir las opciones de presentación y eliminar la variable.

::: image indicador-con-dos-variables.webp
summary: Lista de indicadores, con los íconos de acciones de un indicador y de cada variable
captured: 2026-12-22
size: 760
:::

En un teléfono, las mismas acciones se abren con el menú de tres puntos del indicador y de cada variable. Al presionar una variable se abre su fórmula.

## Cambiar nombre y vincular

Modifica el nombre del indicador y permite vincularlo en series.

## Eliminar el indicador

Borra el indicador con sus definiciones de colores y fórmula. No elimina columnas del dataset.

## Agregar variable

Un indicador puede expresarse con más de una variable, como alternativas para comprenderlo mejor. El «acceso a agua potable», por ejemplo, puede mostrarse por la distancia del domicilio a una fuente de agua y también según si esa fuente está potabilizada. Cada variable tiene sus criterios de normalización y su simbología. En el mapa se pasa de una a otra desde **Variables**.

::: image variables-en-el-mapa.webp
summary: Selector de variables en el panel del mapa
captured: 2026-12-22
width: 50
:::

## Fórmula

Define qué columna se usa para calcular los valores y cómo se normaliza. Ver [fórmula de una variable](help:crear-cartografias/indicadores/formula).

## Eliminar variable

Quita la variable del indicador.
