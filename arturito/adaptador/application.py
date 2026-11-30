"""Lo que Arturito necesita saber de Poblaciones antes de abrir la primera página."""

from pathlib import Path

from arturito import Application
from arturito.config import read_value
from arturito.errors import ConfigError

from .session import PoblacionesSession

FOLDER = Path(__file__).parent
# El visor muestra la bienvenida hasta que el contador de la cookie llega a este valor (map/classes/Tutorial.js).
WELCOME_SHOWN_LIMIT = "3"
DEFAULT_INDICATOR = "Necesidades básicas insatisfechas"
DEFAULT_PLACE = "Tandil"


class PoblacionesApplication(Application):
    title = "Poblaciones"
    session_class = PoblacionesSession
    routes_file = FOLDER / "routes.yaml"
    doctor_path = "/map/"
    instrumentation_missing_causes = (
        "Revise que el sitio tenga compilada una versión del frontend con los data-testid (ver app_patches/TESTIDS.md)."
    )

    def read_settings(self, parser, root_dir):
        return {
            "show_welcome": parse_yes_no(read_value(parser, "poblaciones", "show_welcome", "no")),
            "indicator": read_value(parser, "poblaciones", "indicator", DEFAULT_INDICATOR),
            "place": read_value(parser, "poblaciones", "place", DEFAULT_PLACE),
        }

    def prepare_context(self, context, config):
        context.add_init_script(path=str(FOLDER / "bridge.js"))
        if config.extra["show_welcome"] == False:
            context.add_cookies(welcome_cookies(config.base_url))


def parse_yes_no(text):
    answer = text.strip().lower()
    if answer in ("si", "sí", "yes", "true", "1"):
        return True
    if answer in ("no", "false", "0"):
        return False
    raise ConfigError("show_welcome en [poblaciones] debe ser «si» o «no» (se recibió '%s')." % text)


def welcome_cookies(base_url):
    return [
        {"name": "mapsTutorial", "value": "true", "url": base_url},
        {"name": "mapsTutorialTimes", "value": WELCOME_SHOWN_LIMIT, "url": base_url},
    ]


APPLICATION = PoblacionesApplication()
