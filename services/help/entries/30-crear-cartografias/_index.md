---
title: Crear cartografías
summary: Cómo cargar datos, ubicarlos en el mapa y definir los indicadores.
keywords: crear mapas, cartografía, dataset, indicador, metadatos, georreferenciar, glosario
icon: layer-group
goto: cartographies
code: frontend/src/backoffice/
updated: 2026-12-22
---
Poblaciones es un proyecto abierto y colaborativo, que se nutre de los comentarios, aportes y trabajos de usuarios, analistas de datos, docentes, desarrolladores y otros. Permite elaborar mapas con información georreferenciada o georreferenciable, que luego se pueden poner a disposición de otras personas para el trabajo en equipo o para su difusión.

Este es un ejemplo de lo que se puede armar con una planilla de escuelas. El recorrido completo está en [generar un mapa de lugares](help:guias-rapidas/generar-un-mapa-de-lugares).

::: image mapa-de-escuelas.webp
summary: Mapa publicado de escuelas, con un color por nivel y su panel de resumen
captured: 2026-12-22
:::

## Glosario inicial

- **Cuenta de usuario**: para subir información se necesita una cuenta. Son gratuitas y solo piden una dirección de correo electrónico, que identifica a la cuenta.
- **Datos georreferenciados**: tienen indicada una ubicación geográfica, por latitud y longitud o por polígonos (zonas).
- **Datos georreferenciables**: no tienen información geoespacial, pero incluyen códigos (de departamento, de provincia, de radio) que se pueden vincular con mapas que la plataforma ya conoce.
- **Cartografía**: el conjunto mínimo de información que se puede publicar. Se compone de uno o varios datasets y de sus metadatos.
- **Metadatos**: atributos que presentan la información, como el título, los autores o un resumen. Explican cómo fue elaborada, qué alcance tiene, cómo interpretar sus valores y cómo contactar a sus productores.
- **Dataset**: listado de lugares o zonas geográficas, con atributos que describen a cada elemento.
- **Indicador**: selección de una variable de un dataset que se representa en el mapa según criterios de segmentación y visualización.
