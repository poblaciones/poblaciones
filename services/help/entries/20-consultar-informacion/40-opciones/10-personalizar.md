---
title: Personalizar un indicador
summary: Métrica, descripciones, valores, transparencia y tramas.
keywords: personalizar, métrica, cantidad, incidencia, distribución, área, densidad, transparencia, tramas, mostrar valores
goto: map
code: frontend/src/map/components/
updated: 2026-12-23
---
En el menú de opciones del indicador (los tres puntos), **Personalizar** permite modificar su visualización.

::: image menu-de-opciones-del-indicador.png
summary: Menú de opciones del indicador
captured: 2026-12-18
size: 360
:::

Se abre un cuadro con las opciones disponibles para ese indicador.

::: image cuadro-personalizar-indicador.png
summary: Cuadro Personalizar indicador
captured: 2026-12-18
size: 520
:::

- **Métrica**: el valor que muestra el panel. Puede ser cantidad (la suma simple), incidencia (el valor normalizado), distribución (el porcentaje de cada categoría), área (la superficie de cada categoría), distribución de áreas (el porcentaje del área total) y densidad (cantidad por unidad de área).
- **Mostrar descripciones**: muestra en cada elemento su nombre o descripción. Está disponible en los datasets que tienen una columna indicada como descripción.
- **Mostrar valores**: muestra el valor numérico en el centro de cada polígono o sobre el marcador.
- **Transparencia**: de los polígonos del indicador.
- **Ajuste poblacional**: atenúa las zonas poco pobladas de los polígonos, para destacar las habitadas. Se ofrece en las geografías que tienen esa información.
- **Tramas simples**: cómo se representan los polígonos (plenos, contornos o con tramas).
- **Tramas múltiples**: la trama para representar varios indicadores sobre un mismo elemento.

## Efecto de las opciones

::: image ajuste-poblacional-bajo.webp
summary: Mapa con ajuste poblacional bajo
captured: 2026-12-22
width: 50
caption: Ajuste poblacional bajo
:::

::: image ajuste-poblacional-alto.webp
summary: Mapa con ajuste poblacional alto
captured: 2026-12-22
width: 50
caption: Ajuste poblacional alto
:::
