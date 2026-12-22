"""Quien edita georreferencia provincias por su código y corrige el código mal cargado de una fila.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
Los códigos de la planilla son los de la delimitación «Provincias» (Chubut 26, Santa Cruz 78, Río Negro 62, Neuquén 58);
a Tierra del Fuego se le cargó 99 y su código es 94. Los códigos salen del catálogo de Poblaciones, no de memoria.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "georreferenciacion"]

DATASET_NAME = "Provincias con espacios"
FILE_NAME = "provincias_con_codigo_erroneo.csv"
CODE_COLUMN = "Codigo"
GEOGRAPHY = "Provincias"
ROWS_IN_FILE = 5
WRONG_ROW = "Tierra del Fuego"
RIGHT_CODE = "94"
KNOWN_PROVINCE = ("Chubut", "26")

sc = Scenario(
    id="panel_georreferencia_por_codigos",
    goal=(
        "Quien edita tiene una planilla de provincias con su código y la georreferencia por códigos contra la geografía "
        "de provincias. Una fila tiene un código que no existe: tiene que ver cuál es y corregirla sin volver a importar."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Provincias con espacios» importado desde una planilla de cinco filas con las columnas "
    "Provincia, Codigo y Espacios relevados. Cuatro filas tienen el código oficial de su provincia y «Tierra del Fuego» tiene "
    "99, que no corresponde a ninguna provincia. Sin georreferenciar."
)
title = sc.display_name("Relevamiento por provincia")

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Elegir la variable de códigos y la geografía"):
        editor.open_tab("Georreferenciar")
        editor.open_tab("Códigos")
        editor.choose_in_list("Variable", CODE_COLUMN)
        offered = editor.geography_options()
        editor.choose_in_list("Geografía", GEOGRAPHY)
    editor.expect_that(
        "La lista «Geografía» ofrece la delimitación de provincias",
        any(option.startswith(GEOGRAPHY) for option in offered),
        "Ofrece: %s." % offered,
    )
    editor.snap(
        "codigos_configurada",
        focus="both",
        expect=["La pestaña «Códigos» muestra la variable y la geografía elegidas y el botón «Georreferenciar»"],
        appraise=[
            "Quien tiene códigos y no sabe cómo los escribe la geografía, ¿cómo averigua el formato que se espera?",
            "¿La lista de geografías se entiende para quien no conoce las delimitaciones que ofrece el sitio?",
        ],
    )

    with editor.task("Consultar los valores de la geografía"):
        values = editor.show_geography_values()
    province, code = KNOWN_PROVINCE
    editor.expect_that(
        "Los valores de la geografía traen el código de %s" % province,
        any(province in row and code in row for row in values),
        "Filas: %s." % values[:10],
    )

    with editor.task("Georreferenciar y encontrar el código que no existe"):
        outcome = editor.georeference_by_codes(CODE_COLUMN, GEOGRAPHY)
    editor.expect_that(
        "El proceso se detiene y abre la ventana de filas con error",
        outcome == "errores",
        "El proceso terminó con «%s»." % outcome,
    )
    rows = editor.error_rows()
    editor.expect_that(
        "La ventana lista solo la fila de %s" % WRONG_ROW,
        len(rows) == 1 and WRONG_ROW in rows[0],
        "Filas: %s." % rows,
    )
    editor.select_error_row(WRONG_ROW)
    editor.snap(
        "codigo_inexistente",
        focus="both",
        expect=[
            "La ventana de errores muestra la fila de Tierra del Fuego con una descripción de que su código no existe",
            "Se ofrece la acción «Corregir código»",
        ],
        appraise=[
            "Quien ve que el código 99 no existe, ¿encuentra en la ventana cómo averiguar el código correcto?",
            "¿Corregir desde acá es más claro que volver a la grilla de datos, o deja dudas sobre qué se está cambiando?",
        ],
    )

    with editor.task("Corregir el código y continuar"):
        editor.fix_selected_code(RIGHT_CODE)
        finish = editor.continue_after_errors()
    editor.expect_that("Tras corregir el código el proceso termina", finish == "listo", "Terminó con «%s»." % finish)
    editor.expect_georeferenced(ROWS_IN_FILE)
    editor.snap(
        "provincias_georreferenciadas",
        focus="both",
        expect=["El panel informa que el dataset está georreferenciado y que no hay filas omitidas"],
        appraise=["¿Queda claro que la corrección del código quedó guardada en el dataset?"],
    )

    delete_cartography(editor, title)

sc.finish()
