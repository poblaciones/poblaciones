"""Quien edita georreferencia una planilla con filas imposibles de ubicar y resuelve cada una desde la ventana de errores.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
La planilla tiene una fila sin coordenadas y otra con una latitud fuera de rango (-458.903): el servidor interrumpe el
proceso y el panel abre la ventana «Georreferenciando». Una fila se relocaliza escribiendo coordenadas y la otra se omite.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import LATITUDE_COLUMN, LONGITUDE_COLUMN, delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "georreferenciacion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_con_errores.csv"
ROWS_IN_FILE = 14
ROW_WITHOUT_COORDINATES = "Club Unión Barrial"
ROW_OUT_OF_RANGE = "Salón Vecinal Las Lomas"
CORRECTED_LATITUDE = "-45.8903"
CORRECTED_LONGITUDE = "-67.5348"

sc = Scenario(
    id="panel_georreferencia_filas_con_error",
    goal=(
        "Quien edita georreferencia por latitud y longitud una planilla en la que una fila no tiene coordenadas y otra "
        "tiene una latitud imposible. El panel se detiene y le muestra las filas con problema: tiene que entender qué "
        "pasó con cada una, corregir la que puede y omitir la que no, y terminar el proceso."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas, sin georreferenciar. "
    "La fila «Club Unión Barrial» no tiene latitud ni longitud. La fila «Salón Vecinal Las Lomas» tiene la latitud -458.903, "
    "fuera del rango posible. Las otras 12 filas tienen coordenadas válidas en Comodoro Rivadavia."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Georreferenciar y encontrar las filas con problema"):
        outcome = editor.georeference_by_location(LATITUDE_COLUMN, LONGITUDE_COLUMN)
    editor.expect_that(
        "El proceso se detiene y abre la ventana de filas con error",
        outcome == "errores",
        "El proceso terminó con «%s»." % outcome,
    )
    editor.expect_errors_dialog()
    rows = editor.error_rows()
    editor.expect_that(
        "La ventana lista las dos filas con problema y ninguna más",
        len(rows) == 2 and any(ROW_WITHOUT_COORDINATES in row for row in rows) and any(ROW_OUT_OF_RANGE in row for row in rows),
        "Filas: %s." % rows,
    )
    editor.snap(
        "ventana_de_errores",
        focus="both",
        expect=[
            "La ventana «Georreferenciando» explica que algunos elementos no pudieron georreferenciarse",
            "La grilla muestra solo las filas con problema, con sus datos y una columna que describe el error",
            "Se ofrecen las acciones Omitir, Borrar y Relocalizar, además de Cancelar y Continuar",
        ],
        appraise=[
            "Quien nunca vio esta ventana, ¿entiende qué pasó, qué filas están en problema y qué pasa si pulsa Continuar?",
            "¿Se distingue qué acción corresponde a cada tipo de problema, o hay que probar para averiguarlo?",
            "¿Hay forma de saber cuántas filas se georreferenciaron bien mientras se resuelven las que fallaron?",
        ],
    )

    with editor.task("Leer el problema de cada fila"):
        editor.select_error_row(ROW_WITHOUT_COORDINATES)
        explanation_missing = editor.error_explanation()
        editor.select_error_row(ROW_OUT_OF_RANGE)
        explanation_range = editor.error_explanation()
    editor.expect_that(
        "Cada fila seleccionada muestra una explicación de su problema",
        explanation_missing != "" and explanation_range != "" and explanation_missing != explanation_range,
        "Sin coordenadas: «%s». Fuera de rango: «%s»." % (explanation_missing, explanation_range),
    )
    editor.snap(
        "problema_de_la_fila",
        focus="both",
        expect=["Con la fila de la latitud imposible seleccionada, la ventana dice qué le pasa a esa fila"],
        appraise=["¿El texto del problema dice cómo corregirlo, o solo lo nombra?"],
    )

    with editor.task("Relocalizar la fila con la latitud imposible"):
        editor.relocate_selected_error(CORRECTED_LATITUDE, CORRECTED_LONGITUDE)
    editor.snap(
        "tras_relocalizar",
        focus="both",
        expect=["La ventana de errores sigue a la vista después de relocalizar"],
        watch=["¿La fila relocalizada se distingue de las que siguen con problema?"],
        appraise=["Quien acaba de corregir una fila, ¿ve en la ventana que la corrección se aplicó?"],
    )

    with editor.task("Omitir la fila sin coordenadas y continuar"):
        editor.select_error_row(ROW_WITHOUT_COORDINATES)
        editor.skip_selected_errors()
        finish = editor.continue_after_errors()
    editor.expect_that("Tras omitir y continuar el proceso termina", finish == "listo", "Terminó con «%s»." % finish)
    editor.expect_georeferenced(ROWS_IN_FILE - 1, 1)
    editor.snap(
        "georreferenciada_con_una_omitida",
        focus="both",
        expect=["El panel informa que el dataset está georreferenciado, con una fila omitida"],
        appraise=[
            "Quien omitió una fila, ¿puede ver después cuál fue omitida y recuperarla?",
            "¿El mensaje final deja claro que el dataset quedó completo salvo esa fila?",
        ],
    )

    delete_cartography(editor, title)

sc.finish()
