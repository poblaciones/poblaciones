"""Quien edita carga una planilla y la georreferencia: con todas las filas ubicables y con algunas sin coordenadas.

Necesita una instalación de prueba y la cuenta «editor» (ver arturito.ini): crea y elimina cartografías.
Las dos cargas empiezan eliminando una cartografía con el mismo título que haya quedado de una corrida interrumpida.
"""

from adaptador import Scenario
from adaptador.datos import dataset_path
from adaptador.flujos import delete_cartography, load_georeferenced_cartography

TAGS = ["panel", "cuenta", "carga"]

DATASET_NAME = "Espacios comunitarios"
COMPLETE_FILE = "espacios_comunitarios.csv"
ROWS_IN_FILE = 14
INCOMPLETE_FILE = "espacios_sin_coordenadas.csv"
ROWS_WITHOUT_COORDINATES = 2

sc = Scenario(
    id="panel_cartografia_importa_y_georreferencia",
    goal=(
        "Quien edita crea una cartografía, importa una planilla de espacios comunitarios y la georreferencia por sus "
        "columnas de latitud y longitud; después repite la carga con una planilla que tiene filas sin coordenadas y "
        "tiene que enterarse de cuántas quedaron fuera."
    ),
    accounts=["editor"],
)
title = sc.display_name("Relevamiento de espacios comunitarios")

with sc.as_user("editor") as editor:
    load_georeferenced_cartography(editor, title, DATASET_NAME, dataset_path(COMPLETE_FILE))
    editor.expect_georeferenced(ROWS_IN_FILE)
    editor.snap(
        "georreferenciada_completa",
        focus="both",
        expect=["El panel informa que el dataset está georreferenciado y cuántas filas se ubicaron"],
        must_not=["El panel informa filas omitidas en una planilla que tiene todas las coordenadas"],
        appraise=[
            "Para quien terminó de georreferenciar, ¿el mensaje alcanza para saber que salió bien y qué sigue?",
            "¿Se entiende de dónde sale la cantidad de filas que se informa?",
        ],
    )
    delete_cartography(editor, title)

    load_georeferenced_cartography(editor, title, DATASET_NAME, dataset_path(INCOMPLETE_FILE))
    editor.expect_georeferenced(ROWS_IN_FILE - ROWS_WITHOUT_COORDINATES, ROWS_WITHOUT_COORDINATES)
    editor.snap(
        "georreferenciada_con_omitidas",
        focus="both",
        expect=["El panel informa cuántas filas se ubicaron y cuántas se omitieron"],
        appraise=[
            "Quien cargó una planilla con filas sin coordenadas, ¿puede darse cuenta de cuáles quedaron fuera y por qué?",
            "¿El aviso de las filas omitidas se distingue de un error, o se lo puede pasar por alto?",
        ],
    )
    delete_cartography(editor, title)

sc.finish()
