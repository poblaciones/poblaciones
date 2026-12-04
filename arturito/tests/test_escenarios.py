"""Los escenarios solo llaman verbos que existen y llevan por id el nombre de su archivo.

Esta prueba atrapa un verbo mal escrito sin necesidad de un sitio; no reemplaza correr el escenario.
"""

import ast
from pathlib import Path

import pytest

from adaptador.session import PoblacionesSession

SCENARIOS_DIRECTORY = Path(__file__).resolve().parent.parent / "scenarios"
SCENARIO_FILES = sorted(SCENARIOS_DIRECTORY.glob("*.py"))
NEW_SCENARIOS = (
    "visor_zona_por_filtro",
    "visor_indicador_categorias_y_ediciones",
    "visor_medidas_coherentes",
    "visor_indicadores_y_ubicaciones",
    "visor_enlace_reproduce_la_vista",
    "panel_cartografia_importa_y_georreferencia",
    "panel_publicacion_y_mapa_publico",
)


def parse(path):
    return ast.parse(path.read_text(encoding="utf-8"), filename=str(path))


def session_names(tree):
    """Los nombres que el escenario liga a una sesión con `with sc.as_user(...) as nombre`."""
    names = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.With):
            for item in node.items:
                if isinstance(item.optional_vars, ast.Name) and isinstance(item.context_expr, ast.Call):
                    function = item.context_expr.func
                    if isinstance(function, ast.Attribute) and function.attr in ("as_user", "as_anonymous"):
                        names.add(item.optional_vars.id)
    return names


def verbs_used(tree, names):
    verbs = set()
    for node in ast.walk(tree):
        if isinstance(node, ast.Attribute) and isinstance(node.value, ast.Name) and node.value.id in names:
            verbs.add(node.attr)
    return verbs


def scenario_id(tree):
    for node in ast.walk(tree):
        if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "Scenario":
            for keyword in node.keywords:
                if keyword.arg == "id":
                    return keyword.value.value
    raise AssertionError("El escenario no declara su id.")


@pytest.mark.parametrize("path", SCENARIO_FILES, ids=lambda path: path.stem)
def test_every_verb_exists(path):
    tree = parse(path)
    missing = sorted(verb for verb in verbs_used(tree, session_names(tree)) if not hasattr(PoblacionesSession, verb))
    assert missing == []


@pytest.mark.parametrize("path", SCENARIO_FILES, ids=lambda path: path.stem)
def test_the_id_is_the_file_name(path):
    assert scenario_id(parse(path)) == path.stem


@pytest.mark.parametrize("name", NEW_SCENARIOS)
def test_the_new_scenarios_are_present(name):
    assert (SCENARIOS_DIRECTORY / (name + ".py")).is_file()
