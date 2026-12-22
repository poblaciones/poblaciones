"""Quien edita sube su propio ícono, le cambia la etiqueta, lo aplica a los marcadores y después lo elimina del selector.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
Los íconos personalizados pertenecen a la cartografía, de modo que eliminarla los elimina también. Eliminar un ícono que
los marcadores están usando es a propósito: el escenario observa qué ocurre, sin exigir un resultado.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_georeferenced_cartography

TAGS = ["panel", "cuenta", "carga", "iconos"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
ICON_FILE = "icono_rombo.png"
CUSTOM_TAB = "Personalizados"
CUSTOM_PREFIX = "usu-"
NEW_TAG = "romboazul"

sc = Scenario(
    id="panel_icono_personalizado",
    goal=(
        "Quien edita tiene un ícono propio en PNG de 64x64 y quiere usarlo como marcador: lo sube desde «Personalizados», "
        "le da una etiqueta fácil de reconocer, lo aplica, y después lo elimina del selector."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» de 14 puntos, importado y georreferenciado por latitud y "
    "longitud. Sin íconos personalizados. El ícono a subir es un rombo azul en PNG de 64x64."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_georeferenced_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Abrir los íconos personalizados"):
        editor.open_identity_tab()
        editor.choose_marker_option("Ícono")
        editor.choose_marker_option("Fijo")
        editor.open_icon_picker()
        editor.open_picker_tab(CUSTOM_TAB)
    editor.expect_custom_icon_count(0)
    editor.snap(
        "personalizados_vacios",
        focus="both",
        expect=["La pestaña «Personalizados» ofrece agregar una imagen y indica el formato recomendado (PNG 64x64)"],
        appraise=[
            "Quien nunca subió un ícono, ¿entiende cómo hacerlo y qué tamaño necesita?",
            "¿Qué se le informa si sube una imagen que no es cuadrada o es demasiado grande?",
        ],
    )

    with editor.task("Subir el ícono"):
        editor.upload_custom_icon(dataset_path(ICON_FILE))
    editor.expect_custom_icon_count(1)
    uploaded_tag = editor.custom_icon_tag()
    editor.expect_that(
        "El ícono subido recibe una etiqueta que empieza con «%s»" % CUSTOM_PREFIX,
        uploaded_tag.startswith(CUSTOM_PREFIX),
        "Etiqueta: %s." % uploaded_tag,
    )
    editor.snap(
        "icono_subido",
        focus="both",
        expect=["El ícono subido aparece en la grilla de personalizados, elegido, con su etiqueta editable"],
        appraise=[
            "¿Se entiende de dónde sale la etiqueta propuesta y que puede cambiarse?",
            "Tras subir, ¿queda claro si el ícono ya se aplicó a los marcadores o falta aceptar?",
        ],
    )

    with editor.task("Cambiar la etiqueta del ícono"):
        editor.rename_custom_icon(NEW_TAG)
    editor.expect_that(
        "La etiqueta del ícono quedó con el nombre elegido",
        editor.custom_icon_tag() == CUSTOM_PREFIX + NEW_TAG,
        "Etiqueta: %s." % editor.custom_icon_tag(),
    )

    with editor.task("Aplicar el ícono personalizado"):
        editor.expect_no_alert(editor.accept_icon_picker())
    editor.expect_that("El marcador ya muestra un ícono", editor.has_marker_icon(), "Texto: %s." % editor.marker_icon_text())
    editor.snap(
        "marcador_con_icono_propio",
        focus="both",
        expect=["La vista previa y el ícono actual muestran el rombo azul subido"],
        appraise=["¿Se reconoce el ícono propio en la vista previa, con su tamaño y su marco?"],
    )

    with editor.task("Eliminar el ícono desde el selector"):
        editor.open_icon_picker()
        editor.open_picker_tab(CUSTOM_TAB)
        editor.choose_picker_icon(0)
        editor.delete_custom_icon()
    editor.expect_custom_icon_count(0)
    editor.snap(
        "icono_eliminado",
        focus="both",
        expect=["El selector ya no muestra el ícono eliminado en «Personalizados»"],
        watch=["¿Se advirtió antes de eliminar que los marcadores usaban ese ícono?"],
        appraise=["Quien elimina un ícono que está en uso, ¿puede prever qué verán los marcadores?"],
    )
    editor.cancel_icon_picker()
    editor.snap(
        "marcador_tras_eliminar",
        focus="both",
        expect=["El panel muestra el estado del marcador luego de eliminar el ícono que usaba"],
        watch=["¿El marcador sigue mostrando un ícono que ya no existe, o vuelve a un estado sin ícono?"],
        appraise=["¿Quien mira la pantalla puede darse cuenta de que el ícono en uso fue eliminado?"],
    )

    delete_cartography(editor, title)

sc.finish()
