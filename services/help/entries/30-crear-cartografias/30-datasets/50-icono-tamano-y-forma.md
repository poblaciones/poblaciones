---
title: Ícono, tamaño y forma de los puntos
summary: Cómo se dibuja cada punto de un dataset de ubicaciones, con un ícono o un texto, un marco y un tamaño.
keywords: ícono, marcador, pin, círculo, cuadrado, hexágono, tamaño, metros, texto, etiqueta, identificación, opciones del marcador
goto: cartographies
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
El ícono, el tamaño y la forma de los puntos se eligen en la solapa **Identificación** del dataset, en la tarjeta **Opciones del marcador**. Valen para todos sus puntos.

::: image mapa-con-pin-e-icono.webp
summary: Escuelas dibujadas con marco de pin e ícono de birrete
captured: 2026-12-22
width: 50
caption: Pin con ícono
:::

::: image mapa-con-circulo-y-texto.webp
summary: Las mismas escuelas dibujadas como círculos con la letra E
captured: 2026-12-22
width: 50
caption: Círculo con texto
:::

::: note
Para que cada categoría tenga su propio ícono (por ejemplo, uno para cada nivel de enseñanza), se lo elige en la [simbología](help:crear-cartografias/indicadores/colores) del indicador. Ese ícono reemplaza al del dataset.
:::

## Marco

Es la forma del contorno: **Círculo**, **Pin**, **Cuadrado** o **Hexágono**. **Vista previa** muestra cómo queda.

::: image marco-cuadrado.webp
summary: Opciones del marcador con marco cuadrado
captured: 2026-12-22
width: 50
caption: Cuadrado
crop: 45 18 55 42
:::

::: image marco-hexagonal.webp
summary: Opciones del marcador con marco hexagonal
captured: 2026-12-22
width: 50
caption: Hexágono
crop: 45 18 55 42
:::

## Contenido

Dentro del marco va un **Ícono** o un **Texto** (una letra o un número). Con **Seleccionar** se ofrecen dos colecciones de íconos y los **Personalizados**, que son imágenes propias; conviene que sean PNG de 64 × 64.

::: image selector-de-iconos.webp
summary: Cuadro para seleccionar un ícono
captured: 2026-12-22
width: 80
:::

En **Tipo de contenido** se elige si es **Fijo**, igual para todos los puntos, o **Variable**, tomado de una columna del dataset.

## Tamaño

Hay tres tamaños predeterminados. Con **Ajustar tamaño al cambiar el zoom** activado, los puntos se achican al alejar el mapa.

La cuarta opción, **#**, fija el tamaño en metros: el marcador ocupa sobre el territorio la altura que se indique, y se ve más grande o más chico según la escala. Sirve cuando el tamaño representa algo real, como una superficie de influencia. Con **Indicar proyección** se completa la proyección a usar.

::: image tamano-fijo-en-metros.webp
summary: Opciones del marcador con el tamaño fijo en metros
captured: 2026-12-22
size: 800
:::
