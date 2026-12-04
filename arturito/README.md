# Arturito en Poblaciones

Arturito maneja un navegador desde afuera: no necesita las fuentes de la aplicación ni una compilación especial.
El núcleo se instala una sola vez desde su propia carpeta (`instalar.bat` de `arturito.zip`); aquí está solo lo
propio de Poblaciones.

```
adaptador/     rutas, verbos del visor, del ingreso y del panel de carga, puente que se inyecta en la página
scenarios/     escenarios
datasets/      planillas de ejemplo que cargan los escenarios del panel
app_patches/   cambios que el adaptador necesita en la aplicación
tests/         pruebas del adaptador
out/           resultados de cada corrida (se crea al correr; no se versiona)
```

Los verbos del adaptador están repartidos por tema:

| Módulo | Verbos |
|---|---|
| `adaptador/session.py` | Visor (abrir, Explorar, Filtrar, buscador, mapa) e ingreso |
| `adaptador/consulta.py` | Zonas (elegir, sumar, quitar), indicadores, tabla (categorías, medidas, ediciones) y enlaces de la vista |
| `adaptador/carga.py` | Lista de cartografías, alta, dataset, importación, georreferenciación, publicación y eliminación |
| `adaptador/flujos.py` | Recorridos del panel que varios escenarios comparten |

## Preparación

1. Copiar `arturito.ini.example` como `arturito.ini` y completar `base_url` y `allowed_hosts`.
2. El sitio debe tener compilado un frontend con los identificadores de `app_patches/TESTIDS.md`.
3. Para los escenarios `panel_*`, una cuenta de prueba (ver abajo) y una instalación de prueba: crean y eliminan datos.

### Cuenta de prueba

Poblaciones no marca cuentas de prueba: la única garantía es el correo, y Arturito se niega a ingresar con uno que no
sea de prueba. Lo es el de un dominio reservado (`@example.org`, `.test`) y también una dirección `arturito.…` del
dominio del propio sitio (con `base_url` en `next.poblaciones.org`, `arturito.editor@poblaciones.org`), que quien
administra el sitio controla; cualquier otra se rechaza con un mensaje. La cuenta se da de alta una sola vez en
Administración > Usuarios (si el correo no recibe mensajes, no se registra por «Crear una cuenta»), con estos datos:

| Dato | Valor del `arturito.ini` entregado |
|---|---|
| Correo | `arturito.editor@poblaciones.org` |
| Contraseña | `Editor-Prueba-2026` (mínimo de seis caracteres; no puede contener «:») |
| Estado | activa |
| Alias en `[accounts]` | `editor` |

Si el alta usa otra contraseña, se cambia en `[accounts]`. La contraseña vive solo en `arturito.ini`, que no se versiona.
La cuenta debe ser de uso exclusivo de las pruebas: los escenarios de carga eliminan las cartografías que tengan el título
de la prueba.

## Uso

- `run.bat`: escenarios del visor, como computadora.
- `runMobile.bat`: los mismos, como celular.
- Un escenario solo: `python -m arturito run scenarios\panel_ingreso.py`.

## Escenarios

Los de consulta solo leen y no necesitan cuenta. Los de carga escriben, y limpian lo que crean: empiezan eliminando una
cartografía del mismo título que haya quedado de una corrida interrumpida y terminan eliminando la que crearon.

| Escenario | Cuenta | Qué ejercita | Qué necesita |
|---|---|---|---|
| `visor_recorrido_inicial` | no | Los tres botones de la barra lateral, acercamiento y mapa base | visor en marcha |
| `visor_catalogo` | no | Recorrer las categorías de Explorar y encontrar un indicador por parte de su nombre | sitio con datos |
| `visor_busqueda` | no | Buscar un lugar por su nombre en el buscador general | sitio con datos |
| `visor_zona_por_filtro` | no | «Filtrar»: grupos de delimitaciones, entrar a «Municipios», buscar y elegir una zona, sumar una segunda con la selección múltiple, quitarla; los habitantes de una y de dos zonas | municipios de Chubut |
| `visor_indicador_categorias_y_ediciones` | no | Agregar un indicador en una provincia, leer su tabla (las categorías suman el total) y recorrer todas sus ediciones | indicador de `[poblaciones] indicator`, con dos o más ediciones, en la categoría «Población»; el nombre puede llevar una sigla entre paréntesis |
| `visor_medidas_coherentes` | no | Pasar entre «Cantidad», «Total» e «Incidencia»: la incidencia coincide con cantidad sobre la base que muestra «Total» (el visor la muestra dividida por la escala de normalización, 100 en los porcentajes) | ídem |
| `visor_indicadores_y_ubicaciones` | no | Tres indicadores en una zona (dos del censo y las escuelas); ocultar y restituir una categoría de las ubicaciones; quitar un indicador; agregar indicadores no cambia la zona | Hacinamiento, Cobertura de salud y Escuelas primarias de educación común |
| `visor_enlace_reproduce_la_vista` | no | Una segunda sesión abre la dirección de la primera y ve la misma zona, indicador y totales | ídem |
| `panel_ingreso` | `editor` | Ingreso en dos pasos | instalación de prueba y la cuenta |
| `panel_cartografia_importa_y_georreferencia` | `editor` | Alta de cartografía y dataset, importación de una planilla, georreferenciación por latitud y longitud; repetida con una planilla con dos filas sin coordenadas (filas omitidas) | instalación de prueba y la cuenta |
| `panel_publicacion_y_mapa_publico` | `editor` | Publicar, revisar los niveles de «Compartir», abrir el mapa publicado, agregar su indicador desde «Explorar» y contar las filas; qué ve quien abre el enlace sin cuenta (observacional) | instalación de prueba y la cuenta |

Las planillas están en `datasets/poblaciones/`: `espacios_comunitarios.csv` (14 filas) y `espacios_sin_coordenadas.csv`
(las mismas, con las filas 5 y 9 sin latitud ni longitud).

### Qué comprueban y qué dejan a la apreciación

Las cifras se comprueban por relaciones y no por valores del sitio, que cambian con las ediciones: las categorías
suman el total, la incidencia es cantidad sobre base, dos zonas suman más habitantes que una, quitar una zona
devuelve el valor anterior, una segunda sesión ve lo mismo que la primera. Lo que no tiene una respuesta exacta
(si una categoría oculta se distingue, si el aviso de filas omitidas se confunde con un error) va en `watch` y `appraise`
de cada captura.

### Reglas para escribir verbos y escenarios

- Un selector se deriva del repositorio del frontend, nunca de la memoria de cómo suele ser una biblioteca. Las solapas con ruta (`md-sync-route`) son `<a class="md-button">`; las opciones de un desplegable, `li.md-menu-item`; el menú se monta en el cuerpo de la página. Los selectores compartidos están en constantes al comienzo de `consulta.py` y `carga.py`.
- Después de una acción se espera antes de leer o contar; un `count()` inmediato sobre algo que se dibuja con demora da cero.
- Los verbos dejan el estado pedido, no repiten la acción: si el campo ya muestra la opción (el sitio propone Latitud y Longitud), `choose_in_list` no abre la lista.
- Las cifras se leen con las reglas del visor: enteros sin punto de miles hasta cuatro cifras, porcentajes con un decimal y punto. `decimal_of` las implementa.
- Las zonas homónimas se distinguen entrando primero a la delimitación (`add_zone`).
- Las maquetas de las pruebas modelan el DOM real (tags, clases, demoras); una maqueta más prolija que el sitio no prueba nada.
- Los datos de prueba georreferenciados (`espacios_comunitarios.csv`) usan puntos en tierra, comprobados contra puntos reales del municipio.

- Una edición puede tener menos categorías que otra en la misma zona (en Misiones, «Necesidades básicas insatisfechas» 2001 tiene una): con una sola categoría el visor no agrega «Total» y esa categoría es el total. Los escenarios no exigen un mínimo de categorías.

### Supuestos sin probar contra el sitio

- Los selectores del visor y del panel se derivaron del código del frontend y del HTML del panel «Filtrar»; el panel
  de carga no tiene `data-testid`. Si un escenario falla por un selector, se corrige en `consulta.py` o `carga.py`, una sola vez.
- En el visor, la suma de las filas de la tabla en la medida «Cantidad» iguala el renglón «Total» (comprobado en las
  tablas capturadas de «Cobertura de salud»).
- «Filas omitidas» cuenta las filas sin coordenadas utilizables.
- La cartografía recién publicada puede ser visible o no para quien no tiene cuenta: esa parte del escenario
  `panel_publicacion_y_mapa_publico` solo registra lo que se ve.

## Pruebas del adaptador

```
python -m pytest tests
```

Cubren lo que no depende del sitio: la lectura de números y de los mensajes de georreferenciación, las comprobaciones de
la tabla, la integridad de las planillas de ejemplo y que cada escenario llame solo verbos que existen y lleve por `id`
el nombre de su archivo. No reemplazan correr los escenarios.
