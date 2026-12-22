"""Lógica propia de los verbos de edición y planillas de ejemplo de los escenarios de edición."""

import csv
import struct
from types import SimpleNamespace

import pytest
from arturito.errors import AssertionFailed

from adaptador.datos import dataset_path
from adaptador.edicion import EdicionDeColumnas
from adaptador.etiquetas import EtiquetasDeValores
from adaptador.georreferenciacion import GeorreferenciaConErrores
from adaptador.identificacion import TAG, IdentificacionDelMarcador
from adaptador.session import PoblacionesSession

MIXINS = (EdicionDeColumnas, EtiquetasDeValores, GeorreferenciaConErrores, IdentificacionDelMarcador)


def read_rows(file_name):
    with dataset_path(file_name).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def test_the_session_mixes_in_every_editing_module():
    for mixin in MIXINS:
        assert issubclass(PoblacionesSession, mixin)


def test_the_editing_modules_do_not_override_each_other():
    seen = {}
    for mixin in MIXINS:
        for name, value in vars(mixin).items():
            if callable(value) and not name.startswith("__"):
                assert name not in seen, "%s está en %s y en %s" % (name, seen.get(name), mixin.__name__)
                seen[name] = mixin.__name__


def test_the_error_file_has_exactly_the_two_problematic_rows():
    rows = read_rows("espacios_con_errores.csv")
    assert len(rows) == 14
    problematic = [row["Nombre"] for row in rows if row["Latitud"] == "" or abs(float(row["Latitud"])) > 90]
    assert problematic == ["Club Unión Barrial", "Salón Vecinal Las Lomas"]


def test_the_error_file_differs_from_the_complete_one_only_in_those_rows():
    complete = read_rows("espacios_comunitarios.csv")
    errors = read_rows("espacios_con_errores.csv")
    changed = [after["Nombre"] for before, after in zip(complete, errors) if before != after]
    assert changed == ["Club Unión Barrial", "Salón Vecinal Las Lomas"]


def test_the_provinces_file_has_one_wrong_code():
    rows = read_rows("provincias_con_codigo_erroneo.csv")
    codes = {row["Provincia"]: row["Codigo"] for row in rows}
    assert codes == {"Chubut": "26", "Santa Cruz": "78", "Río Negro": "62", "Neuquén": "58", "Tierra del Fuego": "99"}


def test_the_icon_is_a_64_by_64_png():
    data = dataset_path("icono_rombo.png").read_bytes()
    assert data[:8] == b"\x89PNG\r\n\x1a\n"
    width, height = struct.unpack(">II", data[16:24])
    assert (width, height) == (64, 64)


def test_the_text_column_has_the_five_values_the_scenarios_expect():
    values = {row["Tipo"] for row in read_rows("espacios_comunitarios.csv")}
    assert values == {"Comedor", "Biblioteca popular", "Club de barrio", "Salón comunitario", "Centro de jubilados"}


def test_the_occurrences_are_read_by_original_text_and_last_cell():
    session = SimpleNamespace(category_rows=lambda: ["1 | Comedor | 4", "2 | Biblioteca popular | 2"])
    assert EtiquetasDeValores.category_occurrences(session) == {"Comedor": "4", "Biblioteca popular": "2"}


def test_find_variable_returns_the_only_match():
    session = SimpleNamespace(column_names=lambda: ["Nombre", "Personas_por_semana", "Latitud"])
    assert EdicionDeColumnas.find_variable(session, "Personas") == "Personas_por_semana"


@pytest.mark.parametrize("names", [["Nombre", "Latitud"], ["Personas_a", "Personas_b"]])
def test_find_variable_fails_without_exactly_one_match(names):
    session = SimpleNamespace(column_names=lambda: names)
    with pytest.raises(AssertionFailed):
        EdicionDeColumnas.find_variable(session, "Personas")


def test_the_icon_tag_is_read_from_the_picker_text():
    assert TAG.search("Seleccione un ícono Tag: mp-bank copiar").group(1) == "mp-bank"
    assert TAG.search("Seleccione un ícono") is None
