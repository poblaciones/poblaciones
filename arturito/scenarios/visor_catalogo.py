"""Búsqueda de un indicador en el panel «Explorar», sin cuenta. Requiere un sitio con datos.

El indicador se elige en arturito.ini: [poblaciones] indicator.
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

sc = Scenario(
    id="visor_catalogo",
    goal="Una persona sin cuenta recorre las categorías y encuentra un indicador escribiendo parte de su nombre.",
)
indicator = sc.config.extra["indicator"]

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.open_explorer()
    categories = visitor.category_names()
    if len(categories) > 0:
        visitor.enter_category(categories[0])
        visitor.snap(
            "primera_categoria",
            focus="both",
            expect=["La categoría elegida muestra su contenido y la ruta recorrida"],
            appraise=["¿Se entiende cómo volver a la lista de categorías?"],
        )
    visitor.type_search("selector.texto", indicator)
    visitor.expect_text("selector.indicador", indicator)
    visitor.snap("indicador_encontrado", focus="both", expect=["La lista muestra el indicador buscado"])

sc.finish()
