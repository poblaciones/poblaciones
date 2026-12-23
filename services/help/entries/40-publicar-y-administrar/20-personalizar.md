---
title: Personalizar la visualización inicial
summary: Posición de inicio, indicadores, capas base e indicadores adicionales.
keywords: personalizar, posición de inicio, extensión, interactiva, región, ubicación fija, indicadores predeterminados, capas base
goto: cartographies
code: frontend/src/backoffice/views/Customize/
updated: 2026-12-23
---
La sección **Personalizar**, en el margen superior derecho, configura la visualización inicial y qué indicadores se ofrecen al ingresar al visor.

::: image icono-personalizar.png
summary: Ícono Personalizar
captured: 2026-12-18
size: 260
:::

Lo que se define aquí es lo primero que ve quien abre el mapa. Los cambios tienen efecto al publicar la cartografía.

## Posición de inicio

Dónde se sitúa el visor cuando alguien visita la cartografía desde su ruta pública:

- **Extensión**: el área total de la cartografía.
- **Interactiva**: la ubicación del visitante, estimada por su dirección IP.
- **Región**: una zona específica (provincia, municipio, barrio u otra).
- **Ubicación fija**: latitud, longitud y nivel de zoom.

Con **Región**, la opción **Utilizar como selección activa** deja además los indicadores filtrados por esa zona.

::: image solapa-posicion-de-inicio.png
summary: Solapa Posición de inicio
captured: 2026-12-18
size: 540
:::

## Indicadores predeterminados

Activa los indicadores que se ven al ingresar.

::: image solapa-indicadores-predeterminados.png
summary: Solapa Indicadores predeterminados
captured: 2026-12-18
size: 520
:::

## Capas base predeterminadas

La información de fondo: relieve, etiquetas, vías de circulación, entre otras. Según la cartografía, puede convenir activar o desactivar alguna.

::: image solapa-capas-base-predeterminadas.png
summary: Solapa Capas base predeterminadas
captured: 2026-12-18
size: 580
:::

## Indicadores adicionales

Agrega indicadores del sitio (de uso general o propios), que se ofrecen en la ventana para agregar indicadores del visor.

::: image solapa-indicadores-adicionales.png
summary: Solapa Indicadores adicionales
captured: 2026-12-18
size: 500
:::
