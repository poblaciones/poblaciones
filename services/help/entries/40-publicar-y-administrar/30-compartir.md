---
title: Compartir, permisos y visibilidad
summary: Quién puede ver, editar o administrar la cartografía.
keywords: compartir, permisos, administrar, editar, ver, público, enlace, privado, visibilidad
goto: cartographies
code: frontend/src/backoffice/views/Permissions/
updated: 2026-12-23
---
El botón **Compartir**, arriba a la derecha, configura los permisos y la visibilidad de la cartografía publicada.

::: image icono-compartir.png
summary: Ícono Compartir
captured: 2026-12-18
size: 300
:::

Son dos decisiones distintas: los **permisos** definen quién puede trabajar sobre la cartografía, y el **acceso**, quién puede ver el mapa publicado.

| Situación | Cómo resolverla |
| --- | --- |
| Un colega va a cargar datos | Agregarlo con **Puede editar** |
| Quien financia quiere revisar antes de la difusión | Acceso **Privado** y agregarlo con **Puede ver** |
| Un equipo quiere difundir el mapa sin que figure en el sitio | Acceso **Enlace** |
| El mapa es para cualquier persona | Acceso **Público** |

## Permisos

Quien crea una cartografía es su administrador. Para dar permisos a otra persona se indica su correo electrónico y el nivel:

- **Puede administrar**: todas las acciones, incluso agregar y quitar permisos.
- **Puede editar**: leer y modificar los metadatos y agregar y quitar datasets.
- **Puede ver**: acceder a las pantallas administrativas sin modificar nada.

::: image cuadro-para-anadir-personas.png
summary: Cuadro para añadir personas
captured: 2026-12-18
size: 480
:::

## Acceso

- **Público**: cualquier persona puede consultarla.
- **Enlace**: no requiere identificarse, pero usa una dirección más larga que la pública.
- **Privado**: solo quienes tienen permisos.

::: image niveles-de-acceso-general.png
summary: Niveles de acceso general
captured: 2026-12-18
size: 400
:::

::: warning
Cambiar la visibilidad tiene efecto inmediato: no requiere volver a publicar la cartografía.
:::
