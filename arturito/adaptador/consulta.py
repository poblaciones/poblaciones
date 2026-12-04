"""Verbos de consulta del visor: zonas, indicadores y sus tablas de estadísticas.

Los selectores se derivan de frontend/src/map. El visor solo tiene data-testid en la barra y en el selector
(app_patches/TESTIDS.md): el resto se ubica por clases y por el texto que ve la persona. Una corrección de selector
se hace aquí, una sola vez.
"""

import re

from arturito.errors import AssertionFailed

SELECTOR_PANEL = ".indicator-selector-wrapper"
SELECTOR_ROWS = f"{SELECTOR_PANEL} .indicator-item"
SELECTOR_GROUP_NAMES = f"{SELECTOR_PANEL} .source-header-text"
MULTISELECT_BUTTON = f"{SELECTOR_PANEL} button:has(i.fa-tasks)"

SUMMARY = "#panSummary"
ZONE_BLOCK = f"{SUMMARY} .clippingBlock"
ZONE_ELEMENTS = f"{ZONE_BLOCK} .clippingElement"
REMOVE_ZONE = 'button[title="Quitar zona seleccionada"]'
# Cada zona tiene su botón de quitar, con una sola zona y con varias; `.clippingElement` solo existe con varias.
ZONE_REMOVE_BUTTONS = f"{ZONE_BLOCK} {REMOVE_ZONE}"
SUMMARY_ROWS = f"{SUMMARY} .summaryRow"
METRIC_PANELS = f"{SUMMARY} .metricPanel"
PANEL_TITLE = "h4.title"
REMOVE_INDICATOR = 'button[title="Quitar indicador"]'

TABLE = "table.localTableCompact:has(td.statsHeader):visible"
TOTAL_ROW = f"{TABLE} tr:has(td.stats)"
CATEGORY_ROWS = f"{TABLE} tr.hand:has(td)"
METRIC_BUTTON = f"{TABLE} td.statsHeader.textRight button"
EDITIONS = ".sourceRow .exp-serie-item"
MENU = "ul.mp-menu:visible"

COUNT_SCRIPT = "([selector, expected]) => document.querySelectorAll(selector).length === expected"
LAYERS_IN_ADDRESS_SCRIPT = "() => location.hash.includes('/l=')"
WAIT_MS = 10000
# Los números del resumen se animan hasta su valor: se lee cuando dos lecturas seguidas coinciden.
NUMBER_SETTLE_MS = 500


def digits_of(text):
    return re.sub(r"[^0-9]", "", text)


def number_of(text):
    """Lee «1.234» como 1234; un texto sin cifras vale cero (una categoría sin elementos)."""
    digits = digits_of(text)
    if digits == "":
        return 0
    return int(digits)


def decimal_of(text):
    """Lee un decimal de la tabla: «7.6» (un decimal y punto, como escribe los porcentajes el visor) o «7,62 %».

    Un punto solo es separador de miles cuando agrupa de a tres cifras («1.299», «12.345.678»).
    """
    clean = text.replace("%", "").strip()
    if "," in clean:
        clean = clean.replace(".", "").replace(",", ".")
    if re.fullmatch(r"\d{1,3}(\.\d{3})+", clean):
        clean = clean.replace(".", "")
    return float(clean)


def exact(text):
    return re.compile(rf"^\s*{re.escape(text)}\s*$")


def with_optional_acronym(text):
    """El nombre, con una sigla entre paréntesis opcional: el sitio publica «Necesidades básicas insatisfechas (NBI)»."""
    return re.compile(rf"^\s*{re.escape(text)}(\s*\([^)]*\))?\s*$")


class ConsultasDelVisor:
    """Se mezcla con UserSession: usa su página, sus contadores y sus verificaciones."""

    def expect_that(self, description, holds, detail=""):
        """Deja constancia de una comprobación que calculó el escenario, como una suma o una comparación."""

        def verify():
            if not holds:
                raise AssertionFailed("%s. %s" % (description, detail))

        self._run_check("expect_that", description, verify)

    # ── Zonas ──────────────────────────────────────────────────────────────────

    def filter_groups(self):
        """Los grupos de delimitaciones que lista «Filtrar»: encabezados plegables, no tarjetas.

        Se lee el texto del DOM y no el renderizado: la hoja de estilos muestra los encabezados en mayúsculas.
        """
        names = self.page.locator(SELECTOR_GROUP_NAMES)
        names.first.wait_for(state="visible", timeout=WAIT_MS)
        return [text.strip() for text in names.all_text_contents()]

    def expect_filter_group(self, name):
        self._run_check(
            "expect_filter_group",
            "el panel Filtrar ofrece el grupo «%s»" % name,
            lambda: self._require_group(name),
        )

    def _require_group(self, name):
        groups = self.filter_groups()
        if name not in groups:
            raise AssertionFailed("El panel Filtrar no ofrece el grupo «%s»; ofrece: %s." % (name, ", ".join(groups)))

    def _wait_for_selector_row(self, name):
        """La fila con ese nombre exacto, esperada: la búsqueda local responde con una demora variable.

        El subtítulo de la fila no sirve para distinguir homónimos: en las delimitaciones agrupadas por padre muestra
        solo el padre («Chubut»), no el tipo. Por eso las zonas se buscan dentro de su delimitación, donde el nombre es
        único, y si aun así hay dos filas se informa en lugar de elegir una.
        """
        by_name = self.page.locator(SELECTOR_ROWS).filter(has=self.page.locator(".indicator-name", has_text=exact(name)))
        self._run_check(
            "expect_offered",
            "el panel ofrece «%s»" % name,
            lambda: by_name.first.wait_for(state="visible", timeout=WAIT_MS),
        )
        if by_name.count() > 1:
            subtitles = [text.strip() for text in by_name.locator(".indicator-meta").all_text_contents()]
            raise AssertionFailed("Hay %s filas llamadas «%s». Subtítulos: %s." % (by_name.count(), name, subtitles))
        return by_name.first

    def _click_selector_row(self, name, description):
        row = self._wait_for_selector_row(name)
        row.click()
        self.counters["clicks"] += 1
        self._logged(description)
        self.wait_idle()

    def enter_delimitation(self, name):
        """Entra a una delimitación del listado de «Filtrar»: el panel pasa a mostrar sus zonas."""
        self._click_selector_row(name, "click en la delimitación «%s»" % name)

    def choose_zone(self, name):
        """Elige una zona entre las que ofrece el panel y cierra el panel si no se cerró solo."""
        self._click_selector_row(name, "click en la zona «%s»" % name)
        if self.locator("selector.panel").count() > 0:
            self.close_selector()
        self.expect_zone(name)

    def select_zone(self, delimitation, search, name):
        """Abre «Filtrar», entra a la delimitación, busca por texto y elige la zona."""
        self.open_filter()
        self.enter_delimitation(delimitation)
        self.type_search("selector.texto", search)
        self.choose_zone(name)

    def add_zone(self, delimitation, search, name):
        """Suma una zona de la delimitación con la selección múltiple, sin perder las que ya estaban."""
        self.open_filter()
        self.enter_delimitation(delimitation)
        self.type_search("selector.texto", search)
        self._activate_multiselect()
        self._click_selector_row(name, "click en la zona «%s»" % name)
        self.close_selector()
        self.expect_zone(name)

    def _activate_multiselect(self):
        button = self.page.locator(MULTISELECT_BUTTON).first
        button.wait_for(state="visible", timeout=WAIT_MS)
        if button.get_attribute("aria-pressed") != "true":
            button.click()
            self.counters["clicks"] += 1
            self._logged("click en la selección múltiple")
        if button.get_attribute("aria-pressed") != "true":
            raise AssertionFailed("El botón de selección múltiple no quedó activado tras el clic.")

    def expect_zone(self, name):
        self._run_check(
            "expect_zone",
            "el resumen muestra la zona «%s»" % name,
            lambda: self.page.locator(ZONE_BLOCK).filter(has_text=name).first.wait_for(state="visible", timeout=WAIT_MS),
        )

    def expect_zone_count(self, count):
        self._run_check(
            "expect_zone_count",
            "el resumen muestra %s zonas" % count,
            lambda: self.page.wait_for_function(COUNT_SCRIPT, arg=[ZONE_REMOVE_BUTTONS, count], timeout=WAIT_MS),
        )

    def remove_zone(self, name):
        elements = self.page.locator(ZONE_ELEMENTS).filter(has_text=name)
        if elements.count() > 0:
            button = elements.first.locator(REMOVE_ZONE)
        else:
            button = self.page.locator(ZONE_BLOCK).filter(has_text=name).locator(REMOVE_ZONE)
        if button.count() == 0:
            raise AssertionFailed("El resumen no muestra una zona «%s» para quitar." % name)
        button.first.click()
        self.counters["clicks"] += 1
        self._logged("click en quitar la zona «%s»" % name)
        self.wait_idle()

    def inhabitants(self):
        """Los habitantes de la zona o zonas elegidas, leídos cuando el número dejó de animarse."""
        row = self.page.locator(SUMMARY_ROWS).filter(has_text="Habitantes").first
        row.wait_for(state="visible", timeout=WAIT_MS)
        digits = self._settled(lambda: digits_of(row.inner_text()))
        if digits == "":
            raise AssertionFailed("El resumen no muestra la cantidad de habitantes de la zona.")
        return int(digits)

    def _settled(self, read):
        previous = None
        current = read()
        while current != previous:
            previous = current
            self.page.wait_for_timeout(NUMBER_SETTLE_MS)
            current = read()
        return current

    # ── Indicadores y tablas ───────────────────────────────────────────────────

    def add_indicator(self, category, search, name):
        """Entra a la categoría de «Explorar», busca dentro de ella y agrega el indicador de ese nombre exacto.

        En el visor del sitio completo la búsqueda de «Explorar» es local a la categoría abierta: por eso se la pide.
        """
        self.open_explorer()
        self.enter_category(category)
        self._search_and_add_indicator(search, name)

    def add_indicator_by_search(self, search, name):
        """Busca desde la raíz de «Explorar», como en el mapa de una sola cartografía, que no se organiza en categorías."""
        self.open_explorer()
        self._search_and_add_indicator(search, name)

    def _search_and_add_indicator(self, search, name):
        self.type_search("selector.texto", search)
        names = self.page.locator(".indicator-name", has_text=with_optional_acronym(name))
        row = self.locator("selector.indicador").filter(has=names).first
        self._run_check(
            "expect_offered",
            "la búsqueda «%s» ofrece el indicador «%s»" % (search, name),
            lambda: row.wait_for(state="visible", timeout=WAIT_MS),
        )
        row.click()
        self.counters["clicks"] += 1
        self._logged("click en el indicador «%s»" % name)
        self.expect_absent("selector.panel")
        self.expect_indicator_panel(name)
        self.wait_idle()

    def indicator_panel(self, name):
        title = self.page.locator(PANEL_TITLE, has_text=name)
        return self.page.locator(METRIC_PANELS).filter(has=title).first

    def expect_indicator_panel(self, name):
        self._run_check(
            "expect_indicator_panel",
            "el resumen muestra un panel del indicador «%s»" % name,
            lambda: self.indicator_panel(name).wait_for(state="visible", timeout=WAIT_MS),
        )

    def expect_indicator_count(self, count):
        self._run_check(
            "expect_indicator_count",
            "el resumen muestra %s indicadores" % count,
            lambda: self.page.wait_for_function(COUNT_SCRIPT, arg=[METRIC_PANELS, count], timeout=WAIT_MS),
        )

    def remove_indicator(self, name):
        self.indicator_panel(name).locator(REMOVE_INDICATOR).click()
        self.counters["clicks"] += 1
        self._logged("click en quitar el indicador «%s»" % name)
        self.wait_idle()

    def category_numbers(self, name):
        """Lo que muestra la última columna de cada categoría de la tabla, como número."""
        rows = self.indicator_panel(name).locator(CATEGORY_ROWS)
        return [number_of(row.locator("td").last.inner_text()) for row in rows.all()]

    def total_text(self, name):
        """El renglón que reúne todo el recorte. Con una sola categoría el visor no agrega «Total», por diseño."""
        panel = self.indicator_panel(name)
        total = panel.locator(TOTAL_ROW)
        if total.count() > 0:
            return total.last.locator("td").last.inner_text().strip()
        categories = panel.locator(CATEGORY_ROWS)
        if categories.count() != 1:
            raise AssertionFailed("La tabla de «%s» no muestra «Total» y tampoco tiene una única categoría." % name)
        return categories.first.locator("td").last.inner_text().strip()

    def expect_categories_add_up(self, name):
        """En la medida «Cantidad», las categorías suman el renglón «Total».

        Con una sola categoría el visor no agrega «Total» (por diseño): esa categoría es el total y la comprobación
        se cumple. Una edición puede tener menos categorías que otra en la misma zona.
        """

        def verify():
            numbers, total_text = self._settled(lambda: (self.category_numbers(name), self.total_text(name)))
            total = number_of(total_text)
            if len(numbers) == 0:
                raise AssertionFailed("La tabla de «%s» no tiene categorías para comparar con el total." % name)
            if sum(numbers) != total:
                raise AssertionFailed("En «%s» las categorías suman %s y el total dice %s." % (name, sum(numbers), total))

        self._run_check("expect_categories_add_up", "las categorías de «%s» suman su total" % name, verify)

    def set_metric(self, name, metric):
        panel = self.indicator_panel(name)
        panel.locator(METRIC_BUTTON).first.click()
        self.counters["clicks"] += 1
        self._logged("click en la medida de «%s»" % name)
        self.page.locator(MENU).first.wait_for(state="visible", timeout=WAIT_MS)
        self.page.locator(f"{MENU} a").filter(has_text=metric).first.click()
        self.page.locator(MENU).first.wait_for(state="hidden", timeout=WAIT_MS)
        self.wait_idle()

    def metric_value(self, name, metric):
        """Cambia la tabla a esa medida y lee el renglón del total."""
        self.set_metric(name, metric)
        return self._settled(lambda: self.total_text(name))

    def editions(self, name):
        texts = self.indicator_panel(name).locator(EDITIONS).all_inner_texts()
        return [text.strip() for text in texts]

    def set_edition(self, name, edition):
        options = self.indicator_panel(name).locator(EDITIONS).filter(has_text=edition)
        if options.count() == 0:
            raise AssertionFailed("El indicador «%s» no ofrece la edición %s." % (name, edition))
        options.first.click()
        self.counters["clicks"] += 1
        self._logged("click en la edición %s de «%s»" % (edition, name))
        self.wait_idle()

    def toggle_category(self, name, category):
        """Un clic sobre una categoría de la tabla la oculta del mapa; otro la restituye."""
        rows = self.indicator_panel(name).locator(CATEGORY_ROWS).filter(has_text=category)
        if rows.count() == 0:
            raise AssertionFailed("La tabla de «%s» no tiene la categoría «%s»." % (name, category))
        rows.first.click()
        self.counters["clicks"] += 1
        self._logged("click en la categoría «%s» de «%s»" % (category, name))
        self.wait_idle()

    # ── Vistas compartibles ────────────────────────────────────────────────────

    def view_address_with_indicators(self):
        """La dirección de la vista, una vez que registra los indicadores abiertos (el visor la actualiza con demora)."""
        self.page.wait_for_function(LAYERS_IN_ADDRESS_SCRIPT, timeout=WAIT_MS)
        return self.page.url

    def open_view(self, address):
        """Abre una dirección copiada de otra sesión y espera a que el visor esté en pie."""
        self.goto_href(address)
        self.expect_visible("barra.explorar")
        self.wait_idle()
