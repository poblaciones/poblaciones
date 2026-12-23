---
title: Variables e indicadores calculados
summary: Calcular columnas y usar los asistentes de conteo y rastreo.
keywords: calcular, operación, conteo, rastreo, distancia, indicador de referencia, suma, mínimo, máximo
code: frontend/src/backoffice/views/Dataset/
updated: 2026-12-23
---
Un indicador puede basarse en variables calculadas a partir de los datos del dataset o de otros indicadores de la plataforma. Se calculan con la opción **Calcular** del menú de columna, y las derivadas de otros indicadores, con los asistentes **Conteo** y **Rastreo** de la solapa **Indicadores**.

## Calcular una variable

**Calcular** aplica una operación a todas las filas y guarda el resultado en esa columna, cuyos valores anteriores se reemplazan.

::: image opcion-calcular-en-el-menu-de.png
summary: Opción Calcular en el menú de una columna
captured: 2026-12-18
size: 380
:::

Se elige la operación y, para cada valor que requiere, su origen: una variable, un número o texto escrito en el momento, una de las constantes 1, 10 y 100, o «[Nulo]» donde se admite. Las variables numéricas ofrecen operaciones aritméticas, de comparación y de texto; las de texto, solo de texto.

::: image cuadro-calcular.png
summary: Cuadro Calcular
captured: 2026-12-18
:::

«Divide», «Resto» y «Porcentaje» dan un valor nulo cuando el divisor es cero. Si el resultado de una operación de texto supera el ancho de la variable, se conserva la parte que entra.

## Asistentes de conteo y rastreo

Hacen cálculos espaciales para las filas de un dataset a partir de otros indicadores. Ambos requieren que el dataset esté georreferenciado.

::: image botones-rastreo-y-conteo.png
summary: Botones Rastreo y Conteo
captured: 2026-12-18
:::

- **Conteo** suma los valores de los elementos de un indicador que están a una distancia dada de cada fila. Permite estimar, por ejemplo, cuántas personas viven cerca de cada escuela, o cuántas escuelas hay cerca de cada radio censal.
- **Rastreo** calcula la distancia de cada elemento al más cercano de otro indicador (ej. a la escuela más próxima de cada biblioteca).

## Indicador de referencia

Los dos asistentes comienzan por elegir el indicador con el que se calcula: cualquiera publicado en Poblaciones, de datos públicos o de cartografías a las que tenga acceso. Luego se eligen la edición, el nivel y la variable. Si la variable es categórica, **Filtrar por** lista sus categorías: el cálculo incluye las marcadas, y debe quedar al menos una.

::: image asistente-de-conteo-indicador.png
summary: Asistente de conteo: indicador y categorías
captured: 2026-12-18
size: 620
:::

## Conteo

El último paso define qué se guarda y el criterio de inclusión. Para una variable que no es un conteo simple se pueden guardar **Valor (suma)**, **Valor (mínimo)**, **Valor (máximo)** y **Conteo**, al menos uno. Con un conteo simple se guarda solo **Conteo**.

**Distancia desde el centroide** incluye los elementos hasta la distancia indicada, en kilómetros, desde el centro del elemento; **Polígono del elemento** incluye los que quedan dentro de su polígono. En los datasets de ubicaciones se ofrece solo la distancia máxima. La distancia debe estar entre 0 y 500 km.

::: image asistente-de-conteo-resultados.png
summary: Asistente de conteo: resultados y criterio de inclusión
captured: 2026-12-18
size: 600
:::

## Rastreo

La distancia al elemento más cercano, en kilómetros, se guarda en una variable. Son opcionales:

- **Descripción** del elemento más cercano, si el nivel tiene descripciones.
- **Valor** de la variable en ese elemento, si no es un conteo simple.
- **Coordenadas** del elemento más cercano.

**Limitar coincidencias** fija una distancia máxima (0 a 500 km). Los elementos sin coincidencia dentro de ella quedan sin valor.

::: image asistente-de-rastreo.png
summary: Asistente de rastreo
captured: 2026-12-18
size: 600
:::

## Indicadores resultantes

El asistente guarda cada resultado en una variable nueva y crea un indicador para la distancia, la suma, el mínimo, el máximo y el conteo. La simbología se define automáticamente (Ntiles de hasta cinco categorías cuando la distribución lo permite, o Simple) y se puede modificar. La suma de un indicador normalizado se guarda con el total de la normalización, y el indicador resultante la conserva.
