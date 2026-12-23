---
title: Particiones
summary: Separar los resultados de un dataset en grupos que se eligen desde el mapa, por ejemplo por sexo.
keywords: particiones, partición, grupos, sexo, género, desagregar, todos, mujeres, varones
goto: cartographies
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-22
---
Una partición separa las filas de un dataset en grupos. Quien mira el mapa elige el grupo, y el mapa y el panel muestran solamente sus valores, sin necesidad de crear un indicador para cada uno.

::: image particion-en-el-mapa.webp
summary: Selector de partición de un indicador de desocupación en el panel del mapa
captured: 2026-12-22
width: 50
:::

## Preparar la columna

El dataset lleva una fila para cada combinación de elemento y grupo, y una columna numérica con etiquetas que indica el grupo (por ejemplo, 1. Todos, 2. Mujeres, 3. Varones). Las etiquetas se definen en el [diccionario](help:crear-cartografias/datasets/diccionario#categorias).

## Activarla

En la solapa **Identificación**, elija esa columna en **Particiones**. Dos opciones ajustan el selector:

- **Filtro de partición obligatorio**: siempre hay un grupo elegido.
- **Descripción para partición sin filtro**: el nombre de la opción que reúne a todos, cuando el filtro no es obligatorio.
