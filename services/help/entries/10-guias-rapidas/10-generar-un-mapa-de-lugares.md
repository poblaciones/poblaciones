---
title: Generar un mapa de lugares
summary: De una planilla con coordenadas a un mapa publicado de escuelas, comedores, centros de salud u otros lugares.
keywords: mapa de puntos, lugares, escuelas, latitud, longitud, coordenadas, marcadores, íconos, categorías, publicar, Nueva cartografía, Nuevo dataset
icon: map-marker-alt
home: 1
cover: portada.webp
goto: cartographies
code: frontend/src/backoffice/views/Dataset/, frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
El ejemplo arma el mapa de las escuelas del departamento Chilecito (La Rioja), con un color para cada nivel. El mismo procedimiento sirve para cualquier listado de lugares.

## Preparar la planilla

Antes de abrir Poblaciones conviene tener lista la planilla, porque de ella depende cómo va a quedar el mapa. Lleva **una fila para cada lugar** y **una columna para cada dato** que se conoce de él.

| Columna | Para qué sirve |
| --- | --- |
| Nombre | Identifica cada punto. Conviene escribirlo completo y siempre igual. |
| Categoría (ej. nivel) | Separa los colores del mapa. Si en una fila dice «Primario» y en otra «primaria», quedan como categorías distintas. |
| Otros atributos (ej. gestión, alumnos) | Se ven en la ficha y en la descarga. Las columnas numéricas permiten sumar, por ejemplo, alumnos además de escuelas. |
| Latitud y longitud | Ubican el punto. Van en grados decimales; en la Argentina ambos valores son negativos. |

::: note
Las coordenadas se pueden copiar de muchos mapas en línea con el botón derecho sobre el lugar. En un relevamiento en terreno sirve el GPS del teléfono.
:::

## Crear la cartografía

Ingrese con su [cuenta](help:crear-cartografias/cuenta), elija **Nueva cartografía** y escriba un título que diga qué muestra el mapa.

::: image nueva-cartografia.webp
summary: Cuadro que pide el título de la cartografía nueva
captured: 2026-12-22
width: 50
:::

## Crear el dataset e importar la planilla

1. Elija **Nuevo dataset**, escriba un nombre corto (es el que aparece en el panel del mapa) y presione **Crear dataset**.

::: image nombre-del-dataset.webp
summary: Campo con el nombre del dataset y botón Crear dataset
captured: 2026-12-22
width: 80
:::

2. Presione **Importar**, elija el archivo y confirme con **Aceptar**. Se admiten, entre otros, Excel, CSV, SPSS, KML y Shapefile.

::: image importar-la-planilla.webp
summary: Cuadro Importar datos con el archivo ya elegido
captured: 2026-12-22
width: 50
:::

3. Recorra las filas y compruebe que los acentos y los decimales hayan quedado bien.

::: image datos-importados.webp
summary: Solapa Datos con las filas de la planilla
captured: 2026-12-22
size: 740
crop: 0 0 100 80
:::

## Ubicar los lugares

En la solapa **Georreferenciar** elija **Ubicaciones**, indique las columnas de latitud y de longitud y presione **Georreferenciar**. Si algunas filas no se pueden ubicar, se ofrecen opciones para [corregirlas](help:crear-cartografias/datasets/georreferenciar#corrigiendo-informacion).

::: image columnas-de-latitud-y-longitud.webp
summary: Solapa Georreferenciar con las columnas de latitud y longitud elegidas
captured: 2026-12-22
crop: 0 0 100 90
size: 800
:::

## Elegir el ícono y el nombre de cada lugar

En la solapa **Identificación**:

1. En **Variable con la descripción de los elementos** elija la columna del nombre. Es el texto que se ve al pasar sobre cada punto.
2. En **Opciones del marcador** elija el tamaño, el marco, y en **Contenido**, un ícono. Con pocos puntos, el tamaño grande y el marco **Pin** se leen mejor. Ver [ícono, tamaño y forma de los puntos](help:crear-cartografias/datasets/icono-tamano-y-forma).

::: image opciones-del-marcador.webp
summary: Opciones del marcador con tamaño grande, marco Pin e ícono de birrete
captured: 2026-12-22
size: 800
:::

## Colorear por categorías

1. En **Indicadores** ya figura un conteo de los lugares. Abra su simbología, el primer ícono de **Acciones**.
2. Elija **Categorías** y la columna que separa los grupos, en este caso el nivel.
3. Haga clic en cada color para cambiarlo y presione **Guardar**. Conviene evitar combinaciones que sugieran un orden que no existe, como verde, amarillo y rojo, que se leen como un semáforo.

::: image simbologia-por-nivel.webp
summary: Simbología en modalidad Categorías, con un color para cada nivel
captured: 2026-12-22
width: 80
:::

## Agregar una cantidad

El conteo responde cuántas escuelas hay. Para mostrar además cuántos alumnos tienen, presione **Agregar variable** en el indicador, elija la columna y guarde. En el mapa se pasa de una variable a la otra desde **Variables**.

::: image variables-en-el-mapa.webp
summary: Selector de variables del panel, con el conteo por nivel y los alumnos por nivel
captured: 2026-12-22
width: 50
:::

## Publicar

1. Complete los [metadatos](help:publicar-y-administrar/metadatos): descripción, cobertura, período, fuentes y autores.
2. En [Compartir](help:publicar-y-administrar/compartir) elija quién puede verlo.
3. Presione **Publicar**. Al terminar, **Ver mapa** abre el resultado.

::: image publicar.webp
summary: Aviso de publicación terminada, con el botón Ver mapa
captured: 2026-12-22
width: 50
:::

## El resultado

Cada escuela se ve con el ícono elegido y el color de su nivel, y el panel cuenta las de cada grupo. Al hacer clic en una se abre su ficha.

::: image ficha-de-una-escuela.webp
summary: Ficha de una escuela abierta sobre el mapa
captured: 2026-12-22
:::

Con la ficha cerrada, el mapa terminado muestra todas las escuelas y el panel con el total de cada nivel.

::: image mapa-terminado.webp
summary: Mapa publicado de las escuelas de Chilecito, con color por nivel y panel de resumen
captured: 2026-12-22
:::
