"""Calcula la silueta y los vecinos de un lote de lugares.

Entrada (archivo JSON): {"targets": [id], "neighbor_ids": [id], "background_ids": [id],
                         "shapes": {id: wkt}, "is_country": bool}
Salida (archivo JSON): {id: {"outline": path, "neighbors": [[id, path]], "background": path, "closest": [id]}}
"""

import json
import math
import sys

from shapely import wkt
from shapely.geometry import box
from shapely.strtree import STRtree

SIDE = 400
MARGIN = 1.5
COUNTRY_MARGIN = 1.04
CLOSEST_COUNT = 6


def frame_of(shape, margin):
    west, south, east, north = shape.bounds
    center_x = (west + east) / 2
    center_y = (south + north) / 2
    flattening = math.cos(math.radians(center_y))
    # El círculo contiene la diagonal del lugar y deja ver a los que lo rodean.
    radius = math.hypot((east - west) * flattening, north - south) / 2 * margin
    return center_x, center_y, flattening, radius


def to_screen(x, y, frame):
    center_x, center_y, flattening, radius = frame
    return (round((x - center_x) * flattening / radius * SIDE / 2 + SIDE / 2),
            round((center_y - y) / radius * SIDE / 2 + SIDE / 2))


def ring_path(ring, frame):
    points = []
    for x, y in ring.coords[:-1]:
        point = to_screen(x, y, frame)
        if len(points) == 0 or point != points[-1]:
            points.append(point)
    path = ''
    if len(points) > 2:
        steps = []
        for previous, current in zip(points, points[1:]):
            steps.append(f'{current[0] - previous[0]} {current[1] - previous[1]}')
        path = f'M{points[0][0]} {points[0][1]}l' + ' '.join(steps).replace(' -', '-') + 'z'
    return path


def path_of(shape, frame):
    center_x, center_y, flattening, radius = frame
    window = box(center_x - radius * 1.05 / flattening, center_y - radius * 1.05,
                 center_x + radius * 1.05 / flattening, center_y + radius * 1.05)
    visible = shape.intersection(window).simplify(radius / SIDE * 5)
    # Un recinto menor que un punto de la pantalla no se dibuja.
    minimum_area = (radius / SIDE * 5) ** 2 / flattening
    path = ''
    for part in getattr(visible, 'geoms', [visible]):
        if part.geom_type == 'Polygon' and part.area > minimum_area:
            path += ring_path(part.exterior, frame)
    return path


def window_of(frame):
    center_x, center_y, flattening, radius = frame
    return box(center_x - radius / flattening, center_y - radius, center_x + radius / flattening, center_y + radius)


def paths_in_window(ids, shapes, tree, frame, skip):
    paths = []
    for position in tree.query(window_of(frame), predicate='intersects'):
        identifier = ids[position]
        if identifier != skip:
            path = path_of(shapes[identifier], frame)
            if path != '':
                paths.append([identifier, path])
    return paths


def closest_to(target, ids, shapes, centroids):
    """Primero los que limitan y después los más cercanos por centro."""
    border = shapes[target].buffer(0.001)
    center = centroids[target]
    candidates = [identifier for identifier in ids if identifier != target]
    candidates.sort(key=lambda identifier: (center.distance(centroids[identifier])))
    nearby = candidates[:40]
    nearby.sort(key=lambda identifier: (not border.intersects(shapes[identifier]),
                                        center.distance(centroids[identifier])))
    return nearby[:CLOSEST_COUNT]


def calculate(data):
    shapes = {}
    for identifier, text in data['shapes'].items():
        shapes[int(identifier)] = wkt.loads(text).buffer(0)
    neighbor_ids = [identifier for identifier in data['neighbor_ids'] if identifier in shapes]
    background_ids = [identifier for identifier in data['background_ids'] if identifier in shapes]
    centroids = {identifier: shapes[identifier].centroid for identifier in shapes}
    neighbor_tree = STRtree([shapes[identifier] for identifier in neighbor_ids])
    background_tree = STRtree([shapes[identifier] for identifier in background_ids])

    margin = MARGIN
    if data['is_country']:
        margin = COUNTRY_MARGIN

    result = {}
    for target in data['targets']:
        if target in shapes:
            frame = frame_of(shapes[target], margin)
            background = ''
            for _, path in paths_in_window(background_ids, shapes, background_tree, frame, None):
                background += path
            result[target] = {
                'outline': path_of(shapes[target], frame),
                'neighbors': paths_in_window(neighbor_ids, shapes, neighbor_tree, frame, target),
                'background': background,
                'closest': closest_to(target, neighbor_ids, shapes, centroids),
            }
    return result


def main():
    with open(sys.argv[1], encoding='utf-8') as file:
        data = json.load(file)
    with open(sys.argv[2], 'w', encoding='utf-8') as file:
        json.dump(calculate(data), file, separators=(',', ':'))


if __name__ == '__main__':
    main()
