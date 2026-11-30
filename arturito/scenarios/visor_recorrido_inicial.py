"""Recorrido del visor sin cuenta: barra lateral, paneles, acercamiento y mapa base."""

from adaptador import Scenario

TAGS = ["visor", "humo"]

sc = Scenario(
    id="visor_recorrido_inicial",
    goal="Una persona sin cuenta abre el visor, recorre los tres botones de la barra lateral y maneja el mapa.",
)

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.snap(
        "mapa_inicial",
        focus="both",
        expect=["Se ve el mapa con la barra lateral y los controles, sin paneles abiertos ni mensajes de error"],
        appraise=["¿Se entiende por dónde empezar sin haber usado antes el sitio?"],
    )

    visitor.open_explorer()
    visitor.snap("panel_explorar", focus="both", expect=["El panel «Explorar» muestra categorías de indicadores"])
    visitor.close_selector()

    visitor.open_filter()
    visitor.snap("panel_filtrar", focus="both", expect=["El panel «Filtrar» muestra delimitaciones"])
    visitor.close_selector()

    visitor.open_search()
    visitor.snap("panel_buscar", focus="both", expect=["El panel «Buscar» ofrece un campo para escribir"])
    visitor.close_search()

    starting_zoom = visitor.map_zoom()
    visitor.zoom_in()
    visitor.expect_map_zoom(starting_zoom + 1)
    visitor.zoom_out()
    visitor.expect_map_zoom(starting_zoom)

    visitor.switch_to_satellite()
    visitor.snap("mapa_satelital", focus="both", expect=["El mapa base pasa a la vista satelital"])

sc.finish()
