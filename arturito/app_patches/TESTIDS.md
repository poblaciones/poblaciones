# Identificadores agregados al frontend

Son atributos `data-testid`, sin efecto en la apariencia ni en el comportamiento.

| Identificador | Archivo (en `frontend/src`) |
|---|---|
| `barra.explorar`, `barra.filtrar`, `barra.buscar` | `map/components/widgets/sideToolbar/sideButtons.vue` |
| `selector.panel`, `selector.cerrar`, `selector.texto`, `selector.categoria`, `selector.delimitaciones`, `selector.indicador` | `map/components/widgets/sideToolbar/indicatorSelector.vue` |
| `buscador.panel`, `buscador.cerrar`, `buscador.texto` | `map/components/widgets/sideToolbar/searchPanel.vue` |
| `ingreso.correo`, `ingreso.contrasena`, `ingreso.siguiente` | `credentials/views/Login.vue` |

`selector.*` aparece en los paneles «Explorar» y «Filtrar», que comparten componente.
