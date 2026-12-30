# Pautas del módulo `content` (Poblaciones)

Documento de arranque para retomar el trabajo sobre el sitio público de contenidos sin recorrer todo el código. Su par es `../studio/pautas_modulo_studio.md`, que describe la administración de estos contenidos.

## 1. Cómo arrancar una conversación nueva

- **Para discutir el diseño:** alcanza con este archivo.
- **Para escribir código:** subir además el zip de `frontend` y de `services` (sin `config/settings.php`). El código es la fuente de verdad: verificar nombres y firmas antes de editar.

Durante la conversación: separar lo verificado de lo supuesto, consultar con opciones las decisiones de diseño y no extender el alcance de lo pedido.

## 2. Propósito

Sitio público en `/content`: inicio, videos, novedades, páginas de texto, fichas de cartografía, delimitación, lugar, autor e institución, listados de lugares, búsqueda y catálogo. «Contacto» envía un formulario al servidor; «Suscribirse» tiene texto fijo y enlaza a la página de la lista.

**El sitio tiene que servir para otro país.** Ningún nombre de país, nivel, relevamiento ni año se escribe en el código: sale de la base o de `settings`. Lo controlan `tests/generality.test.mjs` y `GeneralityTest.php`.

### Sitio restringido

Con `ContentSettings::OnlyForAdministrators`, solo quien tiene permisos globales ve el sitio. El control está en los servicios (`ContentAccess`), no en la página: la plantilla informa el modo (`content-restricted`), los pedidos van con la sesión y sin firma de caché, y no hay RSS, mapa del sitio ni indexación. Los archivos de `MediaUrl` no se restringen.

## 3. Arquitectura

- `main.js` no usa `CommonBootstrap`: las librerías de administración (Vue Material y otras) superan el peso admitido para la primera carga. No importar componentes de `common` que las requieran.
- Vue Router en modo `history`, con la base que informa la plantilla.
- `classes/site.js` es el estado compartido (`Vue.observable`, sin Vuex).
- `classes/Api.js` concentra los pedidos al servidor.
- `App.vue` mantiene hasta 8 páginas en `keep-alive`, con clave `$route.path`. Cambiar solo el `query` no recrea la página, y una página ya visitada vuelve por `activated()`, no por `created()`.
- `window.host` es el servidor transaccional. El sitio puede servirse desde el principal (`cRemoteContent`).

### Caché

Los pedidos públicos llevan `w=<firma>` y se guardan en caché. La firma llega en `GetConfiguration` y cambia con cada edición en studio (`ContentHistory::MarkContentChanged`) o con el recálculo de lugares. Las cartografías y delimitaciones se piden con sesión (`getWithSession`), porque pueden ser privadas.

### Rutas

`router/routes.js` y `services/src/services/content/ContentRoutes.php` deben coincidir. Una ruta nueva se agrega en ambos y en `tests/routes.test.mjs`. `textPage` va antes de `notFound` y después de todas las demás, porque toma cualquier segmento.

## 4. Videos

- Un video vertical es un **reel**. Puede derivar de un video largo (`cvi_long_video_id`).
- El reel cuyo largo está publicado solo se ofrece en los contextos de reels (`vertical=1`). En filas, listados, búsqueda, autor y sugerencias de videos horizontales va el largo.
- Su dirección y su tarjeta llevan a la página del largo con `?corto=<slug>`, que lo abre superpuesto. El ícono junto al título abre el primer reel del largo.
- Los archivos están en `services/storage/content`; `classes/media.js` arma sus direcciones, incluidas las copias en otros servidores.
- `classes/usage.js` cuenta cada suceso una sola vez por reproducción.
- Un video horizontal con capítulos usa controles propios (`ChapterControls.vue`), que los muestran en la línea de tiempo.

## 5. Lugares

Las fichas y listados leen tablas `content_place*`, que se llenan desde studio (solapa Lugares). Una cartografía publicada, revocada u oculta marca o borra sus valores (`ContentInvalidation`). Las siluetas las calcula `services/py/content/place_outlines.py`, que requiere `shapely`.

## 6. Servidor

| Qué | Dónde |
|---|---|
| Rutas de servicios | `routes/frontend/content.php` |
| Lógica | `src/services/content/` |
| Consultas | `src/db/content/` |
| Tablas | `migrations/content_*.sql` |
| Ajustes | `App::Settings()->Content()`, ver `config/settings.php.sample` |

Tablas con prefijo `content_`, columnas con prefijo de tres letras, ids autonuméricos.

Para un ambiente nuevo, en este orden: `content_etapa1.sql`, `content_etapa2.sql`, `content_etapa2_delimitaciones.sql`, `content_datos_iniciales.sql`; copiar `storage/content`, compilar y recalcular todos los lugares desde studio.

## 7. Estilos

`styles/site.css`, con clases de prefijo `ct-` y variables en `.ct-site`. Cortes para pantallas angostas en 1100 px y 860 px. Los colores de los temas salen solo de `classes/palette.js`.

Pendiente: en celular, las acciones del encabezado y varias del pie deben pasar a un menú desplegable.

## 8. Convenciones de código

- Sin operador ternario ni `continue`.
- `try/catch` no esconde errores: si se atrapa uno, se informa o se vuelve a lanzar.
- Comentarios solo para el porqué, los casos límite y las interfaces; breves.
- Nombres descriptivos y funciones cortas.
- Textos y comentarios en castellano rioplatense formal; los textos para la persona usuaria, en forma impersonal.
- Al editar, respetar los finales de línea y la indentación del archivo.

## 9. Pruebas

    npm run test:content                      (desde frontend/)
    vendor/bin/phpunit src/tests/content      (desde services/)

## Ayuda en línea

Todo cambio que afecte lo que ve o hace una persona exige revisar la ayuda en línea (`/ayuda`) en la misma entrega, según `../../../services/help/pautas_ayuda.md`: `php help/revisar.php --archivos …` (desde `services/`) lista los artículos alcanzados, y la entrega informa si hay que publicar versión de ayuda.
