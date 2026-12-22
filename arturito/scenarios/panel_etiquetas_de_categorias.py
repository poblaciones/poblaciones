"""Quien edita pone etiquetas a los valores de una columna de texto y de una numérica, y revisa cuáles quedan guardadas.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
Las validaciones de la ventana «Categorías» son alert() nativos: los verbos devuelven los mensajes y los registran
como fricción.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "edicion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
TEXT_COLUMN = "Tipo"
NUMERIC_PREFIX = "Personas"
FIRST_VALUE = "Comedor"
FIRST_LABEL = "Comedor comunitario"
SECOND_VALUE = "Biblioteca popular"
SECOND_LABEL = "Biblioteca de barrio"
EXTRA_VALUE = "Merendero"
EXTRA_LABEL = "Merendero barrial"

sc = Scenario(
    id="panel_etiquetas_de_categorias",
    goal=(
        "Quien edita define las categorías de la columna «Tipo»: agrega etiquetas, choca con un valor repetido, las "
        "reordena, borra una y comprueba qué se guarda al aceptar y qué se descarta al cancelar. Después prueba con una "
        "columna numérica valores que el sitio no admite."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas. La columna Tipo es "
    "de texto, con cinco valores distintos (Comedor, Biblioteca popular, Club de barrio, Salón comunitario y Centro de "
    "jubilados). La columna de personas por semana es numérica entera. Ninguna tiene etiquetas definidas."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))
    numeric = editor.find_variable(NUMERIC_PREFIX)

    with editor.task("Abrir las categorías de una columna de texto"):
        editor.open_categories(TEXT_COLUMN)
    buttons = editor.category_buttons()
    editor.snap(
        "categorias_vacias",
        focus="both",
        expect=["La ventana «Categorías» ofrece agregar, modificar, eliminar, importar y exportar, y reordenar con flechas"],
        watch=["¿La ventana indica qué valores existen en la columna y cuáles todavía no tienen etiqueta?"],
        appraise=[
            "Quien quiere etiquetar los cinco tipos de espacio, ¿ve de dónde sacar la lista de valores o debe escribirlos "
            "uno por uno de memoria?",
            "¿Se entiende la diferencia entre «Valor» y «Etiqueta»?",
        ],
    )
    editor.expect_that(
        "La ventana ofrece «Agregar»",
        any(label.endswith("Agregar") for label in buttons),
        "Botones: %s." % buttons,
    )

    with editor.task("Agregar etiquetas a dos valores"):
        editor.expect_no_alert(editor.add_category(FIRST_VALUE, FIRST_LABEL))
        editor.expect_no_alert(editor.add_category(SECOND_VALUE, SECOND_LABEL))
    editor.expect_category(FIRST_LABEL)
    editor.expect_category(SECOND_LABEL)

    with editor.task("Repetir un valor ya etiquetado"):
        messages = editor.add_category(FIRST_VALUE, "Otro nombre")
        editor.expect_alert(messages, "Ya existe un elemento para el valor")
    editor.snap(
        "valor_repetido",
        focus="both",
        expect=["La ventana «Etiquetas» sigue abierta con el valor repetido, sin mensaje de error en pantalla"],
        appraise=["¿Quien repitió un valor entiende cuál es el existente y cómo modificarlo en lugar de duplicarlo?"],
    )
    editor.dismiss_label_dialog()

    with editor.task("Reordenar y quitar una categoría"):
        editor.expect_no_alert(editor.add_category(EXTRA_VALUE, EXTRA_LABEL))
        editor.move_category(SECOND_VALUE, "Subir")
        rows = editor.category_rows()
        editor.delete_category(EXTRA_VALUE)
    editor.expect_that(
        "La categoría movida con «Subir» pasó a ocupar el primer lugar",
        SECOND_VALUE in rows[0],
        "Filas: %s." % rows,
    )
    editor.expect_no_category(EXTRA_VALUE)
    editor.snap(
        "categorias_ordenadas",
        focus="both",
        expect=["La lista muestra Biblioteca popular antes que Comedor y no muestra Merendero"],
        appraise=["¿Se nota cuál es la fila seleccionada y que las flechas actúan sobre ella?"],
    )

    with editor.task("Aceptar y volver a abrir"):
        editor.expect_no_alert(editor.accept_categories())
        editor.open_categories(TEXT_COLUMN)
    editor.expect_category(FIRST_LABEL)
    editor.expect_category(SECOND_LABEL)

    with editor.task("Agregar una categoría y cancelar"):
        editor.expect_no_alert(editor.add_category("Provisoria", "Se descarta"))
        editor.cancel_categories()
        editor.open_categories(TEXT_COLUMN)
    editor.expect_no_category("Provisoria")
    editor.cancel_categories()

    with editor.task("Probar valores inadmisibles en una columna numérica"):
        editor.open_categories(numeric)
        decimal_messages = editor.add_category("2.5", "Dos y medio")
        editor.expect_alert(decimal_messages, "entero")
        editor.dismiss_label_dialog()
        text_messages = editor.add_category("muchos", "Muchas personas")
        editor.expect_alert(text_messages, "numérico")
    editor.snap(
        "valor_no_numerico",
        focus="both",
        expect=["La ventana «Etiquetas» sigue abierta con el valor «muchos» escrito"],
        appraise=[
            "Quien etiqueta un número, ¿sabe antes de escribir que el valor debe ser un entero?",
            "¿El mensaje dice qué valor se rechazó y qué se acepta?",
        ],
    )
    editor.dismiss_label_dialog()
    editor.cancel_categories()

    with editor.task("Recargar para ver qué quedó guardado"):
        editor.reload_page()
        editor.open_categories(TEXT_COLUMN)
    editor.expect_category(SECOND_LABEL)
    editor.cancel_categories()

    delete_cartography(editor, title)

sc.finish()
