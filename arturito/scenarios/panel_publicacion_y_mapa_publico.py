"""Quien edita publica una cartografía y comprueba que su indicador aparece en el mapa publicado.

Necesita una instalación de prueba y la cuenta «editor» (ver arturito.ini): crea y elimina cartografías.
La parte sin cuenta es observacional: registra qué ve alguien que abre el enlace, sin exigir un resultado, porque
el acceso inicial de una cartografía nueva es una decisión del sitio.
"""

from adaptador import Scenario
from adaptador.consulta import number_of
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_georeferenced_cartography

TAGS = ["panel", "cuenta", "carga"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
ROWS_IN_FILE = 14
ACCESS_LEVELS = ("Público", "Enlace", "Privado")

sc = Scenario(
    id="panel_publicacion_y_mapa_publico",
    goal=(
        "Quien edita publica la cartografía que acaba de cargar, revisa quién puede verla desde «Compartir», abre el "
        "mapa publicado, agrega su indicador desde «Explorar» y ve en el resumen la cantidad de espacios que cargó."
    ),
    accounts=["editor"],
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("editor") as editor:
    load_georeferenced_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Publicar la cartografía"):
        address = editor.publish()
    editor.snap(
        "publicada",
        focus="both",
        expect=["Tras publicar, la pantalla de la cartografía sigue disponible para seguir editando"],
        appraise=["¿Quien acaba de publicar tiene claro que ya está publicado y dónde puede verlo?"],
        echo=[address],
    )

    levels = editor.share_levels()
    for level in ACCESS_LEVELS:
        editor.expect_that(
            "La ventana Compartir ofrece el nivel «%s»" % level,
            any(level in text for text in levels),
            "Ofrece: %s." % " | ".join(levels),
        )

    with editor.task("Abrir el mapa publicado y buscar el indicador"):
        editor.open_view(address)
        editor.add_indicator_by_search(DATASET_NAME, DATASET_NAME)
    editor.expect_that(
        "El resumen del mapa publicado cuenta todas las filas del dataset",
        number_of(editor.total_text(DATASET_NAME)) == ROWS_IN_FILE,
        "Se esperaban %s." % ROWS_IN_FILE,
    )
    editor.snap(
        "mapa_publicado",
        focus="both",
        expect=["El resumen muestra el indicador de la cartografía publicada y el mapa muestra sus puntos"],
        appraise=["¿Se reconoce en el mapa publicado lo que la persona cargó, sin pasos de más?"],
    )

    with sc.as_anonymous() as visitor:
        visitor.open_view(address)
        visitor.snap(
            "enlace_sin_cuenta",
            focus="both",
            expect=["La página responde: muestra el mapa o explica por qué la cartografía no está disponible"],
            appraise=[
                "Quien recibe el enlace de una cartografía recién publicada y no tiene cuenta, ¿entiende lo que ve?",
                "Si el contenido no está disponible, ¿el mensaje dice qué hacer a continuación?",
            ],
        )

    delete_cartography(editor, title)

sc.finish()
