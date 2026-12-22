"""Quien edita renombra y reformatea columnas importadas, choca con un nombre repetido y elimina una columna.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
Todos los cambios se vuelven a leer después de recargar la pantalla, para saber qué quedó guardado en el servidor.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "edicion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
RENAMED_FROM = "Barrio"
RENAMED_TO = "Zona"
RENAMED_LABEL = "Zona o barrio de la sede"
TEXT_COLUMN = "Tipo"
NUMERIC_PREFIX = "Personas"

sc = Scenario(
    id="panel_columna_modifica_y_elimina",
    goal=(
        "Quien edita un dataset importado cambia el nombre y la etiqueta de la columna «Barrio», ajusta cómo se muestra "
        "la columna de personas por semana, intenta ponerle a otra columna un nombre que ya existe y finalmente elimina "
        "una columna que no necesita."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas: Nombre, Tipo "
    "(texto), Barrio (texto), Personas por semana (número entero), Latitud y Longitud. Sin georreferenciar."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))
    numeric = editor.find_variable(NUMERIC_PREFIX)

    with editor.task("Revisar las acciones que ofrece el menú de una columna"):
        editor.open_column_menu(numeric)
        numeric_options = editor.column_menu_options()
    editor.snap(
        "menu_de_columna_numerica",
        focus="both",
        expect=["El menú de la columna numérica ofrece ordenar, calcular, modificar, categorías y eliminar"],
        watch=["¿El menú indica por qué «Auto-recodificar» no está disponible para una columna numérica?"],
        appraise=[
            "Quien busca cambiar el nombre de una columna, ¿encuentra «Modificar» en el menú o lo busca en otro lado?",
            "¿Se distinguen las acciones que cambian el dato de las que solo cambian cómo se ve?",
        ],
    )
    editor.expect_that(
        "«Auto-recodificar» está inhabilitado para una columna numérica",
        "Auto-recodificar (inhabilitado)" in numeric_options,
        "Opciones: %s." % numeric_options,
    )
    editor.close_column_menu()

    with editor.task("Renombrar «Barrio» y cambiar su etiqueta y alineación"):
        editor.modify_column(RENAMED_FROM)
        editor.fill_field("Nombre", RENAMED_TO)
        editor.fill_field("Etiqueta", RENAMED_LABEL)
        editor.snap(
            "formulario_modificar_columna",
            focus="both",
            expect=["El formulario muestra los datos actuales de la columna: nombre, etiqueta, formato y alineación"],
            must_not=["El formulario deja cambiar el tipo (Numérica o Texto) de una columna que ya tiene datos"],
            appraise=["¿Se entiende que cambiar el nombre no altera los datos de la columna?"],
        )
        editor.choose_in_list("Alineación", "Centrado")
        editor.expect_no_alert(editor.save_variable())
    editor.expect_column(RENAMED_TO)
    editor.expect_no_column(RENAMED_FROM)

    with editor.task("Cambiar los decimales y la medida de la columna numérica"):
        editor.modify_column(numeric)
        editor.choose_in_list("Medida", "Continua")
        editor.fill_field("Decimales", "1")
        editor.snap(
            "formulario_columna_numerica_existente",
            focus="both",
            expect=["El formulario de una columna numérica con datos permite elegir medida y decimales"],
            appraise=["¿Quien carga datos entiende qué es la «Medida» y qué efecto tiene elegir Continua u Ordinal?"],
        )
        editor.expect_no_alert(editor.save_variable())

    with editor.task("Intentar un nombre que otra columna ya usa"):
        editor.modify_column(TEXT_COLUMN)
        editor.fill_field("Nombre", RENAMED_TO)
        editor.try_save_variable()
    editor.expect_that(
        "El formulario sigue abierto después de proponer un nombre repetido",
        editor.visible_dialogs() > 0,
        "No quedó ninguna ventana abierta.",
    )
    editor.snap(
        "nombre_repetido",
        focus="both",
        expect=["El sitio informa que ya existe una columna con ese nombre, en pantalla o en un aviso"],
        must_not=["La columna «Zona» queda duplicada en la grilla"],
        appraise=[
            "Quien eligió un nombre repetido, ¿recibe un mensaje que le diga qué columna lo usa y cómo seguir?",
            "¿El mensaje está donde la persona está mirando, junto al campo que debe corregir?",
        ],
    )
    editor.cancel_dialog()
    editor.expect_that(
        "Cancelar descarta el nombre repetido sin tocar la columna",
        editor.column_names().count(RENAMED_TO) == 1 and TEXT_COLUMN in editor.column_names(),
        "Columnas: %s." % editor.column_names(),
    )

    with editor.task("Recargar para ver qué quedó guardado"):
        editor.reload_page()
    editor.expect_column(RENAMED_TO)
    editor.expect_no_column(RENAMED_FROM)

    with editor.task("Eliminar una columna"):
        editor.ask_to_delete_column(TEXT_COLUMN)
        editor.snap(
            "confirmar_eliminar_columna",
            focus="both",
            expect=["La confirmación advierte que se eliminan la columna y sus datos y ofrece Cancelar y Eliminar"],
            appraise=[
                "Quien está por eliminar una columna, ¿sabe qué columna es y si puede deshacerlo?",
                "¿La confirmación nombra la columna o habla de «la columna» en general?",
            ],
        )
        editor.confirm_column_deletion()
    editor.expect_no_column(TEXT_COLUMN)
    editor.snap(
        "tras_eliminar_columna",
        focus="both",
        expect=["La grilla ya no muestra la columna «Tipo» y conserva las demás columnas con sus datos"],
        appraise=["¿Se nota que la acción se completó, o hay que comparar las columnas para saberlo?"],
    )

    delete_cartography(editor, title)

sc.finish()
