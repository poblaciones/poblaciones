"""Lógica propia de los verbos de consulta: lectura de números y comprobaciones sobre la tabla de un indicador.

Los selectores se verifican contra el sitio, con los escenarios; aquí se prueba lo que no depende de él.
"""

import pytest

from adaptador.consulta import ConsultasDelVisor, decimal_of, digits_of, exact, number_of
from arturito.errors import AssertionFailed


class FakeText:
    def __init__(self, text):
        self.text = text

    def inner_text(self):
        return self.text


class FakeList:
    def __init__(self, items):
        self.items = items

    @property
    def first(self):
        return self.items[0]

    @property
    def last(self):
        return self.items[-1]

    def count(self):
        return len(self.items)

    def all(self):
        return list(self.items)


class FakeRow:
    def __init__(self, *cells):
        self.cells = [FakeText(cell) for cell in cells]

    def locator(self, selector):
        assert selector == "td"
        return FakeList(self.cells)


class FakePanel:
    def __init__(self, categories, totals):
        self.categories = categories
        self.totals = totals

    def locator(self, selector):
        if "tr.hand" in selector:
            return FakeList(self.categories)
        if "td.stats" in selector:
            return FakeList(self.totals)
        raise AssertionError("selector inesperado: %s" % selector)


class FakePage:
    def wait_for_timeout(self, milliseconds):
        return None


class FakeSession(ConsultasDelVisor):
    def __init__(self, panel):
        self.panel = panel
        self.page = FakePage()

    def indicator_panel(self, name):
        return self.panel

    def _run_check(self, name, description, check):
        check()


def panel_of(category_values, total=None):
    categories = [FakeRow("color", "rango", value) for value in category_values]
    totals = []
    if total is not None:
        totals.append(FakeRow("17", total))
    return FakePanel(categories, totals)


@pytest.mark.parametrize(
    "text, digits",
    [("1.234", "1234"), (" 7,62 % ", "762"), ("sin cifras", ""), ("", "")],
)
def test_digits_of(text, digits):
    assert digits_of(text) == digits


def test_number_of_reads_thousands_separators():
    assert number_of("143.125") == 143125


def test_number_of_without_digits_is_zero():
    assert number_of("-") == 0


@pytest.mark.parametrize(
    "text, value",
    [
        ("7,62 %", 7.62),
        ("8,7", 8.7),
        ("23,46%", 23.46),
        ("1.234,5", 1234.5),
        ("7.6", 7.6),
        ("100.0", 100.0),
        ("0.5", 0.5),
        ("1.299", 1299),
        ("12.345.678", 12345678),
    ],
)
def test_decimal_of(text, value):
    assert decimal_of(text) == pytest.approx(value)


def test_decimal_of_fails_without_a_number():
    with pytest.raises(ValueError):
        decimal_of("sin dato")


def test_exact_does_not_match_a_longer_name():
    assert exact("Total").match("  Total ")
    assert not exact("Total").match("Total de hogares")


def test_category_numbers_reads_the_last_cell_of_each_row():
    session = FakeSession(panel_of(["10", "2.500", "-"], total="2.510"))
    assert session.category_numbers("indicador") == [10, 2500, 0]


def test_total_text_prefers_the_total_row():
    session = FakeSession(panel_of(["10", "20"], total=" 30 "))
    assert session.total_text("indicador") == "30"


def test_total_text_uses_the_only_category_when_there_is_no_total_row():
    session = FakeSession(panel_of(["8,73 %"]))
    assert session.total_text("indicador") == "8,73 %"


def test_total_text_fails_with_several_categories_and_no_total_row():
    session = FakeSession(panel_of(["10", "20"]))
    with pytest.raises(AssertionFailed):
        session.total_text("indicador")


def test_categories_add_up_to_the_total():
    session = FakeSession(panel_of(["10", "1.990", "500"], total="2.500"))
    session.expect_categories_add_up("indicador")


def test_categories_that_do_not_add_up_fail_with_both_numbers():
    session = FakeSession(panel_of(["10", "20"], total="31"))
    with pytest.raises(AssertionFailed, match="suman 30 y el total dice 31"):
        session.expect_categories_add_up("indicador")


def test_a_single_category_is_the_total_when_the_viewer_adds_no_total_row():
    session = FakeSession(panel_of(["10"]))
    session.expect_categories_add_up("indicador")


def test_a_single_category_must_match_an_existing_total_row():
    session = FakeSession(panel_of(["10"], total="12"))
    with pytest.raises(AssertionFailed, match="suman 10 y el total dice 12"):
        session.expect_categories_add_up("indicador")


def test_a_table_without_categories_fails():
    session = FakeSession(panel_of([]))
    with pytest.raises(AssertionFailed):
        session.expect_categories_add_up("indicador")


def test_settled_waits_until_two_reads_agree():
    readings = iter(["1", "12", "123", "123"])
    session = FakeSession(panel_of(["1"], total="1"))
    assert session._settled(lambda: next(readings)) == "123"


def test_expect_that_fails_with_the_detail():
    session = FakeSession(panel_of(["1"], total="1"))
    session.expect_that("se cumple", True)
    with pytest.raises(AssertionFailed, match="no se cumple. Se leyó 3"):
        session.expect_that("no se cumple", False, "Se leyó 3")
