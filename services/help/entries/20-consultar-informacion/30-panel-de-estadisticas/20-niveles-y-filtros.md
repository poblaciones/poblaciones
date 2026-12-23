---
title: Niveles de agregación y filtros
summary: Fijar el nivel geográfico, apagar categorías y filtrar por ruralidad.
keywords: nivel de agregación, pin, fijar nivel, filtrar categorías, urbano, rural, agrupado, disperso, radios
goto: map
code: frontend/src/map/components/
updated: 2026-12-23
---
## Niveles de agregación

En los indicadores con información para distintos niveles (por ejemplo, densidad por provincia y por departamento), el mapa cambia de un nivel a otro según el zoom: al acercarse se activa la información departamental.

::: image nivel-provincias.webp
summary: Indicador por provincia
captured: 2026-12-22
width: 33
caption: Provincias
:::

::: image nivel-departamentos.webp
summary: El mismo indicador por departamento
captured: 2026-12-22
width: 33
caption: Departamentos
:::

::: image nivel-radios.webp
summary: El mismo indicador por radio censal
captured: 2026-12-22
width: 33
caption: Radios
:::

Para mantener un nivel con independencia del zoom, fíjelo con el «pin» que está junto al nivel de agregación en el panel.

::: image selector-de-nivel.webp
summary: Selector del nivel de agregación, en el encabezado de la tabla
captured: 2026-12-22
width: 50
:::

## Selección por categorías

En los elementos agrupados por categorías, cada categoría se activa o desactiva con un clic sobre ella. Las desactivadas se excluyen del mapa.

::: image categoria-apagada.webp
summary: Mapa sin la categoría más baja, que figura atenuada en el panel
captured: 2026-12-22
size: 690
crop: 22 6 78 78
:::

## Urbanidad y ruralidad

En los mapas de puntos o a nivel de radio se puede filtrar por zonas urbanas o rurales. A nivel de radio se usa la tipificación oficial del censo que corresponde al indicador; en los mapas de puntos, la categoría de las ubicaciones en el último censo disponible al georreferenciar.

| Categoría censal | Qué comprende |
| --- | --- |
| Rural agrupado | Población en localidades de hasta 2 mil habitantes |
| Rural disperso | Población dispersa, en campo abierto |
| Urbano | Localidades de más de 2 mil habitantes |

Para filtrar, la categoría urbana se divide en dos:

- **Urbano agrupado**: radios urbanos con 250 habitantes por km² o más.
- **Urbano disperso**: radios urbanos con menos de 250 habitantes por km².

Las categorías **urbano total** y **rural total** seleccionan las áreas completas, unificando agrupados y dispersos.

::: image menu-del-filtro-urbano-y-rural.png
summary: Menú del filtro urbano y rural
captured: 2026-12-18
:::
