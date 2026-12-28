---
title: El panel Buscar
summary: Encontrar indicadores, zonas y lugares escribiendo texto libre.
keywords: buscar, texto libre, coordenadas, dirección, calles, visto recientemente, Ctrl B
goto: map
code: frontend/src/map/
updated: 2026-12-23
---
El panel **Buscar** encuentra indicadores, zonas y lugares escribiendo en forma libre. Se abre con el botón de la lupa o con Ctrl + B.

Cada resultado tiene un ícono que indica su tipo, y al elegirlo ocurre lo siguiente:

| Tipo de resultado | Qué hace |
| --- | --- |
| Indicador (ej. Densidad de población) | Se agrega al mapa |
| Delimitación (ej. Provincias) | Se agrega al mapa con todos sus elementos |
| Elemento de una delimitación (ej. San Juan) | Pasa a ser la selección activa. Con Ctrl presionada, se suma a las ya elegidas |
| Punto o elemento (ej. una escuela) | Se muestra en el mapa y se abre su ficha |
| Ubicación (coordenadas o cruce de calles) | El mapa se desplaza a ese lugar |

::: image resultados-de-una-busqueda.png
summary: Resultados de una búsqueda
captured: 2026-12-18
:::

Al elegir un elemento de una delimitación, el mapa se acerca a él y el panel muestra su resumen.

::: image resultado-de-elegir-una-zona.webp
summary: Municipio elegido desde Buscar, destacado en el mapa y resumido en el panel
captured: 2026-12-22
size: 670
crop: 24 0 76 84
:::

## Visto recientemente

Con el campo de búsqueda vacío, el panel muestra los últimos elementos usados: indicadores, zonas, tipos de delimitación y ubicaciones. Se muestran los cuatro más recientes, y la opción «Más vistos recientemente» despliega el resto.

::: image visto-recientemente.png
summary: Elementos vistos recientemente
captured: 2026-12-18
size: 340
:::
