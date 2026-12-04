"""Las tres medidas de la tabla de un indicador son coherentes entre sí, sin cuenta.

Cantidad es el numerador, Incidencia el cociente en porcentaje y Total la base de cálculo dividida por la escala de
normalización del indicador: 100 en los porcentajes (frontend/src/map/classes/Summary.js, caso «T»), de modo que la
prueba acepta la base tal cual o dividida por 100. El indicador se elige en arturito.ini: [poblaciones] indicator.
"""

from adaptador import Scenario
from adaptador.consulta import decimal_of, number_of

TAGS = ["visor", "datos"]

DELIMITATION = "Provincias"
ZONE_SEARCH = "Misiones"
ZONE = "Misiones"
INDICATOR_CATEGORY = "Población"
COUNT_METRIC = "Cantidad"
BASE_METRIC = "Total"
INCIDENCE_METRIC = "Incidencia"
BASE_SCALES = (1, 100)
# El visor escribe la incidencia con un decimal («7.6»): esa mitad de décimo de error pesa más cuanto menor es la incidencia.
INCIDENCE_ROUNDING = 0.05
RELATIVE_TOLERANCE = 0.02

sc = Scenario(
    id="visor_medidas_coherentes",
    goal=(
        "Una persona sin cuenta lee un indicador en una provincia y pasa de la cantidad al total y a la incidencia: "
        "los tres números tienen que decir lo mismo."
    ),
)
indicator = sc.config.extra["indicator"]

with sc.as_anonymous() as visitor:
    visitor.open_viewer()
    visitor.select_zone(DELIMITATION, ZONE_SEARCH, ZONE)
    visitor.add_indicator(INDICATOR_CATEGORY, indicator.split()[0], indicator)

    with visitor.task("Recorrer las tres medidas"):
        count = number_of(visitor.metric_value(indicator, COUNT_METRIC))
        visitor.snap(
            "medida_cantidad",
            focus="both",
            expect=["La tabla muestra cantidades enteras por categoría y para el total"],
            appraise=["¿Se entiende qué se está contando (personas, hogares) sin salir de la tabla?"],
        )
        shown_base = number_of(visitor.metric_value(indicator, BASE_METRIC))
        visitor.snap(
            "medida_total",
            focus="both",
            expect=["La tabla muestra la base de cálculo del indicador"],
            watch=["¿El valor de «Total» corresponde a la base de cálculo de la incidencia, sin una escala distinta?"],
            appraise=["¿Se distingue esta medida de la anterior, o la persona puede confundir «Cantidad» con «Total»?"],
        )
        incidence = decimal_of(visitor.metric_value(indicator, INCIDENCE_METRIC))
        visitor.snap(
            "medida_incidencia",
            focus="both",
            expect=["La tabla muestra porcentajes"],
            appraise=["¿Queda claro sobre qué base está calculado el porcentaje?"],
        )

    visitor.expect_that(
        "Las tres medidas tienen valores positivos",
        count > 0 and shown_base > 0 and incidence > 0,
        "Cantidad: %s; total: %s; incidencia: %s." % (count, shown_base, incidence),
    )
    implied_base = 100.0 * count / incidence
    tolerance = RELATIVE_TOLERANCE + INCIDENCE_ROUNDING / incidence
    matching_scales = [scale for scale in BASE_SCALES if abs(implied_base / (shown_base * scale) - 1) <= tolerance]
    visitor.expect_that(
        "La incidencia es la cantidad sobre la base que muestra «Total» (con escala 1 o 100)",
        len(matching_scales) > 0,
        "Cantidad %s e incidencia %s implican una base de %.0f; «Total» muestra %s." % (count, incidence, implied_base, shown_base),
    )

sc.finish()
