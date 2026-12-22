"""Quien edita elige para los puntos de su mapa un ícono de las bibliotecas del sitio, lo quita y prueba una letra en su lugar.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
«Opciones del marcador» solo existe en datasets de ubicaciones: la cartografía se georreferencia primero. Cada cambio
de opción se guarda en el momento, así que al final se recarga la pantalla para ver qué quedó guardado.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_georeferenced_cartography

TAGS = ["panel", "cuenta", "carga", "iconos"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
MAP_ICONS_TAB = "Map Icons"
FONT_ICONS_TAB = "Fontawesome"
MAP_ICON_PREFIX = "mp-"
FONT_ICON_PREFIX = "fa-"
MARKER_LETTER = "E"
MISSING_ICON_ALERT = "Debe seleccionar un ícono"

sc = Scenario(
    id="panel_icono_de_biblioteca_en_marcador",
    goal=(
        "Quien edita quiere que los espacios comunitarios se vean en el mapa con un ícono propio en lugar del marcador "
        "por defecto: abre «Identificación», elige un marco, busca un ícono en las bibliotecas del sitio, lo aplica, lo "
        "quita y prueba una letra en su lugar."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» de 14 puntos, importado y georreferenciado por latitud y "
    "longitud. Sin opciones de marcador cambiadas ni íconos personalizados."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_georeferenced_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Abrir las opciones del marcador"):
        editor.open_identity_tab()
    editor.snap(
        "opciones_del_marcador",
        focus="both",
        expect=[
            "La tarjeta «Opciones del marcador» ofrece tamaño, marco, contenido (Ícono o Texto) y tipo de contenido",
            "Una vista previa muestra cómo se verá el marcador",
        ],
        appraise=[
            "Quien quiere un ícono propio, ¿encuentra el camino desde «Identificación» o lo busca en otra pantalla?",
            "¿La vista previa alcanza para decidir, o hay que mirar el mapa publicado?",
        ],
    )

    with editor.task("Cambiar el marco del marcador"):
        editor.choose_marker_option("Pin")
        editor.choose_marker_option("Ícono")
        editor.choose_marker_option("Fijo")
    editor.snap(
        "marco_pin",
        focus="both",
        expect=["La vista previa muestra el marcador con forma de pin"],
        watch=["¿Cambiar el marco avisa de algún modo que se guardó, o queda la duda?"],
    )

    with editor.task("Abrir el selector de íconos"):
        editor.open_icon_picker()
        has_selection = editor.picker_selected_tag() is not None
    editor.snap(
        "selector_de_iconos",
        focus="both",
        expect=["El selector muestra pestañas Map Icons, Fontawesome y Personalizados, y una grilla de íconos"],
        appraise=[
            "Quien busca un ícono de comedor o de biblioteca, ¿tiene cómo buscarlo por nombre o debe recorrer la grilla?",
            "¿Se entiende en qué se diferencian Map Icons y Fontawesome?",
        ],
    )
    editor.expect_that(
        "La colección Map Icons ofrece íconos",
        editor.picker_icon_count() > 0,
        "El selector muestra %s íconos." % editor.picker_icon_count(),
    )

    if has_selection == False:
        with editor.task("Aceptar el selector sin haber elegido un ícono"):
            messages = editor.accept_icon_picker()
        editor.expect_alert(messages, MISSING_ICON_ALERT)

    with editor.task("Recorrer las bibliotecas y elegir un ícono"):
        editor.open_picker_tab(MAP_ICONS_TAB)
        editor.choose_picker_icon(0)
        map_icon_tag = editor.picker_selected_tag()
        editor.open_picker_tab(FONT_ICONS_TAB)
        editor.choose_picker_icon(0)
        font_icon_tag = editor.picker_selected_tag()
    editor.expect_that(
        "La etiqueta de un ícono de Map Icons empieza con «%s»" % MAP_ICON_PREFIX,
        map_icon_tag is not None and map_icon_tag.startswith(MAP_ICON_PREFIX),
        "Etiqueta: %s." % map_icon_tag,
    )
    editor.expect_that(
        "La etiqueta de un ícono de Fontawesome empieza con «%s»" % FONT_ICON_PREFIX,
        font_icon_tag is not None and font_icon_tag.startswith(FONT_ICON_PREFIX),
        "Etiqueta: %s." % font_icon_tag,
    )
    editor.snap(
        "icono_elegido",
        focus="both",
        expect=["El ícono elegido de Fontawesome se ve resaltado y debajo se muestra su etiqueta (Tag)"],
        appraise=[
            "Quien eligió un ícono en una pestaña y mira otra, ¿sabe cuál se aplicará al aceptar?",
            "¿Para qué sirve la etiqueta «Tag» y se entiende sin explicación?",
        ],
    )

    with editor.task("Aplicar el ícono"):
        editor.expect_no_alert(editor.accept_icon_picker())
    editor.expect_that("El marcador ya muestra un ícono", editor.has_marker_icon(), "Texto: %s." % editor.marker_icon_text())
    editor.snap(
        "marcador_con_icono",
        focus="both",
        expect=["La vista previa y el ícono actual muestran el ícono elegido dentro del marco pin"],
        appraise=["¿Se ve a simple vista que el ícono se aplicó a todos los puntos y no a uno solo?"],
    )

    with editor.task("Quitar el ícono"):
        editor.remove_marker_icon()
    editor.expect_that("El marcador quedó sin ícono", editor.has_marker_icon() == False, "Texto: %s." % editor.marker_icon_text())
    editor.snap(
        "marcador_sin_icono",
        focus="both",
        expect=["El ícono actual indica que no hay ninguno y la vista previa vuelve al marcador sin ícono"],
        appraise=["¿«Quitar» se entiende como deshacer la elección, o parece cerrar el panel?"],
    )

    with editor.task("Probar una letra en lugar de un ícono"):
        editor.choose_marker_option("Texto")
        editor.set_marker_text(MARKER_LETTER)
    editor.snap(
        "marcador_con_letra",
        focus="both",
        expect=["La vista previa muestra la letra dentro del marcador"],
        appraise=["¿Se entiende cuántos caracteres admite el campo antes de llegar al límite?"],
    )

    with editor.task("Recargar para ver qué quedó guardado"):
        editor.reload_page()
        editor.open_identity_tab()
    editor.expect_that(
        "Tras recargar, el marcador conserva la letra",
        editor.marker_text() == MARKER_LETTER,
        "El campo muestra «%s»." % editor.marker_text(),
    )

    delete_cartography(editor, title)

sc.finish()
