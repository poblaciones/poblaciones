"""Quien edita revisa el diccionario de variables del dataset, cambia el orden de una columna y abre la edición de otra.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
"""

from arturito.errors import AssertionFailed

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "edicion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
COLUMNS_IN_FILE = 6
MOVED_COLUMN = "Barrio"
NEIGHBOR_COLUMN = "Tipo"
NUMERIC_PREFIX = "Personas"

sc = Scenario(
    id="panel_diccionario_revisa_y_ordena",
    goal=(
        "Quien edita abre el diccionario del dataset para ver todas sus variables juntas, sube la columna «Barrio» un "
        "lugar, abre una variable para modificarla desde ahí y comprueba que el nuevo orden quedó guardado."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas y seis columnas, "
    "en este orden: Nombre, Tipo, Barrio, Personas por semana, Latitud y Longitud. Sin etiquetas ni georreferenciación."
)
title = sc.display_name("Relevamiento de espacios comunitarios")


def position_of(rows, fragment):
    for index, row in enumerate(rows):
        if fragment in row:
            return index
    raise AssertionFailed("El diccionario no tiene una fila con «%s»: %s." % (fragment, rows))


with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))
    numeric = editor.find_variable(NUMERIC_PREFIX)

    with editor.task("Abrir el diccionario"):
        editor.open_dictionary()
        rows = editor.dictionary_rows()
    editor.expect_that(
        "El diccionario lista las %s columnas importadas" % COLUMNS_IN_FILE,
        len(rows) == COLUMNS_IN_FILE,
        "Filas: %s." % rows,
    )
    editor.snap(
        "diccionario",
        focus="both",
        expect=["El diccionario muestra una fila por variable con su formato, medida, alineación y etiqueta"],
        appraise=[
            "Quien necesita revisar de una vez cómo quedó cada variable, ¿encuentra en el diccionario lo que busca?",
            "¿Se entiende para qué sirve el diccionario frente a editar las columnas desde la grilla de datos?",
        ],
    )

    with editor.task("Subir «Barrio» un lugar"):
        editor.select_variable(MOVED_COLUMN)
        editor.move_variable("Subir")
        moved_rows = editor.dictionary_rows()
    editor.expect_that(
        "«Barrio» pasó a estar antes que «Tipo»",
        position_of(moved_rows, MOVED_COLUMN) < position_of(moved_rows, NEIGHBOR_COLUMN),
        "Filas: %s." % moved_rows,
    )
    editor.snap(
        "diccionario_reordenado",
        focus="both",
        expect=["La fila de Barrio quedó seleccionada y ubicada antes que la de Tipo"],
        appraise=[
            "¿Las flechas para subir y bajar se entienden sin leer su ayuda?",
            "Para mover una variable varios lugares, ¿cuántas acciones hacen falta y es razonable?",
        ],
    )

    with editor.task("Modificar una variable desde el diccionario"):
        editor.open_variable_from_dictionary(numeric)
    editor.snap(
        "variable_desde_el_diccionario",
        focus="both",
        expect=["Se abre la ventana «Variable» con los datos de la columna numérica sobre el diccionario"],
        watch=["¿Quien abre la edición desde el diccionario puede ubicar a qué fila corresponde la ventana que se abrió?"],
    )
    editor.cancel_dialog()
    editor.expect_that(
        "Tras cancelar sigue a la vista el diccionario",
        editor.visible_dialogs() > 0,
        "No quedó ninguna ventana abierta.",
    )

    with editor.task("Consultar las acciones sobre una columna numérica"):
        editor.select_variable(numeric)
    editor.snap(
        "acciones_sobre_numerica",
        focus="both",
        expect=["Con la columna numérica seleccionada, las acciones disponibles se distinguen de las inhabilitadas"],
        watch=["¿Se entiende por qué «Auto-recodificar» no corresponde para una columna numérica?"],
    )
    editor.close_dictionary()

    with editor.task("Recargar para ver qué orden quedó guardado"):
        editor.reload_page()
    names = editor.column_names()
    editor.expect_that(
        "Tras recargar, la grilla mantiene «Barrio» antes que «Tipo»",
        names.index(MOVED_COLUMN) < names.index(NEIGHBOR_COLUMN),
        "Columnas: %s." % names,
    )

    delete_cartography(editor, title)

sc.finish()
