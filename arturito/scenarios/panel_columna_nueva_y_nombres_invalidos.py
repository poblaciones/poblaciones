"""Quien edita agrega columnas a un dataset importado: prueba nombres que el sitio rechaza y crea una de texto y una numérica.

Necesita una instalación de prueba y la cuenta «test» (ver arturito.ini): crea y elimina una cartografía.
El sitio valida el nombre con alert() nativo; los verbos devuelven esos mensajes y los registran como fricción.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_imported_cartography

TAGS = ["panel", "cuenta", "carga", "edicion"]

DATASET_NAME = "Espacios comunitarios"
FILE_NAME = "espacios_comunitarios.csv"
INVALID_NAMES = (
    ("", "Debe indicar un nombre"),
    ("Cantidad de sillas", "espacios"),
    ("2sillas", "comenzar con"),
    ("AND", "palabra reservada"),
    ("sillas(total)", "paréntesis"),
)
TEXT_VARIABLE = "Observaciones"
TEXT_LABEL = "Observaciones del relevamiento"
NUMERIC_VARIABLE = "Sillas"
NUMERIC_LABEL = "Cantidad de sillas disponibles"

sc = Scenario(
    id="panel_columna_nueva_y_nombres_invalidos",
    goal=(
        "Quien edita un dataset recién importado agrega una columna para cargar observaciones y otra numérica para la "
        "cantidad de sillas. Antes de acertar con los nombres prueba algunos que el sitio rechaza y tiene que entender por "
        "qué y qué cambiar."
    ),
    accounts=["test"],
)
sc.describe_starting_state(
    "Cartografía nueva con un dataset «Espacios comunitarios» importado desde una planilla de 14 filas y columnas "
    "Nombre, Tipo, Barrio, Personas por semana, Latitud y Longitud. Sin georreferenciar. Quien edita es la dueña de la "
    "cartografía."
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("test") as editor:
    load_imported_cartography(editor, title, DATASET_NAME, dataset_path(FILE_NAME))

    with editor.task("Abrir el formulario de una columna nueva"):
        editor.new_column()
    editor.snap(
        "formulario_columna_nueva",
        focus="both",
        expect=[
            "El formulario «Variable» ofrece los campos Nombre, Etiqueta y Tipo (Numérica o Texto)",
            "El campo Nombre ya propone un nombre de variable que no repite el de una columna existente",
        ],
        appraise=[
            "Quien nunca creó una columna, ¿entiende la diferencia entre Nombre y Etiqueta sin ayuda escrita?",
            "¿Se sabe de antemano qué nombres de variable están permitidos, o recién se descubre al fallar?",
        ],
    )

    with editor.task("Probar nombres que el sitio rechaza"):
        for name, fragment in INVALID_NAMES:
            editor.fill_field("Nombre", name)
            messages = editor.save_variable()
            editor.expect_alert(messages, fragment)
            editor.expect_that(
                "Tras el nombre «%s» el formulario sigue abierto con lo escrito" % name,
                editor.dialog_field_value("Nombre") == name,
                "El campo Nombre quedó con «%s»." % editor.dialog_field_value("Nombre"),
            )
    editor.snap(
        "tras_nombre_rechazado",
        focus="both",
        expect=["El formulario sigue abierto con el último nombre escrito y sin mensaje de error en pantalla"],
        watch=["¿El formulario indica en pantalla, junto al campo Nombre, qué regla incumple lo escrito?"],
        appraise=[
            "Quien acaba de equivocarse con el nombre, ¿puede releer qué se le dijo, o el aviso desapareció al aceptarlo?",
            "¿Un aviso del navegador que hay que aceptar ayuda o estorba para corregir el nombre?",
        ],
    )

    with editor.task("Crear una columna de texto"):
        editor.fill_field("Nombre", TEXT_VARIABLE)
        editor.fill_field("Etiqueta", TEXT_LABEL)
        editor.choose_radio("Texto")
        editor.expect_no_alert(editor.save_variable())
    editor.expect_column(TEXT_VARIABLE)

    with editor.task("Crear una columna numérica"):
        editor.new_column()
        editor.fill_field("Nombre", NUMERIC_VARIABLE)
        editor.fill_field("Etiqueta", NUMERIC_LABEL)
        editor.choose_radio("Numérica")
        editor.snap(
            "formulario_columna_numerica",
            focus="both",
            expect=["Al elegir Numérica el formulario muestra los campos propios de un número, como los decimales"],
            appraise=["¿Se entiende para qué sirven el ancho y los decimales de una columna numérica antes de tocarlos?"],
        )
        editor.expect_no_alert(editor.save_variable())
    editor.expect_column(NUMERIC_VARIABLE)

    with editor.task("Descartar una columna a medio crear"):
        editor.new_column()
        editor.fill_field("Nombre", "Descartada")
        editor.cancel_dialog()
    editor.expect_no_column("Descartada")
    editor.snap(
        "columnas_nuevas",
        focus="both",
        expect=["La grilla muestra las columnas Observaciones y Sillas al final, sin datos cargados"],
        must_not=["La grilla muestra una columna «Descartada»"],
        appraise=["¿Se reconoce a simple vista que las columnas nuevas están vacías y cómo se cargan sus valores?"],
    )

    delete_cartography(editor, title)

sc.finish()
