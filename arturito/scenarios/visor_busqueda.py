"""Buscador general del visor, sin cuenta. Requiere un sitio con datos.

El lugar buscado se elige en arturito.ini: [poblaciones] place.
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

sc = Scenario(
    id="visor_busqueda",
    goal="Una persona sin cuenta busca un lugar por su nombre desde el panel «Buscar».",
)
place = sc.config.extra["place"]

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.open_search()
    visitor.type_search("buscador.texto", place)
    visitor.expect_text("buscador.panel", place)
    visitor.snap(
        "resultados",
        focus="both",
        expect=["El panel muestra resultados que corresponden a lo escrito"],
        appraise=["¿Se distingue qué resultados son lugares y cuáles indicadores?"],
    )

sc.finish()
