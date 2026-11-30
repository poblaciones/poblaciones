"""Pruebas del adaptador de Poblaciones que no necesitan el sitio."""

import configparser
import sys
from pathlib import Path

import pytest

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from adaptador import APPLICATION
from adaptador.application import welcome_cookies
from adaptador.session import refuse_unless_test_account
from arturito.config import Account, Secret
from arturito.errors import ConfigError, GuardError


def parser_with(section_text):
    parser = configparser.ConfigParser(interpolation=None)
    parser.read_string(section_text)
    return parser


def test_settings_have_usable_defaults():
    settings = APPLICATION.read_settings(parser_with(""), Path("."))
    assert settings["show_welcome"] == False
    assert settings["indicator"] != ""
    assert settings["place"] != ""


def test_an_unclear_answer_about_the_welcome_is_a_config_error():
    with pytest.raises(ConfigError):
        APPLICATION.read_settings(parser_with("[poblaciones]\nshow_welcome = quizás\n"), Path("."))


def test_a_real_looking_account_is_refused():
    account = Account(alias="editor", user="persona@conicet.gov.ar", password=Secret("x"))
    with pytest.raises(GuardError):
        refuse_unless_test_account(account)


def test_a_reserved_domain_account_is_accepted():
    refuse_unless_test_account(Account(alias="editor", user="arturito@example.org", password=Secret("x")))


def test_the_routes_cover_the_viewer_and_the_login():
    routes = APPLICATION.routes()
    assert routes["visor"] == "/map/"
    assert routes["ingreso"] == "/cr/#/signin"


def test_welcome_cookies_are_scoped_to_the_site():
    for cookie in welcome_cookies("http://localhost:8000"):
        assert cookie["url"] == "http://localhost:8000"
