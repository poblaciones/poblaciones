"""Lógica propia de los verbos de carga y planillas de ejemplo de los escenarios."""

import csv

import pytest

from adaptador.carga import georeference_counts
from adaptador.datos import dataset_path

COORDINATE_COLUMNS = ("Latitud", "Longitud")


def read_rows(file_name):
    with dataset_path(file_name).open(encoding="utf-8", newline="") as stream:
        return list(csv.DictReader(stream))


def test_georeference_counts_with_omitted_rows():
    assert georeference_counts("Georreferenciado. Filas georreferenciadas: 12. Filas omitidas: 2.") == (12, 2)


def test_georeference_counts_without_omitted_rows():
    assert georeference_counts("Filas georreferenciadas: 14.") == (14, 0)


def test_georeference_counts_is_none_when_the_panel_does_not_report_them():
    assert georeference_counts("Estado actual: Sin georreferenciar.") is None


def test_the_complete_file_has_every_coordinate():
    rows = read_rows("espacios_comunitarios.csv")
    assert len(rows) == 14
    for row in rows:
        for column in COORDINATE_COLUMNS:
            assert row[column] != ""


def test_the_incomplete_file_differs_only_in_two_rows_without_coordinates():
    complete = read_rows("espacios_comunitarios.csv")
    incomplete = read_rows("espacios_sin_coordenadas.csv")
    assert len(incomplete) == len(complete)
    without_coordinates = [row for row in incomplete if row["Latitud"] == "" and row["Longitud"] == ""]
    assert len(without_coordinates) == 2
    for complete_row, incomplete_row in zip(complete, incomplete):
        assert complete_row["Nombre"] == incomplete_row["Nombre"]


def test_a_missing_dataset_is_reported():
    with pytest.raises(FileNotFoundError):
        dataset_path("no_existe.csv")
