---
title: Generar un mapa por departamentos
summary: Cómo colorear los departamentos del país a partir de una planilla con un código para cada uno.
keywords: mapa departamental, departamentos, códigos, georreferenciar por código, municipios, provincias, radios, ntiles, gradiente, coroplético
icon: map
home: 2
cover: portada.webp
goto: cartographies
code: frontend/src/backoffice/views/Dataset/, frontend/src/backoffice/views/Metric/
updated: 2026-12-23
---
El ejemplo colorea cada departamento según sus puestos de trabajo industriales y su nivel de remuneración. El procedimiento es el mismo para provincias, municipios o radios, con los códigos que correspondan.

## Preparar la planilla

Lleva **una fila por departamento**. Lo indispensable es el **código de cinco cifras**: con él Poblaciones encuentra el departamento, sin necesidad de coordenadas ni de polígonos.

- Revise que los códigos estén completos, con los ceros a la izquierda.
- Las columnas numéricas llevan solo números, sin puntos de miles ni símbolos.
- El nombre del departamento y el de la provincia pueden faltar: se agregan al descargar la información.
- No cargue promedios que luego deban sumarse. Cargue en su lugar la banda o categoría a la que pertenece cada departamento: así se puede contar cuántos hay en cada una.

::: note
Los departamentos sin información en la fuente no se incluyen, y quedan en blanco en el mapa.
:::

## Crear la cartografía y subir los datos

Elija **Nueva cartografía**, luego **Nuevo dataset**, e importe la planilla. Los pasos son los de [generar un mapa de lugares](help:guias-rapidas/generar-un-mapa-de-lugares#crear-la-cartografia).

::: image datos-importados.webp
summary: Solapa Datos con el código, la cantidad de puestos y el nivel de remuneración de cada departamento
captured: 2026-12-22
crop: 0 0 82 84
size: 580
:::

## Georreferenciar por código

1. En **Georreferenciar** elija **Códigos**.
2. Indique la columna con los códigos y la geografía, por ejemplo departamentos del censo 2022.
3. Presione **Georreferenciar**.

::: image columna-y-geografia.webp
summary: Georreferenciación por código, con la columna y la geografía elegidas
captured: 2026-12-22
size: 800
crop: 0 0 100 92
:::

Si algún código no coincide, se avisa antes de continuar. En el ejemplo ocurre con la Ciudad de Buenos Aires, que en la planilla tiene un único código y en el mapa está dividida en comunas: se puede corregir el código u omitir la fila.

::: image codigos-con-problemas.webp
summary: Aviso con las filas que no se pudieron georreferenciar y las acciones disponibles
captured: 2026-12-22
width: 80
:::

## Definir qué muestra el mapa

1. En **Indicadores**, agregue una variable para cada columna que quiera mostrar y quite el conteo de departamentos si no hace falta.
2. Abra la simbología de la cantidad de puestos y elija **Ntiles**, que reparte los departamentos en grupos con un número similar de casos.
3. En **Colores**, elija **Gradiente** y defina los dos extremos. Los tonos intermedios se calculan solos.

::: image simbologia-con-gradiente.webp
summary: Simbología en Ntiles, con un gradiente de celeste a violeta
captured: 2026-12-22
width: 80
:::

## Publicar

Anote en los [metadatos](help:publicar-y-administrar/metadatos) la fuente, el período y el recorte de los datos, y también lo que se haya hecho con ellos (filas omitidas, agrupamientos). Luego presione **Publicar** y revise [Personalizar](help:publicar-y-administrar/personalizar) y [Compartir](help:publicar-y-administrar/compartir).

## El resultado

Al hacer clic en un departamento se ven sus valores.

::: image ficha-de-un-departamento.webp
summary: Ficha de un departamento abierta sobre el mapa
captured: 2026-12-22
size: 610
crop: 0 8 64 80
:::

El selector **Variables** alterna entre la cantidad de puestos y el nivel de remuneración.

::: image mapa-por-remuneracion.webp
summary: Departamentos coloreados según el nivel de remuneración
captured: 2026-12-22
:::

Al volver a la cantidad de puestos, los departamentos se agrupan según los rangos definidos en la simbología.

::: image mapa-terminado.webp
summary: Departamentos coloreados según la cantidad de puestos industriales
captured: 2026-12-22
:::
