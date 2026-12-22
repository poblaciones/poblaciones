"""Quien edita convierte una columna de texto en una variable numérica con etiquetas, con «Auto-recodificar».

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
Las ocurrencias esperadas por valor se calculan de la propia planilla, no se escriben a mano.
"""

import csv
from collections import Counter

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "edicion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
TEXT_COLUMN = "Tipo"
NEW_VARIABLE = "Tipo_codigo"
NEW_LABEL = "Tipo de espacio (codificado)"
NAME_FIELD = "Nombre de la nueva variable"
LABEL_FIELD = "Etiqueta de la nueva variable"
DUPLICATE_FRAGMENT = "Ya existe una variable"


def occurrences_in_file(column):
    with dataset_path(FILE_NAME).open(encoding="utf-8", newline="") as stream:
        return Counter(row[column] for row in csv.DictReader(stream))


sc = Scenario(
    id="panel_auto_recodifica_texto",
    goal=(
        "Quien edita tiene el tipo de espacio como texto y quiere una variable numérica con una etiqueta por tipo: usa "
        "«Auto-recodificar», elige el nombre de la variable nueva, la acepta y luego intenta repetir el nombre."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas. La columna Tipo es "
    "de texto, con cinco valores distintos y sin etiquetas."
)
title = sc.display_name("Relevamiento de espacios comunitarios")
expected = occurrences_in_file(TEXT_COLUMN)

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Iniciar la auto-recodificación de «Tipo»"):
        editor.start_auto_recode(TEXT_COLUMN)
        shown = editor.category_occurrences()
        proposed_name = editor.dialog_field_value(NAME_FIELD)
    editor.expect_that(
        "La grilla lista cada valor de «Tipo» con sus ocurrencias",
        {value: str(count) for value, count in expected.items()} == shown,
        "Esperado %s; la grilla muestra %s." % (dict(expected), shown),
    )
    editor.expect_that(
        "El nombre propuesto para la variable nueva parte del de la columna de origen",
        proposed_name.startswith(TEXT_COLUMN),
        "Propone «%s»." % proposed_name,
    )
    editor.snap(
        "auto_recodificar_propuesta",
        focus="both",
        expect=[
            "La ventana muestra el nombre y la etiqueta propuestos para la variable nueva",
            "Cada valor de Tipo aparece con el código que se le asignará y su cantidad de ocurrencias",
        ],
        appraise=[
            "Quien quiere una variable numérica, ¿entiende que se creará una columna nueva y que «Tipo» no se modifica?",
            "¿Se sabe con qué criterio se asignan los códigos y si se pueden cambiar antes de aceptar?",
        ],
    )

    with editor.task("Elegir el nombre de la variable nueva y aceptar"):
        editor.fill_field(NAME_FIELD, NEW_VARIABLE)
        editor.fill_field(LABEL_FIELD, NEW_LABEL)
        editor.expect_no_alert(editor.accept_categories())
    editor.expect_column(NEW_VARIABLE)
    editor.expect_column(TEXT_COLUMN)
    editor.snap(
        "variable_recodificada",
        focus="both",
        expect=["La grilla muestra la columna nueva Tipo_codigo junto a Tipo, que conserva su texto"],
        appraise=["¿Se reconoce en la grilla cuál es la columna nueva y que sus valores son números?"],
    )

    with editor.task("Revisar las categorías de la variable nueva"):
        editor.open_categories(NEW_VARIABLE)
        for value in expected:
            editor.expect_category(value)
    editor.snap(
        "categorias_de_la_variable_nueva",
        focus="both",
        expect=["Las categorías de la variable nueva llevan como etiqueta el texto original de cada tipo"],
        appraise=["¿Se entiende qué número corresponde a cada tipo de espacio?"],
    )
    editor.cancel_categories()

    with editor.task("Repetir el nombre de una variable existente"):
        editor.start_auto_recode(TEXT_COLUMN)
        editor.fill_field(NAME_FIELD, NEW_VARIABLE)
        messages = editor.accept_categories()
        editor.expect_alert(messages, DUPLICATE_FRAGMENT)
    editor.snap(
        "nombre_de_variable_repetido",
        focus="both",
        expect=["La ventana de auto-recodificación sigue abierta con el nombre repetido"],
        appraise=["¿Quien repitió el nombre sabe qué hacer para seguir sin perder lo que escribió?"],
    )
    editor.cancel_categories()

    with editor.task("Recargar para ver qué quedó guardado"):
        editor.reload_page()
    editor.expect_column(NEW_VARIABLE)

    delete_cartography(editor, title)

sc.finish()
