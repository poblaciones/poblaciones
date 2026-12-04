"""Elegir una zona desde «Filtrar», sin cuenta, y sumar una segunda con la selección múltiple.

Requiere un sitio con la delimitación «Municipios» dentro del grupo «Límites políticos».
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

GROUP = "Límites políticos"
DELIMITATION = "Municipios"
FIRST_SEARCH = "Comodoro"
FIRST_ZONE = "Comodoro Rivadavia"
SECOND_SEARCH = "Rada"
SECOND_ZONE = "Rada Tilly"

sc = Scenario(
    id="visor_zona_por_filtro",
    goal=(
        "Una persona sin cuenta quiere ver los datos de su municipio: abre «Filtrar», entra a los municipios, "
        "busca el suyo por el nombre, lo elige y después suma el municipio vecino para ver ambos juntos."
    ),
)

with sc.as_anonymous() as visitor:
    visitor.open_viewer()

    with visitor.task("Ubicar la delimitación en «Filtrar»"):
        visitor.open_filter()
        visitor.expect_filter_group(GROUP)
    visitor.snap(
        "grupos_de_delimitaciones",
        focus="both",
        expect=["El panel lista las delimitaciones agrupadas, con el grupo «%s» entre ellas" % GROUP],
        appraise=[
            "Para quien busca su municipio, ¿es evidente en qué grupo está y qué hace cada encabezado?",
            "¿La cantidad que acompaña a cada grupo orienta sobre lo que se va a encontrar adentro?",
        ],
    )

    with visitor.task("Elegir el primer municipio"):
        visitor.enter_delimitation(DELIMITATION)
        visitor.type_search("selector.texto", FIRST_SEARCH)
        visitor.choose_zone(FIRST_ZONE)
    habitants_of_one_zone = visitor.inhabitants()
    visitor.expect_that(
        "El resumen informa habitantes para la zona elegida",
        habitants_of_one_zone > 0,
        "Se leyó %s." % habitants_of_one_zone,
    )
    visitor.expect_zone_count(1)
    visitor.snap(
        "una_zona",
        focus="both",
        expect=["El resumen nombra la zona elegida y muestra sus habitantes"],
        must_not=["El panel «Filtrar» sigue tapando el mapa tras elegir la zona"],
        appraise=[
            "¿Se entiende que la zona elegida es ahora el recorte de todo lo que se consulte?",
            "¿Queda claro cómo quitar la zona o cambiarla por otra?",
        ],
    )

    with visitor.task("Sumar un segundo municipio"):
        visitor.add_zone(DELIMITATION, SECOND_SEARCH, SECOND_ZONE)
    visitor.expect_zone_count(2)
    habitants_of_two_zones = visitor.inhabitants()
    visitor.expect_that(
        "Con dos zonas los habitantes superan a los de una sola",
        habitants_of_two_zones > habitants_of_one_zone,
        "Con una zona: %s; con dos: %s." % (habitants_of_one_zone, habitants_of_two_zones),
    )
    visitor.snap(
        "dos_zonas",
        focus="both",
        expect=["El resumen lista las dos zonas, cada una con su propio botón para quitarla"],
        appraise=["¿Se entiende que las cifras corresponden a las dos zonas sumadas y no a la última elegida?"],
    )

    with visitor.task("Quitar el segundo municipio"):
        visitor.remove_zone(SECOND_ZONE)
    visitor.expect_zone_count(1)
    visitor.expect_that(
        "Al quitar la segunda zona vuelven los habitantes de la primera",
        visitor.inhabitants() == habitants_of_one_zone,
        "Se esperaba %s." % habitants_of_one_zone,
    )

sc.finish()
