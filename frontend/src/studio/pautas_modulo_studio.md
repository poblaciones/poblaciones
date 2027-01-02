# Pautas del módulo `studio` (Poblaciones)

Administración de los contenidos del sitio público, que describe `../content/pautas_modulo_content.md`. Las convenciones de código y la forma de trabajo de ese documento valen también acá.

## 1. Cómo arrancar una conversación nueva

Subir el zip de `frontend` y de `services` (sin `config/settings.php`).

## 2. Propósito y acceso

En `/studio`, con solapas: Inicio, Videos, Novedades, Páginas, Enlaces, Redirecciones, Lugares, Láminas, Videografías (ver `../../videography/pautas_modulo_videografias.md`) y Estadísticas. Solo para administradores del sitio; todo servicio empieza con `CheckStudioAccess()` (`routes/studio/permission.php`).

## 3. Arquitectura

- Sigue el formato de `packs` y `admins`: `CommonBootstrap`, Vue Material, grilla con encabezado y ventanas de edición.
- `views/Layout.vue` monta solo la solapa activa.
- `classes/Db.js` concentra los servicios, con el gerundio del intento para informar errores.
- Del lado del servidor: `routes/studio/*.php` y `src/services/studio/`.

### Al guardar

- Antes de modificar o borrar se registra el estado anterior (`ContentHistory`), que permite restaurarlo.
- Todo cambio visible en el sitio llama a `ContentHistory::MarkContentChanged()`; sin eso, el sitio sigue entregando lo guardado en caché.
- Un cambio de dirección de un video crea su redirección.

### Interfaz

Se entra poco a estas pantallas: cada una tiene que entenderse sola.

- Cada solapa y cada sección empiezan con un `SectionHelp` de dos renglones que diga qué se hace ahí y qué efecto tiene.
- Lo que se guarda al instante usa `md-switch`, no casilla de verificación.
- Lo que se elige se ve antes de elegirlo: color, música o plantilla con su vista previa, sobre un fondo que la distinga.
- Las listas largas tienen filtro, alto máximo con desplazamiento, borde y ancho máximo (unos 500 px).
- Una grilla que abre al hacer clic en la fila tiene además la acción «Editar». La firma es `onRowClick(grid, item)`: recibir solo `item` abre la ventana con «undefined».
- `generality.test.mjs` (de `content`) revisa también `studio`: ni los datos de muestra nombran países, niveles, relevamientos o años.

## 4. Videos

- La ventana de edición (`views/Videos/VideoPopup.vue`) tiene las solapas General, Archivo, Textos, Temas y fuentes, Redes, y Capítulos (no en los reels). Al validar pasa a la solapa del error.
- El vínculo de un reel con su video largo se elige en Temas y fuentes.
- La conversión se hace en el navegador, en un worker (`workers/convert.worker.js`, con `mediabunny`); es el único lugar que carga esa biblioteca.
- El nombre de los archivos sale del tipo y del título, no se edita (`VideoFileNames.php`). Al cambiar el título se renombran.
- `classes/youtube.js` arma la descripción para YouTube, con capítulos y enlaces a redes.

### Importación desde zip

«Importar» recibe uno o varios `NOMBRE_site.zip` de producción (`format: poblaciones-video`).

- `classes/zipReader.js` lee el directorio del zip y recorta cada archivo con `File.slice`: nunca se carga entero en memoria. Los mp4 y las imágenes tienen que venir sin comprimir.
- `classes/videoPackage.js` valida el manifiesto, lo lleva a los campos del sitio y compara con lo existente. `StudioVideoImportService.php` guarda todo en un solo pedido, una vez subido el archivo.
- Identidad: `cvi_key`; si no, `cvi_source`; si no, el título. Las dos últimas piden confirmación. Una reimportación conserva la dirección y el estado, reemplaza solo los campos marcados y no vuelve a subir un archivo idéntico.
- Un reel cuyo largo no está guarda su clave en `cvi_long_video_key`; el vínculo se completa al importar el largo. Un vínculo elegido en studio no se pisa.
- `cvi_social` y `cvi_subtitles` se guardan con `json_encode`, que escapa los emojis: la conexión es `utf8` de tres bytes. Los demás textos los pierden (`PlainText.php`), y la vista previa lo avisa.
- `video_redes.mp4` no se sube: se descarga o comparte desde la misma pantalla, mientras el zip sigue abierto.

### Redes

- `classes/socialTexts.js` tiene los límites de cada red. El conteo de X reproduce el de `twitter-text` (sus valores están en las pruebas).
- Solo X admite recibir el texto en la dirección de publicación; en las demás se copia y se pega.

## 5. Lugares

Definen los niveles, las medidas y sus fuentes, y lanzan el cálculo (`Places/Calculation.vue`), que avanza por pasos. La comprobación de un lugar (`PlaceCheck.vue`) compara sus valores calculados con los que obtiene el visor.

## 6. Pruebas

    npm run test:studio     (desde frontend/)

## Ayuda en línea

Todo cambio que afecte lo que ve o hace una persona exige revisar la ayuda en línea (`/ayuda`) en la misma entrega, según `../../../services/help/pautas_ayuda.md`: `php help/revisar.php --archivos …` (desde `services/`) lista los artículos alcanzados, y la entrega informa si hay que publicar versión de ayuda.
