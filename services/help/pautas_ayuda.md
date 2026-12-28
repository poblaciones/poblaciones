# Pautas de la ayuda en línea (`/ayuda`)

Valen para todo cambio en `frontend/` o `services/` que afecte lo que ve o hace una persona en el mapa (`/map`) o en el
backoffice (`/users`). Las pantallas administrativas (`/logs`, `/admins`, `/packs`) se documentan en sus guías aparte.
`/table` no está en producción y no se documenta.

## 1. Cuando cambia el código

Lo hace quien modifica el código, en la misma entrega.

1. **Encontrar lo alcanzado.**
   - `php help/revisar.php --archivos <archivos modificados>` (desde `services/`) lista los artículos cuyo dato `code`
     nombra esos archivos o sus carpetas.
   - Buscar en `help/entries` los rótulos que cambiaron o se retiraron (`grep -rn "Sumarizar dataset" help/entries`).
2. **Actualizar** el texto, `updated` y, si cambió, `code` y `keywords`. Una función nueva lleva su artículo, en
   `status: draft` si no está terminado.
3. **Capturas.** Si la zona capturada cambió de forma visible, reemplazarla y actualizar `captured` y `summary`. Si no
   se puede capturar, se deja la anterior y se informa. No se regeneran las que no cambiaron.
4. **Verificar:** `php help/revisar.php` sin problemas.
5. **Informar en la entrega**, siempre, con una de estas dos líneas:
   - «**Hay cambios de ayuda**: publicar versión de ayuda», con la lista de artículos y capturas modificados.
   - «Sin cambios de ayuda».

### Antes de modificar la ayuda desde el código

La ayuda se puede editar en el sitio publicado, y esas ediciones no están en el repositorio hasta que se traen. Antes
de cambiar `help/entries` o `help/images` se pide confirmar que estén al día: en el sitio, pie de página, «Descargar
cambios», y expandir el zip sobre `services/`. El zip trae solo lo nuevo o modificado desde la última publicación; si
incluye `help_eliminados.txt`, se borran los archivos que enumera.

## 2. Edición en el sitio

- Editan los usuarios con privilegio de megausuario (A) o editor del sitio (E), desde «Editar la ayuda», al pie.
- El servidor guarda en `services/help` de la instalación que publica la ayuda, que necesita permiso de escritura.
- En una instalación con cáscara, el transaccional confirma la identidad con un pase de un solo uso y la habilitación
  dura 8 horas.
- La ayuda se publica con su propio pase (`build.sh help`), que reemplaza la del servidor. Antes, el script consulta
  `/ayuda?changes` y pide confirmación si hay ediciones del sitio que no están en las fuentes.
- Al instalarse, el servidor registra en `storage/help/published.txt` el hash de cada archivo. No debe borrarse
  `storage/help` (ese registro, lecturas, valoraciones y uso de las fichas).

## 3. Archivos

```
services/help/
  entries/NN-modulo/_index.md                    Datos y presentación del módulo
  entries/NN-modulo/NN-articulo.md
  entries/NN-modulo/NN-grupo/_index.md           Solo el título del grupo
  entries/NN-modulo/NN-grupo/NN-articulo.md
  images/<ruta pública>/archivo.png
  revisar.php
```

`NN` fija el orden (de 10 en 10). La ruta pública es la misma sin prefijos: `/ayuda/modulo/grupo/articulo`. Cambiar el
prefijo no cambia la dirección; cambiar el nombre sí, y rompe los enlaces `help:` que lo usen. Un módulo o grupo en
borrador oculta lo que contiene.

```
---
title: Filtrar por región
summary: Acotar los valores de los indicadores a una o varias zonas.
keywords: filtrar, región, zona, provincia, selección múltiple
goto: map
updated: 2026-12-22
code: frontend/src/map/
---

Primer párrafo: para qué sirve y cómo se llega.

::: image panel-filtrar.png
summary: Panel Filtrar con las zonas de una delimitación
captured: 2026-12-18
:::

## Selección

- **Selección múltiple**: cada zona elegida se suma a la selección.

::: note
Texto de una nota.
:::
```

| Dato | Obligatorio | Uso |
| --- | --- | --- |
| `title`, `summary`, `updated` | Sí | El resumen (una o dos oraciones) se muestra en el buscador |
| `keywords` | Publicados | Sinónimos y rótulos de pantalla, separados por comas |
| `code` | Esperado | Rutas desde la raíz del repositorio (`services/…`, `frontend/…`); terminada en `/` abarca la carpeta |
| `goto` | No | `map`, `cartographies` o `register` (tabla en `HelpDestinations`) |
| `status` | No | `published` (por omisión) o `draft` |
| `icon` | Módulos y fichas | Nombre de Font Awesome 5 sin `fa-` |
| `cover` | No | Imagen decorativa que encabeza el artículo, sobre el título, a medio ancho. Archivo propio, distinto de las capturas |
| `home` | No | En un artículo, un número que le da ficha en la portada; en un módulo, `no` para no tenerla |
| `homeTitle`, `homeSummary`, `homeSection` | No | Título y texto breves de la ficha, y sección de destino |
| `layout` | No | `presentation` en la presentación de un módulo |

Markdown admitido: párrafos, `##`, `###`, listas de un nivel, tablas, `**negrita**`, `*cursiva*`, `` `código` `` y los
enlaces `https://`, `mailto:`, `help:modulo/articulo#seccion` y `goto:clave`. No se admite HTML. Bloques: `image` (datos
`summary`, `captured`, `width`, `size`, `crop`, `caption`), `note` y `warning`. `width` es el porcentaje del artículo;
`size`, un ancho fijo en píxeles para mostrar la captura más chica; `crop`, la zona visible en porcentajes (`x y ancho alto`),
que puede salir de la imagen hasta un 25 % por lado y deja en blanco lo que queda afuera.

Las capturas seguidas con `width` de 50 o menos se muestran lado a lado: se usan para comparar variantes, cada una con su
`caption`.

Una lista numerada puede interrumpirse con una imagen: el paso siguiente se escribe con su número y lo conserva.

El código del motor está en `src/classes/help/`, `src/controllers/help/`, `templates/frontend/help*.twig` y
`web/static/help/`.

## 4. Redacción

Quien abre la ayuda quiere resolver algo concreto y volver a su tarea.

- Castellano rioplatense formal («usted»: «elija», «indique»), sin coloquialismos, en oraciones cortas.
- El primer párrafo dice para qué sirve y cómo se llega.
- Los rótulos van en **negrita** y tal como se ven. No se describen controles por color.
- Sin «simplemente», «fácilmente» ni adjetivos de promoción.
- Lista numerada cuando el orden importa; viñetas para opciones; tabla solo para comparar.
- `::: warning` solo para lo que no se puede deshacer o afecta a otras personas.
- Fechas, cantidades y límites solo si el sitio los fija.
- Un artículo de más de unas seis secciones se divide.
- Lo que solo pueden hacer los administradores del sitio (por ejemplo, «Nivelar») no se documenta acá.

**Qué contiene un artículo de una función.** Primero qué consigue la persona, con la imagen del resultado; después cómo
se hace, con una captura en cada paso que cambia de pantalla; al final las variantes, comparadas lado a lado. Una lista
de nombres de opciones sin decir para qué sirve cada una no alcanza.

**Se busca por la tarea, no por la solapa.** El título dice lo que la persona quiere lograr («Ícono, tamaño y forma de
los puntos»), aunque la pantalla se llame de otro modo («Identificación»).

**Ante una duda prevalece el código.** Se escribe lo que hace el sitio, y la discrepancia con un documento, una guía
anterior o el pedido se informa en la entrega. Lo que no se puede verificar no se afirma.

| Tipo de artículo | Título |
| --- | --- |
| Presentación de un módulo | El nombre del módulo |
| Pantalla o función | El nombre que muestra el sitio |
| Guía rápida (`10-guias-rapidas`): una tarea completa con un ejemplo | Verbo en infinitivo |

## 5. Capturas

Todo lo que cambia el aspecto del mapa se muestra en el mapa. Las guías rápidas llevan portada y terminan con la imagen
del mapa construido.

- **Una pantalla por imagen.** Sin composiciones de varias capturas, textos superpuestos ni números sueltos. Si son dos
  momentos, son dos imágenes, con su paso o su `caption`.
- **Lo que el texto nombra se ve.** Si dice que se presiona un botón o un ícono, la captura lo muestra completo, con la
  barra en que está. Si la captura principal no puede mostrarlo (un ícono al pie de un panel que no entra), se agrega
  un recorte chico de esa zona.
- **Nada cortado a medias.** Un recorte deja cada botón, panel o barra entero adentro o entero afuera. Lo usual que se
  corta: la fila de botones de arriba a la derecha, el selector de mapa de abajo a la izquierda, el panel de
  estadísticas y el título de la barra superior.
- Recortada a lo que dice el texto; un cuadro de diálogo, al cuadro, sin el fondo oscurecido. La captura de la pantalla
  completa es la excepción: el resultado de una guía o la presentación de una pantalla.
- El texto de la imagen no se ve más grande que el del artículo: si ocurre, se fija `size`. Se revisa al agregarla.
- Nunca dos capturas seguidas: entre ambas va un párrafo que presente la segunda, o la segunda sobra. La excepción es
  la comparación lado a lado (`width` de 50 o menos y `caption` en las dos). Lo controla `php help/revisar.php`.
- Para mostrar un efecto de grados (bajo y alto) alcanzan los dos extremos.
- Sin recuadros ni flechas agregados. Las capturas anteriores que señalan un botón se mantienen hasta que se rehagan.
- El ejemplo de la imagen es el del texto, con los mismos nombres y valores.
- Los ejemplos se diversifican entre artículos (escuelas, empleo, bibliotecas, censo): cada función se muestra con los
  datos que mejor la explican.
- Sin información personal (nombres de cuentas, correos).
- `webp` o `png` de hasta 1600 px de ancho, nombre en minúsculas con guiones, `summary` obligatorio (es su texto
  alternativo y permite revisar el artículo sin la imagen).
- La portada (`cover`) es un archivo propio, no una de las capturas, de 800 × 500 px: todas del mismo tamaño. Si muestra
  un panel, va ampliado y con un ejemplo distinto del que explica el artículo.

**Cómo se toman.** Con Arturito, sobre la instalación que indique el `base_url` de su `arturito.ini` (leerlo antes de
capturar) y con la cuenta de capturas. Las cartografías de ejemplo son propias, quedan con acceso Privado y no se
modifican las que ya existían en la cuenta.

**Antes de entregar** se mira cada captura en la página, con su recorte y tamaño aplicados y junto al párrafo que la
presenta, no el archivo original. `php help/revisar.php` no controla lo que se ve en la imagen.

No se quita una captura de un artículo porque su archivo no está en la copia de trabajo.
