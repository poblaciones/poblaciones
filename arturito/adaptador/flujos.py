"""Recorridos del panel que comparten varios escenarios."""

LATITUDE_COLUMN = "Latitud"
LONGITUDE_COLUMN = "Longitud"


def load_imported_cartography(user, title, dataset_name, csv_path):
    """Crea una cartografía con un dataset importado desde una planilla, sin georreferenciarlo.

    Empieza eliminando una cartografía del mismo título que haya quedado de una corrida interrumpida.
    """
    with user.task("Alta de la cartografía y de su dataset"):
        user.open_cartographies()
        user.delete_leftovers(title)
        user.create_cartography(title)
        user.create_dataset(dataset_name)
    with user.task("Importación de la planilla"):
        user.import_file(csv_path)


def load_georeferenced_cartography(user, title, dataset_name, csv_path):
    """Crea una cartografía con un dataset importado desde una planilla y lo georreferencia por Latitud y Longitud.

    Empieza eliminando una cartografía del mismo título que haya quedado de una corrida interrumpida.
    """
    load_imported_cartography(user, title, dataset_name, csv_path)
    with user.task("Georreferenciación"):
        user.georeference(LATITUDE_COLUMN, LONGITUDE_COLUMN)


def delete_cartography(user, title):
    """Deja el sitio como estaba, por la interfaz."""
    with user.task("Eliminación de la cartografía de la prueba"):
        user.open_cartographies()
        user.delete_cartography(title)
