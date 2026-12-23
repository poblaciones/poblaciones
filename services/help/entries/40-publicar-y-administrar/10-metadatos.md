---
title: Información de metadatos
summary: Título, resumen, autores, instituciones, licencia, fuentes y adjuntos.
keywords: metadatos, título, resumen, atribución, autores, licencia, institución, fuentes secundarias, adjuntos, PDF
goto: cartographies
code: frontend/src/backoffice/views/Metadata/
updated: 2026-12-23
---
Los metadatos describen la información en general (título, autores) y en detalle (fuentes secundarias, licencia). La sección se abre con este ícono:

::: image icono-de-metadatos.png
summary: Ícono de metadatos
captured: 2026-12-18
size: 340
:::

Cada valor se modifica con el ícono de edición que lo acompaña y se confirma con el ícono de guardar o con la tecla Enter.

::: image edicion-de-un-valor.png
summary: Edición de un valor
captured: 2026-12-18
size: 340
:::

## Contenido

Indica el título y un resumen de 400 caracteres. Ambos se muestran a quien consulta la fuente de los datos que está viendo. La **Dirección** informa la ruta del mapa, disponible luego de publicar.

::: image solapa-contenido.png
summary: Solapa Contenido
captured: 2026-12-18
:::

## Atribución

Define los autores, la institución productora, la licencia con que circula la información y el contacto que se publica. Si la institución no está en la lista de **Seleccionar**, use **Crear nueva institución**.

::: image solapa-atribucion.png
summary: Solapa Atribución, con autores, licencia y contacto
captured: 2026-12-18
:::

## Instituciones

Identifica a las instituciones responsables de la creación de los datos. Se eligen de un listado, y las ya cargadas se pueden editar.

::: image seleccionar-institucion.webp
summary: Listado para seleccionar una institución
captured: 2026-12-22
width: 80
:::

Al elegir **Crear nueva institución** se pide la información general que la define: nombre, ubicación y datos de contacto. De manera opcional, se puede definir además cómo se presentan sus cartografías en el mapa:

- **Color primario**: se usa en los nombres y encabezados de las cartografías de la institución.
- **Marca de agua**: con **Agregar imagen** se sube un logotipo que se superpone al mapa en las cartografías de la institución. Conviene que tenga 240 píxeles de alto.

Como la institución puede estar en varias cartografías, el cambio se ve en todas las que la usan.

## Resumen

Una síntesis más extensa: la fundamentación del trabajo, quiénes participaron, cuándo y dónde, y toda otra información relevante. Se exhibe en el PDF de metadatos que se genera automáticamente y se ofrece en el recuadro de fuente.

::: image solapa-resumen.png
summary: Solapa Resumen
captured: 2026-12-18
:::

## Fuentes secundarias

Explican el uso de datos preexistentes: censos, cartografías u otros conjuntos. Se ofrece una lista de fuentes públicas conocidas.

::: image fuentes-secundarias-de-una-cartografia.png
summary: Fuentes secundarias de una cartografía
captured: 2026-12-18
:::

Con **Crear nueva fuente** se indica su nombre, año de edición, autores y páginas web, y en las otras solapas, la institución productora y sus datos de contacto.

::: image cuadro-de-una-fuente-nueva.png
summary: Cuadro de una fuente nueva
captured: 2026-12-18
:::

## Adjuntos

Archivos PDF relevantes para quienes consultan: informes metodológicos, listados de códigos o investigaciones de las que la información es un insumo. Se ofrecen para descargar junto con los metadatos.

::: image solapa-adjuntos.png
summary: Solapa Adjuntos
captured: 2026-12-18
:::
