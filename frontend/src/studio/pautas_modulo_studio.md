# Pautas del módulo `studio` (Poblaciones)

Administración de los contenidos del sitio público, que describe `../content/pautas_modulo_content.md`. Las convenciones de código y la forma de trabajo de ese documento valen también acá.

## 1. Cómo arrancar una conversación nueva

Subir el zip de `frontend` y de `services` (sin `config/settings.php`).

## 2. Propósito y acceso

En `/studio`, con solapas: Inicio, Videos, Novedades, Páginas, Enlaces, Redirecciones, Lugares y Estadísticas. Solo para administradores del sitio; todo servicio empieza con `CheckStudioAccess()` (`routes/studio/permission.php`).

## 3. Arquitectura

- Sigue el formato de `packs` y `admins`: `CommonBootstrap`, Vue Material, grilla con encabezado y ventanas de edición.
- `views/Layout.vue` monta solo la solapa activa.
- `classes/Db.js` concentra los servicios, con el gerundio del intento para informar errores.
- Del lado del servidor: `routes/studio/*.php` y `src/services/studio/`.

### Al guardar

- Antes de modificar o borrar se registra el estado anterior (`ContentHistory`), que permite restaurarlo.
- Todo cambio visible en el sitio llama a `ContentHistory::MarkContentChanged()`; sin eso, el sitio sigue entregando lo guardado en caché.
- Un cambio de dirección de un video crea su redirección.

## 4. Videos

- La ventana de edición (`views/Videos/VideoPopup.vue`) tiene las solapas General, Archivo, Textos, Temas y fuentes, y Capítulos (no en los reels). Al validar pasa a la solapa del error.
- El vínculo de un reel con su video largo se elige en Temas y fuentes.
- La conversión se hace en el navegador, en un worker (`workers/convert.worker.js`, con `mediabunny`); es el único lugar que carga esa biblioteca.
- El nombre de los archivos sale del tipo y del título, no se edita (`VideoFileNames.php`). Al cambiar el título se renombran.
- `classes/youtube.js` arma la descripción para YouTube, con capítulos y enlaces a redes.

## 5. Lugares

Definen los niveles, las medidas y sus fuentes, y lanzan el cálculo (`Places/Calculation.vue`), que avanza por pasos. La comprobación de un lugar (`PlaceCheck.vue`) compara sus valores calculados con los que obtiene el visor.

## 6. Pruebas

    npm run test:studio     (desde frontend/)

## Ayuda en línea

Todo cambio que afecte lo que ve o hace una persona exige revisar la ayuda en línea (`/ayuda`) en la misma entrega, según `../../../services/help/pautas_ayuda.md`: `php help/revisar.php --archivos …` (desde `services/`) lista los artículos alcanzados, y la entrega informa si hay que publicar versión de ayuda.
