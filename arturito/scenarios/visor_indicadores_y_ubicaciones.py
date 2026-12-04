"""Sumar varios indicadores a una misma zona, de áreas y de ubicaciones, sin cuenta.

Requiere un sitio con los indicadores del censo «Hacinamiento» y «Cobertura de salud» y con las «Escuelas primarias de
educación común», que tiene las categorías «Estatal» y «Privado» (el sitio público las tiene).
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

DELIMITATION = "Municipios"
ZONE_SEARCH = "Comodoro"
ZONE = "Comodoro Rivadavia"
OVERCROWDING = "Hacinamiento"
HEALTH_COVERAGE = "Cobertura de salud"
SCHOOLS = "Escuelas primarias de educación común"
HIDDEN_CATEGORY = "Privado"

sc = Scenario(
    id="visor_indicadores_y_ubicaciones",
    goal=(
        "Una persona sin cuenta caracteriza un municipio con varios indicadores a la vez: dos del censo y las escuelas "
        "de la zona; oculta las escuelas privadas, las vuelve a mostrar y quita un indicador que ya no necesita."
    ),
)

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.select_zone(DELIMITATION, ZONE_SEARCH, ZONE)
    habitants = visitor.inhabitants()

    with visitor.task("Agregar dos indicadores del censo"):
        visitor.add_indicator("Hábitat", "hacinamiento", OVERCROWDING)
        visitor.add_indicator("Salud", "cobertura", HEALTH_COVERAGE)
    visitor.expect_indicator_count(2)
    visitor.snap(
        "dos_indicadores",
        focus="both",
        expect=["El resumen muestra un panel por indicador, con el nombre de cada uno como título"],
        appraise=[
            "Con dos indicadores abiertos, ¿se distingue a qué indicador pertenece cada tabla?",
            "¿Queda claro cuál se agregó último y dónde quedó?",
        ],
    )

    with visitor.task("Agregar las escuelas, que son ubicaciones"):
        visitor.add_indicator("Educación", "primarias", SCHOOLS)
    visitor.expect_indicator_count(3)
    visitor.expect_that(
        "Agregar indicadores no cambia la zona ni sus habitantes",
        visitor.inhabitants() == habitants,
        "Antes: %s." % habitants,
    )
    total_of_schools = visitor.total_text(SCHOOLS)

    with visitor.task("Ocultar y restituir una categoría de las escuelas"):
        visitor.toggle_category(SCHOOLS, HIDDEN_CATEGORY)
        visitor.snap(
            "categoria_oculta",
            focus="both",
            expect=["La categoría «%s» sigue listada en la tabla de las escuelas" % HIDDEN_CATEGORY],
            watch=["¿La categoría «%s» se ve distinta de las que siguen visibles?" % HIDDEN_CATEGORY],
            appraise=["¿Se entiende que esa categoría quedó oculta en el mapa y cómo volver a mostrarla?"],
        )
        visitor.toggle_category(SCHOOLS, HIDDEN_CATEGORY)
    visitor.expect_that(
        "Al restituir la categoría, el total de las escuelas es el de antes",
        visitor.total_text(SCHOOLS) == total_of_schools,
        "Antes: %s." % total_of_schools,
    )
    visitor.expect_indicator_count(3)

    with visitor.task("Quitar un indicador"):
        visitor.remove_indicator(OVERCROWDING)
    visitor.expect_indicator_count(2)
    visitor.expect_indicator_panel(HEALTH_COVERAGE)
    visitor.expect_indicator_panel(SCHOOLS)
    visitor.expect_zone(ZONE)
    visitor.snap(
        "indicador_quitado",
        focus="both",
        expect=["Quedan los paneles de «%s» y de las escuelas; el de «%s» ya no está" % (HEALTH_COVERAGE, OVERCROWDING)],
        appraise=["¿Quitar un indicador resultó tan evidente como agregarlo?"],
    )

sc.finish()
