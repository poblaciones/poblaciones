"""Ubicación de las planillas de ejemplo que usan los escenarios de carga."""

from pathlib import Path

DATASETS_DIRECTORY = Path(__file__).resolve().parent.parent / "datasets" / "poblaciones"


def dataset_path(file_name):
    path = DATASETS_DIRECTORY / file_name
    if not path.is_file():
        raise FileNotFoundError("No existe la planilla de ejemplo %s." % path)
    return path
