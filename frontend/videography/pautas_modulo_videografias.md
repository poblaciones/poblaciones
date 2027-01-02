# Pautas de las videografías (Poblaciones)

Una videografía es un guion JSON que `services` compone con los datos de un lugar y que el navegador dibuja: no hay archivos de video.

## 1. Dónde está cada cosa

| Qué | Dónde |
|---|---|
| Composición del guion | `services/src/services/content/videographies/`: `Composer`, `Strategies` (qué contar), `Visuals` (cómo se ve), `PublishedPlaces` (datos y geometrías) |
| Guardado y regeneración | `VideographyStore`, `Regeneration` |
| Definiciones | tablas `content_videography_*` y `content_place_level_videography*`; carga inicial desde `videographies/definitions/*.json` |
| Consultas | `services/src/db/content/Videography*Model.php` |
| Reproductor (Preact) | `frontend/videography/sintesis/`, compilado a `frontend/static/videography/` |
| Carga en el sitio | `frontend/src/content/classes/videography.js` |
| Administración | `frontend/src/studio/views/Videographies/` |
| Voz | `VoiceLibrary` recibe las piezas; se graban fuera del sitio |

## 2. Definiciones

Los JSON de `definitions` se importan una sola vez. La importación posterior solo agrega redacciones como propuestas. Por eso un tipo de lugar o un tema nuevo en un JSON no llega a una instalación ya cargada: lleva además una migración SQL (ejemplo: `content_videografias_pais_y_regiones.sql`).

## 3. Guardado

El guion se compone la primera vez que se pide y queda en `content_place_videography`. Un cambio en la composición no se ve en lo ya guardado hasta regenerar. En la base de prueba alcanza con vaciar esa tabla.

## 4. Rendimiento

El país y las provincias son los casos pesados, y la base sintética no lo muestra: conviene contar las lecturas, no medir el tiempo local.

- `Contorno()` para dibujar las partes de un lugar; `Puntos()` solo en escenas de establecimientos. `Geometria()` trae además los vecinos, que obliga a cargar todos los pares.
- La primera composición de un lugar puede pasar los 60 s de PHP; `GetPlaceVideographies` amplía el límite y cada tema queda guardado al componerse.
- Al optimizar, comparar el `Hash` de cada guion antes y después: tiene que ser el mismo.

## 5. Reproductor

    npm run construir      (desde frontend/videography)

`npm run upload` no lo compila. Al recompilar se sube `PLAYER_VERSION` en `videography.js` (si no, el navegador usa el anterior) y los compilados van en la entrega.

Opciones que recibe del sitio: `repetir`, `alCambiarLaMarcha` (empezó o se detuvo) y `alAvanzar`. `controls.sonar` activa el sonido. El montaje espera a las tipografías: si mientras tanto se desmonta, se descarta; de otro modo quedaría sonando sin pantalla.

## 6. Voz

Las piezas se graban en la computadora del investigador, en la carpeta de Drive `producciones/software/sintesis_audiovisuales/voz`: `python sincronizar.py` trae del sitio las frases nuevas y `generar_voz.bat` graba y sube. La dirección y la clave van en las variables `POBLACIONES_SITIO` y `POBLACIONES_API_KEY`, nunca en la carpeta ni en el chat.

`catalogo.json` lo comparten el generador y `sincronizar.py`. `oraciones` y `sintesis` nombran las piezas por su posición en `piezas`: quien lo reescriba conserva todas las claves y renumera.

## 7. Pruebas

    vendor/bin/phpunit src/tests/content      (desde services/)
    npm run test:content && npm run test:studio      (desde frontend/)
