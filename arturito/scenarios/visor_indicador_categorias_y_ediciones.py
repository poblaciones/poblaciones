"""Leer la tabla de un indicador en una zona y comparar sus ediciones, sin cuenta.

El indicador se elige en arturito.ini: [poblaciones] indicator. Debe ser un indicador por zonas con al menos dos
ediciones en la zona elegida (en el sitio público, «Necesidades básicas insatisfechas» en Misiones). Una edición puede
tener una sola categoría (el visor no agrega «Total» y esa categoría es el total).
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

DELIMITATION = "Provincias"
ZONE_SEARCH = "Misiones"
ZONE = "Misiones"
INDICATOR_CATEGORY = "Población"
COUNT_METRIC = "Cantidad"

sc = Scenario(
    id="visor_indicador_categorias_y_ediciones",
    goal=(
        "Una persona sin cuenta elige una provincia, agrega un indicador y lee su tabla: cuántas personas o "
        "hogares hay en cada categoría, y qué cambia al pasar de una edición a otra."
    ),
)
indicator = sc.config.extra["indicator"]

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.select_zone(DELIMITATION, ZONE_SEARCH, ZONE)

    with visitor.task("Agregar el indicador"):
        visitor.add_indicator(INDICATOR_CATEGORY, indicator.split()[0], indicator)
    visitor.expect_indicator_count(1)
    visitor.set_metric(indicator, COUNT_METRIC)
    visitor.expect_categories_add_up(indicator)
    visitor.snap(
        "tabla_del_indicador",
        focus="both",
        expect=["El resumen muestra la tabla del indicador, con sus categorías y un renglón de total"],
        appraise=[
            "Para quien nunca vio esta tabla, ¿se entiende qué cuenta cada columna y qué es la medida «%s»?" % COUNT_METRIC,
            "¿Se distingue qué es el total y qué son las partes?",
        ],
    )

    editions = visitor.editions(indicator)
    visitor.expect_that(
        "El indicador ofrece al menos dos ediciones para comparar",
        len(editions) >= 2,
        "Ofrece: %s." % ", ".join(editions),
    )

    totals_by_edition = {}
    for edition in editions:
        with visitor.task("Ver la edición %s" % edition):
            visitor.set_edition(indicator, edition)
        visitor.set_metric(indicator, COUNT_METRIC)
        visitor.expect_categories_add_up(indicator)
        totals_by_edition[edition] = visitor.total_text(indicator)

    visitor.snap(
        "ultima_edicion",
        focus="both",
        expect=["La tabla corresponde a la edición elegida en último término y sigue sumando su total"],
        appraise=[
            "¿Se ve cuál es la edición que se está leyendo?",
            "Para quien compara el cambio en el tiempo, ¿alcanza lo que se ofrece o falta algo?",
        ],
        echo=["%s: %s" % (edition, total) for edition, total in totals_by_edition.items()],
    )

sc.finish()
