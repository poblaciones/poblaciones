# MpGrid

Grilla genérica del backoffice: ordenamiento, búsqueda, paginación, jerarquías,
selección múltiple y acciones por fila.

Está registrada globalmente en `main.js`, así que se usa como `<mp-grid>` sin
importarla en cada página.

    <mp-grid :items="list" :columns="gridColumns" :actions="gridActions" />

## Principio de uso

La grilla se configura **declarando qué se quiere mostrar**, no escribiendo el
HTML de las celdas. No expone slots: todo se indica por propiedades. La razón es
que el listado se vea igual en todo el backoffice, sin que cada pantalla vuelva
a resolver a mano un tooltip, un ícono de estado o un botón de borrar.

Si aparece un caso que la API no cubre, corresponde **extender la grilla** con
el concepto genérico que falta (como se hizo con `type: 'switch'` o con `badge`
en las acciones), no resolverlo por fuera en la página.

## Ejemplo completo

```js
computed: {
    gridColumns() {
        var loc = this;
        return [
            { property: 'Caption', caption: 'Título', href: function (item) { return loc.getWorkHref(item); } },
            { property: 'Group.Caption', caption: 'Grupo' },
            { property: 'DatasetCount', caption: 'Datasets', size: 1, tooltip: function (item) { return item.DatasetNames; } },
            {
                property: 'TotalSizeBytes', caption: 'Tamaño', sortType: 'number',
                value: function (item) { return loc.formatMB(item.TotalSizeBytes); },
            },
            { property: 'IsIndexed', caption: 'Indexado', type: 'switch', onChange: function (item) { loc.onIndexedChanged(item); } },
        ];
    },
    gridActions() {
        var loc = this;
        return [
            { icon: 'public', caption: 'Publicar', onClick: function (grid, item) { loc.onPublish(item); }, isEnabled: function (item) { return !loc.publishDisabled(item); } },
        ];
    },
},
```

```html
<mp-grid
    :items="works"
    :columns="gridColumns"
    :actions="gridActions"
    :rowClick="onRowClick"
    :pageSize="50"
    canDelete
    :entityName="entityName.single"
    @itemDelete="onItemDelete" />
```

## Propiedades de la grilla

| Propiedad | Tipo | Default | Descripción |
|---|---|---|---|
| `items` | Array | (requerida) | Los objetos a listar. |
| `columns` | Array | `[]` | Definición de columnas (ver abajo). |
| `caption` | String | primera columna | Propiedad que actúa como columna descriptiva: va primera y, si `onlySearchDescriptions` está activo, es la única que filtra el buscador. |
| `onlySearchDescriptions` | Boolean | `false` | Restringe el buscador a la columna descriptiva. Por defecto busca en todas las columnas mostradas. |
| `actions` | Array | `[]` | Acciones por fila (ver abajo). |
| `canEdit` | Boolean | `false` | Agrega la acción de editar, que emite `itemEdit` (o, con `editNewTab`, abre la pestaña de edición). |
| `editNewTab` | Boolean | `false` | La edición se abre en otra pestaña, una por ítem (ver "Edición en pestaña nueva"). |
| `canDelete` | Boolean | `false` | Agrega la acción de eliminar, que **siempre confirma** y luego emite `itemDelete`. |
| `isItemEditEnabled` | Function | `null` | `(item) => bool`; muestra u oculta la acción de editar por ítem. |
| `isItemDeleteEnabled` | Function | `null` | Ídem para la de eliminar. |
| `entityName` | String | `'elemento'` | Nombre singular de lo que se lista (`'cartografía'`), para los textos de confirmación. |
| `deleteConfirmMessage` | Function | `null` | `(itemOrItems) => string`; texto de la confirmación de borrado. |
| `pageSize` | Number | `10` | Filas por página. Toda grilla pagina por defecto; `null` desactiva. |
| `pageSizeOptions` | Array | `[10, 50, 100]` | Tamaños de página que ofrece el selector. |
| `hasChildren` | Boolean | `false` | Habilita jerarquías (ver abajo). |
| `multiSelect` | String | `'no'` | `'no'`, `'yes'` (siempre activa) u `'optional'` (con botón para activarla). |
| `rowClick` | Function | `null` | `(grid, item)` al hacer clic en una fila, fuera de los botones de acción. |
| `settingsKey` | String | `null` | Si se define, persiste columna y sentido de orden entre sesiones. |
| `defaultSortBy` | String | `caption` | Propiedad por la que ordena inicialmente. |
| `defaultSortOrder` | String | `'asc'` | `'asc'` o `'desc'`. |
| `emptyMessage` | String | `'No hay elementos para mostrar.'` | Texto cuando la lista está vacía. Si el vacío lo produjo la búsqueda, la grilla usa un mensaje propio que lo aclara. |
| `captionWidth` | String | `'400px'` | Ancho de la columna descriptiva, si no declara un `size`. |
| `maxWidth` | String | `null` | Tope opcional al ancho de la tabla. No hace falta para que no se estire. |

### Eventos

| Evento | Carga | Cuándo |
|---|---|---|
| `itemEdit` | `item` | Con `canEdit`, al usar la acción de editar. No se emite con `editNewTab`. |
| `itemDelete` | `item` o `[items]` | Con `canDelete`, **una vez confirmado** el borrado. Llega un array si vino de una selección múltiple. |

`itemDelete` llega ya confirmado: el handler ejecuta el borrado directamente, no
vuelve a preguntar.

## Columnas

Cada columna es un objeto. Propiedades comunes a todos los tipos:

| Clave | Descripción |
|---|---|
| `property` | Propiedad del ítem. Admite notación de punto: `'Group.Caption'`. |
| `caption` | Título de la columna. Si se omite, se usa `property`. |
| `size` | `1` a `7` (80/130/180/240/320/400/500px). Sin `size`, el ancho se ajusta al título y a la cantidad de íconos. |
| `width` | Ancho en píxeles (número). Pisa a `size` si ambos están. |
| `align` | Alineación del **contenido**: `'left'`, `'center'`, `'right'`. Default: izquierda en la descriptiva, centro en las demás. |
| `sortable` | `false` para que no se pueda ordenar por ella. |
| `sortType` | `'text'` (default), `'number'`, `'date'`, `'boolean'`. |
| `sortValue` | `(item) => valor` para ordenar por algo distinto de lo que se muestra. |
| `tooltip` | Texto del tooltip. Fijo o `(item) => string`. |
| `href` | Muestra el valor como link. Fijo o `(item) => string`. |

| `narrow` | Qué se hace con la columna en pantallas angostas (ver abajo). |
| `detail` | `(item) => string`; texto que reemplaza al «Título: valor» en el modo `'detail'`. |

### Pantallas angostas

Hasta 768 px la grilla ocupa el ancho disponible, las acciones pasan a un menú de tres puntos con sus nombres, en una
columna final sin título, y cada columna sigue su `narrow`:

| Valor | Efecto | Por defecto en |
|---|---|---|
| `'merge'` | Sus íconos van en una única celda de estados, sin título | `type: 'status'` e `'icons'` |
| `'detail'` | «Título: valor» debajo de la descriptiva | texto |
| `'show'` | Conserva su celda | `type: 'switch'` |
| `'hide'` | No se muestra | |

Un dato que en escritorio solo está en un tooltip necesita `narrow: 'detail'` con `detail`, porque en un teléfono no se
puede ver de otro modo (por ejemplo, la fecha de modificación en `Works.vue`).

El **título** de columna va centrado siempre, salvo el de la primera; `align` no
lo afecta.

`sortType: 'date'` hay que declararlo siempre: las fechas suelen llegar como
texto y no hay forma de distinguirlas de una columna de texto común. `'number'`
y `'boolean'` se infieren solos.

### `type: 'text'` (default)

| Clave | Descripción |
|---|---|
| `value` | `(item) => valor` a mostrar, en vez del valor crudo de `property`. |
| `html` | `true` para insertarlo como HTML en vez de texto plano. |

Los booleanos se muestran como "Sí"/"No" sin configurar nada.

### `type: 'switch'`

Un switch atado a `property`, que debe ser booleana.

| Clave | Descripción |
|---|---|
| `onChange` | `(item, value)` al cambiarlo. Es donde se guarda el cambio. |
| `disabled` | `(item) => bool`, opcional. |

```js
{
    property: 'SegmentedCrawling', caption: 'Segmentado', type: 'switch',
    onChange: function (item) { loc.onSegmentedCrawlingChanged(item); },
    disabled: function (item) { return !item.IsIndexed; },
}
```

### `type: 'icons'`

Fila de íconos en línea. Cada uno se declara en `icons`, con `icon`, `text`,
`tooltip` y `show` (todos fijos o funciones `(item)`).

Los que llevan `text` se separan con coma entre sí; los que no, van pegados.

```js
{
    property: 'Modificado', caption: 'Modificado',
    type: 'icons', sortType: 'date',
    sortValue: function (item) { return speech.GetValidaDate(item); },
    icons: [
        { icon: 'fas fa-history', show: function (item) { return !!loc.logInfo(item); }, tooltip: function (item) { return loc.logInfo(item); } },
        { icon: 'fas fa-table', text: function (item) { return item.DatasetCount; }, tooltip: 'Datasets' },
    ],
}
```

### `type: 'status'`

Un ícono principal (`icon`, `color`, `tooltip`) más una lista opcional de íconos
satélite condicionales en `icons` (igual que en `'icons'`, pero sin `text`), que
se superponen en la esquina.

```js
{
    property: 'Estado', caption: 'Estado', type: 'status', sortable: false,
    icon: function (item) { return loc.status(item).icon; },
    color: function (item) { return loc.status(item).color; },
    tooltip: function (item) { return loc.status(item).label; },
    icons: [
        { icon: 'lock', show: function (item) { return item.IsPrivate; }, tooltip: 'Privado' },
    ],
}
```

### Íconos

Un ícono es Material Design (`'lock'`, `'edit'`) salvo que empiece con `'fas '`
o `'fa '`, en cuyo caso se toma como clase de Font Awesome tal cual
(`'fas fa-history'`). No hay que declarar de qué set es.

## Acciones

Cada acción es un objeto:

| Clave | Descripción |
|---|---|
| `icon` | Ícono. Fijo o `(item)`. |
| `caption` | Texto del tooltip. Fijo o `(item)`. |
| `onClick` | `(grid, itemOrItems)`. Recibe la grilla como primer parámetro. |
| `isEnabled` | `(item) => bool`; muestra u oculta la acción para ese ítem. |
| `multiSelect` | `true` si además puede operar sobre una selección de varios ítems. |
| `iconStyle` | Estilo del ícono. Fijo o `(item)`. |
| `badge` | Rótulo corto superpuesto en la esquina del botón (por ejemplo, un id). Fijo o `(item)`. |

Las de `multiSelect: true` son las que se ofrecen al activar la selección
múltiple; las demás solo aparecen en la fila. Una acción puede funcionar en
ambos casos (típicamente, eliminar). Cuando `onClick` recibe una selección
múltiple, `itemOrItems` es un array.

Las acciones que agregan `canEdit`/`canDelete` van **al final**, después de las
personalizadas.

Si no queda ninguna acción, la columna no se muestra.

### `grid.clearSelection()`

`onClick` recibe la grilla justamente para poder cerrar la selección múltiple
cuando la operación se completa:

```js
{
    icon: 'archive', caption: 'Archivar', multiSelect: true,
    onClick: function (grid, itemOrItems) {
        if (Array.isArray(itemOrItems)) {
            loc.startBulkArchive(itemOrItems, function () { grid.clearSelection(); });
        } else {
            loc.onArchive(itemOrItems);
        }
    },
}
```

## Jerarquías

Con `hasChildren`, la grilla busca los hijos de cada ítem en su propiedad
`Items`, los muestra indentados debajo del padre y le agrega a este un ícono
para expandir o colapsar. Se suma un botón para expandir o colapsar todo.

Los nombres `Items` (hijos) e `Id` (identidad del ítem, para recordar cuáles
están expandidos) son fijos, no configurables.

Buscar y ordenar respetan la jerarquía: los hijos nunca pierden su relación con
el padre. Si un hijo coincide con la búsqueda, se muestran también todos sus
ancestros; y el ordenamiento se aplica dentro de cada nivel.

## Edición en pestaña nueva

Con `editNewTab`, la edición de un ítem se abre en una pestaña propia en vez de
reemplazar el listado. La URL de destino es el `href` de la **columna
descriptiva**, que debe declararlo; si falta, la grilla lanza un error.

La pestaña recibe un nombre estable, `mpgrid_<hash>_<Id>`, donde `<hash>` se
deriva de la URL de la pantalla que contiene la grilla y `<Id>` es el de la
fila. Abrir varias veces el mismo ítem reutiliza su pestaña, y ítems de
pantallas distintas no comparten pestaña aunque tengan el mismo `Id`.

Alcanza a:

- El link de la columna descriptiva (se le agrega `target` con ese nombre, por lo
  que conserva el comportamiento nativo del navegador, como Ctrl+clic).
- La acción de `canEdit`, que abre la pestaña en lugar de emitir `itemEdit`.
- Cualquier otro punto de entrada que la pantalla quiera dirigir a la edición,
  mediante `grid.openEditTab(item)` (por ejemplo, en `rowClick`, en acciones
  personalizadas o tras dar de alta un ítem). Devuelve la ventana, o `null` si el
  navegador bloqueó la apertura:

```js
rowClick: function (grid, item) { grid.openEditTab(item); }
```

```html
<mp-grid :items="works" :columns="gridColumns" :rowClick="onRowClick" editNewTab />
```

## Selección múltiple

`multiSelect` tiene tres estados: `'no'`, `'yes'` (siempre activa) y
`'optional'` (aparece un botón para activarla, y ESC la cancela). Al activarla
se muestran los checkboxes y, arriba, las acciones con `multiSelect: true`.

Mientras está activa, los links de las celdas y `rowClick` quedan inhibidos,
para no navegar cuando se quiere seleccionar.

## Anchos

La tabla mide la suma de sus columnas: no se estira ni reparte espacio sobrante.

- Columna descriptiva: `captionWidth` (400px).
- Columnas con `size`: 80/130/180/240/400px (`1` a `5`).
- Columnas con `width`: ese ancho en píxeles, por encima de `size`.
- Columnas sin `size`: se ajustan al largo del título y, en las de íconos, a la
  cantidad de íconos declarados. Por eso las de conteos, códigos o booleanos
  quedan angostas sin configurar nada.
- Columna de acciones: según la cantidad de acciones.

Si una columna necesita más lugar del que le toca por su título (un texto largo,
contenido HTML), se le declara un `size`.

## Paginación

La grilla pagina de a 10 filas por defecto (`pageSize`); con `pageSize="null"` se
desactiva. La barra de paginación tiene tres zonas: el rango visible ("1 a 10 de
151") centrado entre los botones "← Anterior" y "Siguiente →" (esa zona central
ocupa el 50% del ancho de la grilla y siempre está centrada, aunque los botones
se oculten por no haber más de una página), y a la derecha un selector
"Mostrar:" para cambiar el tamaño de página. Las opciones se configuran con
`pageSizeOptions` (por defecto `[10, 50, 100]`; el valor de `pageSize` se
incluye aunque no figure en la lista), más una opción fija "Todo" que muestra
la lista completa sin paginar.

La barra entera se oculta si el propio `pageSize` es `null` (la grilla no pagina
en absoluto), o si ni siquiera el menor tamaño ofrecido llega a partir la lista.
Si en cambio el usuario eligió "Todo" desde el selector, la barra se mantiene
visible, para poder volver a paginar.

En jerarquías, la paginación es por nodos raíz: cada página trae esa cantidad de
ítems de primer nivel con todos sus descendientes.

El buscador filtra sobre **todos** los ítems, no solo los de la página actual,
así que encuentra cualquier elemento aunque no esté a la vista.

## Búsqueda

Por defecto el buscador filtra por **todas las columnas declaradas**, no solo
por la descriptiva (`caption`): concatena el texto que cada columna muestra
para ese ítem y busca ahí. Con `onlySearchDescriptions`, se restringe a la
columna descriptiva.

Al concatenarse todos los campos en un solo texto, una búsqueda de varias
palabras las encuentra repartidas entre columnas distintas: `juan gmail`
encuentra un ítem con `Caption: 'Juan Pérez'` y `Email:
'juan.perez@gmail.com'`, aunque ninguna de las dos palabras esté sola en una
misma columna.

Qué texto aporta cada columna depende de su `type`:

| `type` | Texto usado |
|---|---|
| `'text'` (default) | El de `value(item)` si está declarada, o el valor crudo de `property`. |
| `'switch'` | `'Sí'` o `'No'`, según el valor de `property`. |
| `'icons'` | El `text` de cada ícono visible (los `show` en `false` se excluyen); los íconos sin `text` no aportan nada buscable. |
| `'status'` | El `tooltip` del ícono principal. Los íconos satélite no se consideran. |

La comparación ignora acentos y mayúsculas. Cada palabra que se escribe debe
ser **prefijo de alguna palabra** del texto: `edu` encuentra "Nivel educativo"
pero no "Medusa". Con varias palabras, cada una se evalúa por separado (`edu
niv` encuentra "Nivel educativo"), no como un bloque.

Cualquier símbolo (`>`, `-`, `/`, paréntesis, etc.) separa palabras igual que un
espacio, sin descartar letras: `>Rosario` o `San Martín (Cba.)` matchean por
`ros` y por `cba` respectivamente.

En jerarquías, si un hijo coincide se muestran también todos sus ancestros.

## Lista vacía

La grilla ya muestra un mensaje cuando no hay elementos (`emptyMessage`), y
aclara sola el caso de que el vacío lo haya producido la búsqueda.

Por eso **no** hay que envolverla en un `v-if="list.length > 0"`: eso hace
desaparecer también el buscador y el mensaje, y la pantalla queda en blanco,
como si algo se hubiera roto.

```html
<mp-grid :items="works" :columns="gridColumns"
         :emptyMessage="'No hay cartografías para este período.'" />
```

## Persistencia

Con `settingsKey`, la grilla recuerda entre sesiones la columna y el sentido de
orden, en `window.Db` (`{settingsKey}Sort` y `{settingsKey}SortOrder`). La clave
debe ser distinta por grilla:

    :settingsKey="'works-' + filter + '-I'"
