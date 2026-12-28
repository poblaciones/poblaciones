---
title: Crear un indicador
summary: El indicador predeterminado y cómo agregar otros.
keywords: agregar indicador, conteo, edición, año de referencia, nuevo indicador
goto: cartographies
code: frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
Los indicadores de un dataset definen qué variables (columnas) se usan para mostrar en el mapa distintos aspectos de la información. Según cómo se haya georreferenciado, se representan como marcadores (íconos) o como formas (polígonos). Cada indicador puede tener una o varias variables.

Al cargar información se genera un indicador predeterminado con el nombre del dataset y la función **conteo**. Gracias a él, una vez cargado un dataset se puede publicar y ver la información en el mapa.

::: image conteo-en-el-mapa.webp
summary: Mapa de puntos con el panel que cuenta los elementos
captured: 2026-12-22
size: 750
crop: 22 10 78 77
:::

Para publicar y abrir el resultado se usan los botones **Publicar** y **Ver mapa**.

::: image botones-publicar-y-ver-mapa.png
summary: Botones Publicar y Ver mapa
captured: 2026-12-18
size: 320
:::

Además, se pueden definir indicadores para colorear la información según sus características y ofrecer estadísticas en el panel del visor.

## Nuevos indicadores

La opción **Agregar indicador** crea un indicador, que puede ser:

- **Nuevo**: no hay otras mediciones de la misma información.
- **Preexistente**: es una serie de datos, de la que este indicador aporta un elemento más.

En un indicador nuevo se indica su nombre (ej. Necesidades básicas insatisfechas, Establecimientos educativos) y un año de referencia (edición), que conviene que sea el de captación de los datos y no el de publicación.

::: image cuadro-agregar-indicador.png
summary: Cuadro Agregar indicador
captured: 2026-12-18
size: 360
:::
