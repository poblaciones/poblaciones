# Arturito en Poblaciones

Arturito maneja un navegador desde afuera: no necesita las fuentes de la aplicación ni una compilación especial.
El núcleo se instala una sola vez desde su propia carpeta (`instalar.bat` de `arturito.zip`); aquí está solo lo
propio de Poblaciones.

```
adaptador/     rutas, verbos del visor y del ingreso, puente que se inyecta en la página
scenarios/     escenarios
app_patches/   cambios que el adaptador necesita en la aplicación
tests/         pruebas del adaptador
out/           resultados de cada corrida (se crea al correr; no se versiona)
```

## Preparación

1. Copiar `arturito.ini.example` como `arturito.ini` y completar `base_url` y `allowed_hosts`.
2. El sitio debe tener compilado un frontend con los identificadores de `app_patches/TESTIDS.md`.

## Uso

- `run.bat`: escenarios del visor, como computadora.
- `runMobile.bat`: los mismos, como celular.
- Un escenario solo: `python -m arturito run scenarios\panel_ingreso.py`.

| Escenario | Cuenta | Qué necesita |
|---|---|---|
| `visor_recorrido_inicial` | no | visor en marcha |
| `visor_catalogo` | no | sitio con datos |
| `visor_busqueda` | no | sitio con datos |
| `panel_ingreso` | `editor` | instalación de prueba y una cuenta de dominio reservado |

Los escenarios del visor solo leen. Arturito no ingresa con cuentas que no sean de un dominio reservado
(`@example.org`, `.test`).

## Pruebas del adaptador

```
python -m pytest tests
```
