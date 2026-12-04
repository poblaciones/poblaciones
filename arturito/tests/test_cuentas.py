"""Guarda de cuentas de prueba: solo se ingresa con direcciones que ninguna persona ajena pueda tener."""

from types import SimpleNamespace

import pytest

from adaptador.session import is_own_test_address, refuse_unless_test_account
from arturito.errors import GuardError

SITE_HOST = "next.poblaciones.org"


def account(email):
    return SimpleNamespace(alias="editor", user=email)


@pytest.mark.parametrize(
    "email",
    [
        "arturito.editor@poblaciones.org",
        "ARTURITO.Editor@Poblaciones.org",
        "arturito.editor@next.poblaciones.org",
    ],
)
def test_own_test_addresses_are_accepted(email):
    assert is_own_test_address(email, SITE_HOST)


@pytest.mark.parametrize(
    "email",
    [
        "editor@poblaciones.org",
        "maria@poblaciones.org",
        "arturito.editor@otrositio.org",
        "arturito.editor@evilpoblaciones.org",
        "arturito.editor@org",
        "arturito.editor",
        "",
    ],
)
def test_other_addresses_are_refused(email):
    assert is_own_test_address(email, SITE_HOST) == False


def test_without_a_site_there_is_no_own_domain():
    assert is_own_test_address("arturito.editor@poblaciones.org", None) == False
    assert is_own_test_address("arturito.editor@poblaciones.org", "localhost") == False


def test_reserved_domains_need_no_site():
    refuse_unless_test_account(account("arturito.editor@example.org"), None)


def test_own_address_passes_the_guard():
    refuse_unless_test_account(account("arturito.editor@poblaciones.org"), SITE_HOST)


def test_a_real_looking_address_is_refused_with_an_explanation():
    with pytest.raises(GuardError, match="maria@poblaciones.org"):
        refuse_unless_test_account(account("maria@poblaciones.org"), SITE_HOST)
