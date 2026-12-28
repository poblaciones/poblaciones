---
title: Georreferenciar
summary: Vincular los datos con el territorio por ubicación, por código o por polígonos.
keywords: georreferenciar, latitud, longitud, códigos, polígonos, WKT, GeoJson, radios, departamentos, errores, filas omitidas
goto: cartographies
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
Georreferenciar es indicar de qué manera se vinculan los datos con coordenadas. La solapa ofrece tres formas.

## Por ubicación

Se indican las variables que contienen la latitud y la longitud de cada fila.

::: image columnas-de-latitud-y-longitud.webp
summary: Columnas de latitud y longitud elegidas
captured: 2026-12-22
crop: 0 0 100 90
size: 800
:::

El resultado es un punto por cada fila.

::: image resultado-por-ubicacion.webp
summary: Mapa de puntos obtenido por latitud y longitud
captured: 2026-12-22
crop: 22 8 78 79
size: 750
:::

## Segmentos

Para representar recorridos o flujos, como el origen de los visitantes de una ciudad, cada fila necesita dos pares de coordenadas. Active **Georreferenciar segmentos** e indique la latitud y la longitud del inicio y del fin. Se dibuja una línea por fila.

::: image columnas-de-un-segmento.webp
summary: Columnas de inicio y fin de cada segmento
captured: 2026-12-22
size: 800
:::

El resultado son las líneas entre cada par de puntos, que admiten colores por categoría como cualquier otro indicador.

::: image resultado-con-segmentos.webp
summary: Mapa de segmentos desde cada ciudad de origen hasta un destino
captured: 2026-12-22
crop: 28 10 72 81
size: 690
:::

## Por código

Se indica qué referencia geográfica usar (por ejemplo, provincias de 2010 o departamentos de 2022) y qué variable tiene los códigos. Los códigos conocidos son:

- Provincias y departamentos de los censos de 1869, 1980, 1991, 2001, 2010 y 2022.
- Radios de los censos de 1991, 2001, 2010 y 2022.
- Departamentos de la muestra censal de 1869.
- Municipios del censo 2022.

El botón **Consultar valores** muestra los códigos de la geografía seleccionada tal como están definidos en el sitio.

::: image columna-y-geografia.webp
summary: Columna con los códigos y geografía elegida
captured: 2026-12-22
size: 800
crop: 0 0 100 92
:::

El resultado son las zonas de la geografía elegida, cada una con los datos de su fila.

::: image resultado-por-codigo.webp
summary: Mapa de departamentos obtenido por sus códigos
captured: 2026-12-22
size: 880
crop: 0 0 100 90
:::

## Por polígonos

Se indica solo la variable de texto con la geometría (polígono, polígono múltiple, línea o línea múltiple) en formato Well-known-text (WKT) o GeoJson. Al importar formatos geoespaciales (GeoPackage o Shapefile), esa columna se genera sola.

Para comenzar, presione **Georreferenciar**.

## Corrigiendo información

Es frecuente que algunos registros no coincidan con el espacio de referencia, sobre todo en listados grandes o reunidos de muchas fuentes: códigos mal escritos, latitud y longitud invertidas o con el signo equivocado. En esos casos se muestran las filas con problemas y las opciones para resolverlos.

::: image filas-con-problemas.webp
summary: Filas que no se pudieron georreferenciar
captured: 2026-12-22
width: 80
:::

## Georreferenciación exitosa

Al terminar, el panel se muestra colapsado, con el resumen de filas georreferenciadas y omitidas. Si se consiguen valores más precisos o corregidos, **Volver a georreferenciar** repite el proceso.

::: image resumen-de-una-georreferenciacion-completa.png
summary: Resumen de una georreferenciación completa
captured: 2026-12-18
size: 600
:::
