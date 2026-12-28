---
title: Filtrar por región
summary: Acotar los valores de los indicadores a una o varias zonas.
keywords: filtrar, región, zona, provincia, localidad, barrio, selección múltiple, quitar filtro
goto: map
code: frontend/src/map/
updated: 2026-12-23
---
En forma predeterminada, los indicadores se resumen para la zona que se está mostrando en el visor. Para ver sus valores en una zona específica (una provincia, una localidad, un barrio), elíjala en el panel **Filtrar**, que se abre con el botón del embudo.

La zona elegida pasa a ser la **selección activa**: el mapa se desplaza hacia ella y el panel de estadísticas muestra sus valores.

::: image mapa-filtrado-por-un-departamento.webp
summary: Indicador filtrado por un departamento: el resto del mapa queda atenuado
captured: 2026-12-22
crop: 32 0 68 90
size: 650
:::

## Buscar en delimitaciones

Las delimitaciones son conjuntos de zonas del país: provincias, departamentos, municipios, aglomerados, códigos postales o regiones sanitarias, entre otros. El campo de búsqueda de Filtrar encuentra las delimitaciones y sus elementos.

## Selección

Debajo del buscador se muestran las delimitaciones agrupadas por categorías (límites políticos, áreas administrativas, etc.). Al elegir una (ej. Provincias) se muestran sus elementos (Buenos Aires, Catamarca, etc.).

::: image panel-filtrar-con-las-zonas-de.png
summary: Panel Filtrar con las zonas de una delimitación
captured: 2026-12-18
size: 340
:::

Cuando los nombres no son únicos (puede haber varios departamentos llamados «San Martín»), se presentan agrupados. Debajo de cada nombre se indica a qué pertenece y de qué tipo es (por ejemplo, «San Juan > Departamentos»). Al hacer clic en un elemento, pasa a ser la selección activa y el panel se cierra.

El ícono de información de una zona muestra su tipo de delimitación, la zona a la que pertenece y su población. La ruta de navegación y los botones del encabezado funcionan como en Explorar: permiten volver a niveles anteriores, alternar entre tarjetas y listado y colapsar los encabezados.

## Selección múltiple

Para filtrar por más de una zona, active el botón de selección múltiple. Cada zona elegida se suma a la selección en lugar de reemplazarla y el panel permanece abierto. Se pueden combinar zonas de un mismo tipo (varias provincias) o de tipos distintos. Un nuevo clic sobre una zona ya elegida la quita.

::: image seleccion-multiple-de-zonas.png
summary: Selección múltiple de zonas
captured: 2026-12-18
size: 340
:::

Con dos departamentos elegidos, el mapa muestra solamente esas zonas y el panel las encabeza con sus nombres.

::: image mapa-filtrado-por-dos-departamentos.webp
summary: Indicador filtrado por dos departamentos, con ambos en el encabezado del panel
captured: 2026-12-22
size: 700
crop: 27 0 73 82
:::

## Quitar el filtro

Las zonas elegidas aparecen con su nombre en la parte superior del panel, desde donde se pueden quitar.

::: image zonas-elegidas-en-la-parte-superior.png
summary: Zonas elegidas en la parte superior del panel Filtrar
captured: 2026-12-18
:::
