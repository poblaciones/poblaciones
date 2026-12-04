"""Verbos del panel de carga: cartografías, datasets, importación, georreferenciación y publicación.

Los selectores se derivan de frontend/src/backoffice. El panel no tiene data-testid: se ubica por el texto y los
íconos que ve la persona. Una corrección de selector se hace aquí, una sola vez.
"""

import re

from arturito.errors import AssertionFailed

LIST_ROWS = "tr.md-table-row"
DELETE_ACTION = 'button[title="Eliminar"]'
DIALOG = ".md-dialog:visible"
# Las solapas con ruta (md-sync-route) son enlaces <a>; las demás, <button>: ambas llevan la clase md-button.
TABS = ".md-tabs-navigation .md-button"
ACTIVE_TAB = ".md-tabs-navigation .md-button.md-active"
# Las opciones del desplegable son <li class="md-menu-item">; solo hay una lista visible a la vez.
SELECT_OPTIONS = ".md-menu-item:visible"
CARTOGRAPHY_TITLE = "#topBar .titleBox input"
TOP_BAR_ACTIONS = ".cartographyActions"
NEWS_NOTICE = ".content-wizard--dark .closeButton"
UPLOAD_INPUT = "input.dz-hidden-input"
# Con el archivo subido el diálogo ofrece «Quitar», un botón de ícono «close»; un .csv no muestra «Dataset: …».
UPLOAD_REMOVE_BUTTON = "button.md-icon-button"
CLOSE_ICON = re.compile(r"^\s*close\s*$")
WIZARD_DONE_IMAGE = "img[alt='Listo']"
CARTOGRAPHY_ADDRESS = re.compile(r"/cartographies/(\d+)")
ROWS_WITH_TITLE_SCRIPT = """([title, maximum]) =>
    Array.from(document.querySelectorAll('tr.md-table-row')).filter((row) => row.textContent.includes(title)).length <= maximum
"""
WIZARD_END_SCRIPT = f"""
() => document.querySelector("{WIZARD_DONE_IMAGE}") !== null || Array.from(document.querySelectorAll('.md-dialog button')).some(
    (button) => button.offsetParent !== null && /Continuar/.test(button.textContent))
"""
# El texto se lee ya renderizado: la hoja de estilos puede cambiar mayúsculas y minúsculas.
GEOREFERENCED = re.compile(r"Filas georreferenciadas: (\d+)\.", re.IGNORECASE)
OMITTED = re.compile(r"Filas omitidas: (\d+)\.", re.IGNORECASE)

WAIT_MS = 10000
UPLOAD_TIMEOUT_MS = 60000
WIZARD_TIMEOUT_MS = 120000
OPEN_ATTEMPTS = 120
OPEN_POLL_MS = 500
DELETE_LIMIT = 5
# El asistente de novedades aparece un instante después de cargar la lista, no antes.
NEWS_NOTICE_DELAY_MS = 1500


def exact(text):
    return re.compile(rf"^\s*{re.escape(text)}\s*$")


def starts_with(text):
    return re.compile(rf"^\s*{re.escape(text)}")


def georeference_counts(text):
    """(filas georreferenciadas, filas omitidas) según el mensaje del panel; None si no lo muestra."""
    georeferenced = GEOREFERENCED.search(text)
    if georeferenced is None:
        return None
    omitted = OMITTED.search(text)
    if omitted is None:
        return int(georeferenced.group(1)), 0
    return int(georeferenced.group(1)), int(omitted.group(1))


class CargaDeCartografias:
    """Se mezcla con UserSession: usa su página, sus contadores y sus verificaciones."""

    # ── Lista de cartografías ──────────────────────────────────────────────────

    def open_cartographies(self):
        self.goto("cartografias")
        self._button("Nueva cartografía").first.wait_for(state="visible", timeout=WAIT_MS)
        self.page.wait_for_timeout(NEWS_NOTICE_DELAY_MS)
        notice = self.page.locator(NEWS_NOTICE)
        if notice.count() > 0 and notice.first.is_visible():
            notice.first.click()
            notice.first.wait_for(state="hidden", timeout=WAIT_MS)

    def _button(self, text, within=None):
        """Botón cuyo texto termina con el indicado: los íconos del panel aportan su nombre antes del rótulo."""
        scope = self.page
        if within is not None:
            scope = within
        return scope.locator("button").filter(has_text=re.compile(rf"(^|\s){re.escape(text)}\s*$"))

    def _dialog(self):
        dialog = self.page.locator(DIALOG).last
        dialog.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def _click(self, locator, description):
        locator.click()
        self.counters["clicks"] += 1
        self._logged(description)
        self.wait_idle()

    def create_cartography(self, title):
        self._click(self._button("Nueva cartografía").first, "click en «Nueva cartografía»")
        dialog = self._dialog()
        dialog.locator("input").first.fill(title)
        self.counters["fills"] += 1
        self._click(self._button("Aceptar", dialog).first, "click en «Aceptar»")
        self._wait_for_cartography(title)

    def _wait_for_cartography(self, title):
        """El alta abre la cartografía en otra pestaña (o en la actual si el navegador la bloquea)."""
        identifier = self._find_open_cartography()
        self.page.locator(CARTOGRAPHY_TITLE).first.wait_for(state="visible", timeout=WAIT_MS)
        self.wait_idle()
        shown = self.page.locator(CARTOGRAPHY_TITLE).first.input_value()
        if shown != title:
            raise AssertionFailed("La cartografía %s abierta se llama «%s», no «%s»." % (identifier, shown, title))

    def _find_open_cartography(self):
        for _ in range(OPEN_ATTEMPTS):
            identifier = self._adopt_cartography_page()
            if identifier is not None:
                return identifier
            self.page.wait_for_timeout(OPEN_POLL_MS)
        raise AssertionFailed("El alta de la cartografía no abrió su pantalla en el tiempo esperado.")

    def _adopt_cartography_page(self):
        for candidate in self.page.context.pages:
            found = CARTOGRAPHY_ADDRESS.search(candidate.url)
            if found is not None:
                if candidate != self.page:
                    candidate.close()
                    self.goto_url("/users/#/cartographies/%s" % found.group(1))
                return found.group(1)
        return None

    def cartography_rows(self, title):
        return self.page.locator(LIST_ROWS).filter(has_text=title)

    def delete_cartography(self, title):
        """Eliminación por la interfaz, como la haría quien edita: acción de la fila, confirmación y asistente."""
        before = self.cartography_rows(title).count()
        if before == 0:
            raise AssertionFailed("La lista no muestra una cartografía llamada «%s» para eliminar." % title)
        self._click(self.cartography_rows(title).first.locator(DELETE_ACTION), "click en «Eliminar» de «%s»" % title)
        self._click(self._button("Aceptar", self._dialog()).first, "click en «Aceptar»")
        self.wait_wizard("La eliminación de la cartografía")
        self.close_wizard()
        self.page.wait_for_function(ROWS_WITH_TITLE_SCRIPT, arg=[title, before - 1], timeout=WAIT_MS)

    def delete_leftovers(self, title):
        """Al empezar: elimina lo que dejó una corrida interrumpida. Solo con cuentas de prueba."""
        deleted = 0
        while self.cartography_rows(title).count() > 0 and deleted < DELETE_LIMIT:
            self.delete_cartography(title)
            deleted += 1
        if self.cartography_rows(title).count() > 0:
            raise AssertionFailed("La lista sigue mostrando «%s» tras %s eliminaciones." % (title, deleted))

    # ── Asistentes de pasos ────────────────────────────────────────────────────

    def wait_wizard(self, what):
        """Espera a que un asistente (importar, georreferenciar, publicar, eliminar) termine; falla si terminó con error."""
        self.page.wait_for_function(WIZARD_END_SCRIPT, timeout=WIZARD_TIMEOUT_MS)
        if self.page.locator(WIZARD_DONE_IMAGE).count() == 0:
            message = " ".join(self.page.locator(DIALOG).last.inner_text().split())
            raise AssertionFailed("%s terminó con un error: %s" % (what, message))
        self.wait_idle()

    def close_wizard(self):
        """Con «Continuar» si el asistente lo ofrece; si ofrece un enlace de visita (publicar), con Escape."""
        proceed = self._button("Continuar", self.page.locator(DIALOG))
        if proceed.count() > 0 and proceed.first.is_visible():
            self._click(proceed.first, "click en «Continuar»")
        else:
            self.page.keyboard.press("Escape")
        self.page.locator(WIZARD_DONE_IMAGE).first.wait_for(state="hidden", timeout=WAIT_MS)

    # ── Dataset, importación y georreferenciación ──────────────────────────────

    def create_dataset(self, name):
        self._click(self.page.get_by_text(exact("Nuevo dataset")).first, "click en «Nuevo dataset»")
        field = self.page.locator("input[placeholder='Nuevo dataset...']").first
        field.wait_for(state="visible", timeout=WAIT_MS)
        field.fill(name)
        self.counters["fills"] += 1
        self._click(self._button("Crear dataset").first, "click en «Crear dataset»")
        self._button("Importar").first.wait_for(state="visible", timeout=WAIT_MS)

    def import_file(self, path):
        """Importa una planilla con el diálogo «Importar» y deja abierta la pestaña con sus datos."""
        self._click(self._button("Importar").first, "click en «Importar»")
        dialog = self._dialog()
        self.page.set_input_files(UPLOAD_INPUT, str(path))
        self._logged("subida de %s" % path)
        self._run_check("expect_uploaded", "el archivo terminó de subirse", lambda: self._wait_uploaded(dialog))
        accept = self._button("Aceptar", dialog).first
        self._run_check("expect_enabled", "el botón Aceptar de la importación", lambda: self._wait_enabled(accept))
        self._click(accept, "click en «Aceptar»")
        self.wait_wizard("La importación")
        self.close_wizard()

    def _wait_uploaded(self, dialog):
        remove = dialog.locator(UPLOAD_REMOVE_BUTTON).filter(has_text=CLOSE_ICON)
        remove.first.wait_for(state="visible", timeout=UPLOAD_TIMEOUT_MS)

    def _wait_enabled(self, locator):
        for _ in range(OPEN_ATTEMPTS):
            if locator.is_enabled():
                return
            self.page.wait_for_timeout(OPEN_POLL_MS)
        raise AssertionFailed("El botón sigue deshabilitado después de %s s." % (OPEN_ATTEMPTS * OPEN_POLL_MS // 1000))

    def open_tab(self, name):
        tab = self.page.locator(TABS).filter(has_text=starts_with(name)).first
        tab.wait_for(state="visible", timeout=WAIT_MS)
        self._click(tab, "click en la pestaña «%s»" % name)
        self.page.locator(ACTIVE_TAB).filter(has_text=starts_with(name)).first.wait_for(state="visible", timeout=WAIT_MS)

    def choose_in_list(self, label, option):
        """Deja elegida en la lista del campo con ese rótulo la opción que empieza con el texto indicado.

        Al abrirse el dataset, el sitio propone las columnas «latitud» y «longitud» por su nombre
        (GeoreferenceTab.setDefaults): si el campo ya muestra la opción, no se abre la lista.
        """
        field = self.page.locator(".md-field").filter(has=self.page.locator("label").filter(has_text=exact(label))).first
        shown = field.locator("input.md-select-value").first.input_value()
        if starts_with(option).match(shown) is not None:
            return
        self._click(field.locator(".md-select"), "click en la lista «%s»" % label)
        # El menú se dibuja un instante después del clic: contar antes de que aparezca da siempre cero.
        self.page.locator(SELECT_OPTIONS).first.wait_for(state="visible", timeout=WAIT_MS)
        options = self.page.locator(SELECT_OPTIONS).filter(has_text=starts_with(option))
        if options.count() == 0:
            raise AssertionFailed("La lista «%s» no ofrece una opción que empiece con «%s»." % (label, option))
        self._click(options.first, "click en la opción «%s»" % option)
        self.page.locator(SELECT_OPTIONS).first.wait_for(state="hidden", timeout=WAIT_MS)

    def georeference(self, latitude, longitude):
        self.open_tab("Georreferenciar")
        self.open_tab("Ubicaciones")
        self.choose_in_list("Latitud", latitude)
        self.choose_in_list("Longitud", longitude)
        run = self.page.locator("button.md-raised:visible").filter(has_text=exact("Georreferenciar")).first
        self._click(run, "click en «Georreferenciar»")
        self.wait_wizard("La georreferenciación")
        self.close_wizard()

    def expect_georeferenced(self, rows, omitted=0):
        """El panel informa «Georreferenciado» con la cantidad de filas ubicadas y omitidas que se espera."""

        def verify():
            self.page.get_by_text(re.compile(r"Georreferenciado\.")).first.wait_for(state="visible", timeout=WAIT_MS)
            counts = georeference_counts(" ".join(self.page.locator("body").inner_text().split()))
            if counts != (rows, omitted):
                raise AssertionFailed("El panel informa %s (ubicadas, omitidas) y se esperaba %s." % (counts, (rows, omitted)))

        self._run_check("expect_georeferenced", "el dataset quedó georreferenciado: %s ubicadas, %s omitidas" % (rows, omitted), verify)

    # ── Publicación ────────────────────────────────────────────────────────────

    def publish(self):
        """Publica la cartografía y devuelve la dirección absoluta de su mapa."""
        self._click(self.page.locator("[title='Publicar']").first, "click en «Publicar»")
        self.wait_wizard("La publicación")
        visit = self.page.locator(f"{DIALOG} a.md-button[href]").first
        visit.wait_for(state="visible", timeout=WAIT_MS)
        address = self.page.evaluate("(target) => new URL(target, location.href).href", visit.get_attribute("href"))
        self.close_wizard()
        return address

    def share_levels(self):
        """Abre «Compartir» desde la barra superior y devuelve los niveles de acceso que ofrece; cierra con «Listo»."""
        bar = self.page.locator(TOP_BAR_ACTIONS)
        bar.first.wait_for(state="visible", timeout=WAIT_MS)
        self._click(bar.locator("button").filter(has_text=exact("person_add")).first, "click en «Compartir»")
        dialog = self._dialog()
        levels = [text.strip() for text in dialog.locator(".accessRow").all_inner_texts()]
        self._click(self._button("Listo", dialog).first, "click en «Listo»")
        dialog.wait_for(state="hidden", timeout=WAIT_MS)
        return levels
