"""La dirección del visor reproduce la vista: quien recibe el enlace ve lo mismo, sin cuenta.

El indicador se elige en arturito.ini: [poblaciones] indicator.
"""

from adaptador import Scenario

TAGS = ["visor", "datos"]

DELIMITATION = "Provincias"
ZONE_SEARCH = "Misiones"
ZONE = "Misiones"
INDICATOR_CATEGORY = "Población"
COUNT_METRIC = "Cantidad"

sc = Scenario(
    id="visor_enlace_reproduce_la_vista",
    goal=(
        "Una persona sin cuenta arma una vista con una provincia y un indicador y copia la dirección; otra persona, "
        "que abre esa dirección en su propio navegador, tiene que ver la misma zona, el mismo indicador y las mismas cifras."
    ),
)
indicator = sc.config.extra["indicator"]

with sc.as_anonymous() as sender:
    sender.open_viewer()
    sender.select_zone(DELIMITATION, ZONE_SEARCH, ZONE)
    sender.add_indicator(INDICATOR_CATEGORY, indicator.split()[0], indicator)
    sender.set_metric(indicator, COUNT_METRIC)
    sent_habitants = sender.inhabitants()
    sent_total = sender.total_text(indicator)
    address = sender.view_address_with_indicators()
    sender.snap(
        "vista_armada",
        focus="both",
        expect=["El resumen muestra la zona y el indicador elegidos"],
        appraise=["¿La persona que arma la vista tiene a mano una forma evidente de compartirla?"],
        echo=[address],
    )

with sc.as_anonymous() as receiver:
    with receiver.task("Abrir la dirección recibida"):
        receiver.open_view(address)
    receiver.expect_zone(ZONE)
    receiver.expect_indicator_panel(indicator)
    receiver.expect_that(
        "La persona que recibe el enlace ve los mismos habitantes",
        receiver.inhabitants() == sent_habitants,
        "Quien envió: %s." % sent_habitants,
    )
    receiver.set_metric(indicator, COUNT_METRIC)
    receiver.expect_that(
        "La persona que recibe el enlace ve el mismo total del indicador",
        receiver.total_text(indicator) == sent_total,
        "Quien envió: %s." % sent_total,
    )
    receiver.snap(
        "vista_recibida",
        focus="both",
        expect=["La vista recibida muestra la misma zona y el mismo indicador que la armada"],
        must_not=["La vista recibida está vacía, como si la dirección no tuviera estado"],
        appraise=["Para quien recibe el enlace, ¿se entiende de inmediato qué está mirando y cómo cambiarlo?"],
    )

sc.finish()
