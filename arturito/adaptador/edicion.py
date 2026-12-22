"""Verbos de edición de columnas del dataset: grilla, menú de columna, ventana «Variable» y diccionario.

Los selectores se derivan de frontend/src/backoffice (ActiveGrid, ColumnHeaderMenu, ColumnPopup, DictionaryPopup).
El panel no tiene data-testid. Las grillas son jqxGrid: se asume que sus filas y celdas llevan role="row" y
role="gridcell" (supuesto sin probar contra el sitio; una corrección se hace aquí, una sola vez).

El sitio valida con alert() nativo. Una captura de pantalla no lo muestra, por eso los verbos que pulsan un botón
capaz de dispararlo devuelven los mensajes que el navegador recibió.
"""

from arturito.errors import AssertionFailed

from .carga import DIALOG, WAIT_MS, exact, starts_with

# La grilla del dataset es la única que no está dentro de una ventana emergente.
MAIN_GRID = ".jqx-grid:not(.md-dialog .jqx-grid)"
GRID_HEADER = ".jqx-grid-column-header"
DATA_ROWS = '[role="row"]:has([role="gridcell"])'
CELLS = '[role="gridcell"]'
COLUMN_MENU_BUTTON = ".mpColumnMenuButton"
COLUMN_MENU = ".columnHeaderMenu"
MENU_ITEM = ".menuItem"
STATUS_BAR = ".gridStatusBar"
# Con ventanas superpuestas, un localizador `.last` guardado pasa a apuntar a la que quedó detrás al cerrarse la de arriba:
# el cierre se verifica por la cantidad de ventanas abiertas.
FEWER_DIALOGS_SCRIPT = """
(before) => Array.from(document.querySelectorAll('.md-dialog')).filter((dialog) => dialog.getClientRects().length > 0).length < before
"""
MOVE_UP_ICON = "arrow_upward"
MOVE_DOWN_ICON = "arrow_downward"


class EdicionDeColumnas:
    """Se mezcla con UserSession y CargaDeCartografias: usa su página, sus contadores y sus botones."""

    # ── Avisos nativos del navegador ───────────────────────────────────────────

    def _click_collecting_alerts(self, locator, description):
        """Pulsa y devuelve los mensajes de alert() que el sitio mostró; el navegador los acepta."""
        messages = []

        def collect(dialog):
            messages.append(dialog.message)
            dialog.accept()

        self.page.on("dialog", collect)
        try:
            self._click(locator, description)
        finally:
            self.page.remove_listener("dialog", collect)
        for message in messages:
            self.note_friction(
                "El sitio avisó con un diálogo nativo del navegador (alert): interrumpe la página, se descarta con «Aceptar» y "
                "no queda en pantalla. Mensaje: «%s»" % message
            )
        return messages

    def expect_alert(self, messages, fragment):
        """El sitio avisó con un alert() cuyo texto contiene el fragmento."""

        def verify():
            if any(fragment in message for message in messages) == False:
                raise AssertionFailed("No hubo un aviso que contenga «%s». Avisos recibidos: %s." % (fragment, messages))

        self._run_check("expect_alert", "el sitio avisó: «%s»" % fragment, verify)

    def expect_no_alert(self, messages):
        def verify():
            if len(messages) > 0:
                raise AssertionFailed("El sitio mostró avisos que no se esperaban: %s." % messages)

        self._run_check("expect_no_alert", "el sitio no mostró avisos", verify)

    # ── Grillas ────────────────────────────────────────────────────────────────

    def _grid_scope(self, within):
        if within is None:
            return self.page.locator(MAIN_GRID).first
        return within.locator(".jqx-grid").first

    def grid_rows(self, within=None):
        """Texto de cada fila de la grilla (celdas unidas con « | »); la del dataset si no se indica una ventana."""
        grid = self._grid_scope(within)
        grid.wait_for(state="visible", timeout=WAIT_MS)
        self.wait_idle()
        rows = []
        for row in grid.locator(DATA_ROWS).all():
            cells = [text.strip() for text in row.locator(CELLS).all_inner_texts()]
            rows.append(" | ".join(cells))
        return rows

    def expect_grid_row(self, fragment, within=None):
        def verify():
            rows = self.grid_rows(within)
            if any(fragment in row for row in rows) == False:
                raise AssertionFailed("Ninguna fila de la grilla contiene «%s». Filas: %s." % (fragment, rows))

        self._run_check("expect_grid_row", "la grilla muestra una fila con «%s»" % fragment, verify)

    def expect_no_grid_row(self, fragment, within=None):
        def verify():
            rows = self.grid_rows(within)
            if any(fragment in row for row in rows):
                raise AssertionFailed("Una fila de la grilla contiene «%s». Filas: %s." % (fragment, rows))

        self._run_check("expect_no_grid_row", "la grilla no muestra una fila con «%s»" % fragment, verify)

    def select_grid_row(self, fragment, within=None):
        grid = self._grid_scope(within)
        row = grid.locator(DATA_ROWS).filter(has_text=fragment).first
        row.wait_for(state="visible", timeout=WAIT_MS)
        self._click(row, "click en la fila «%s»" % fragment)

    def status_bar_text(self, within=None):
        scope = self.page
        if within is not None:
            scope = within
        return " ".join(scope.locator(STATUS_BAR).first.inner_text().split())

    # ── Columnas del dataset ───────────────────────────────────────────────────

    def column_names(self):
        grid = self.page.locator(MAIN_GRID).first
        grid.locator(GRID_HEADER).first.wait_for(state="visible", timeout=WAIT_MS)
        names = []
        for header in grid.locator(GRID_HEADER).all():
            names.append(header.locator("span").first.inner_text().strip())
        return names

    def find_variable(self, prefix):
        """El nombre de la única columna que empieza con el texto; el importador normaliza los encabezados de la planilla."""
        matches = [name for name in self.column_names() if name.startswith(prefix)]
        if len(matches) != 1:
            raise AssertionFailed("Se esperaba una columna que empiece con «%s» y hay %s: %s." % (prefix, len(matches), matches))
        return matches[0]

    def expect_column(self, variable):
        def verify():
            names = self.column_names()
            if variable not in names:
                raise AssertionFailed("La grilla no tiene una columna «%s». Columnas: %s." % (variable, names))

        self._run_check("expect_column", "la grilla muestra la columna «%s»" % variable, verify)

    def expect_no_column(self, variable):
        def verify():
            names = self.column_names()
            if variable in names:
                raise AssertionFailed("La grilla todavía tiene la columna «%s». Columnas: %s." % (variable, names))

        self._run_check("expect_no_column", "la grilla ya no muestra la columna «%s»" % variable, verify)

    def _header_of(self, variable):
        grid = self.page.locator(MAIN_GRID).first
        title = self.page.locator("span").filter(has_text=exact(variable))
        header = grid.locator(GRID_HEADER).filter(has=title).first
        header.wait_for(state="visible", timeout=WAIT_MS)
        return header

    def open_column_menu(self, variable):
        header = self._header_of(variable)
        header.hover()
        self._click(header.locator(COLUMN_MENU_BUTTON), "click en «Acciones de la columna» de «%s»" % variable)
        self.page.locator(COLUMN_MENU + ":visible").first.wait_for(state="visible", timeout=WAIT_MS)

    def column_menu_options(self):
        """Los ítems del menú de columna abierto, con los inhabilitados marcados «(inhabilitado)»."""
        menu = self.page.locator(COLUMN_MENU + ":visible").first
        options = []
        for item in menu.locator(MENU_ITEM).all():
            text = item.locator("span").first.inner_text().strip()
            classes = item.get_attribute("class") or ""
            if "disabled" in classes.split():
                text = text + " (inhabilitado)"
            options.append(text)
        return options

    def choose_in_column_menu(self, option):
        menu = self.page.locator(COLUMN_MENU + ":visible").first
        item = menu.locator(MENU_ITEM).filter(has=self.page.locator("span").filter(has_text=exact(option))).first
        self._click(item, "click en «%s» del menú de la columna" % option)

    def close_column_menu(self):
        self._click(self.page.locator(STATUS_BAR).first, "click fuera del menú de la columna")
        self.page.locator(COLUMN_MENU + ":visible").first.wait_for(state="hidden", timeout=WAIT_MS)

    def new_column(self):
        self._click(self._button("Nueva columna").first, "click en «Nueva columna»")
        self._variable_dialog()

    def modify_column(self, variable):
        self.open_column_menu(variable)
        self.choose_in_column_menu("Modificar")
        self._variable_dialog()

    def ask_to_delete_column(self, variable):
        """Elige «Eliminar» en el menú de la columna y deja abierta la confirmación."""
        self.open_column_menu(variable)
        self.choose_in_column_menu("Eliminar")
        return self._dialog()

    def _wait_dialog_closed(self, open_before):
        self.page.wait_for_function(FEWER_DIALOGS_SCRIPT, arg=open_before, timeout=WAIT_MS)

    def confirm_column_deletion(self):
        confirmation = self._dialog()
        open_before = self.visible_dialogs()
        self._click(self._button("Eliminar", confirmation).first, "click en «Eliminar» de la confirmación")
        self._wait_dialog_closed(open_before)
        self.wait_idle()

    def delete_column(self, variable):
        self.ask_to_delete_column(variable)
        self.confirm_column_deletion()

    # ── Ventana «Variable» ─────────────────────────────────────────────────────

    def _variable_dialog(self):
        dialog = self._dialog()
        dialog.get_by_text(exact("Variable")).first.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def _field_labeled(self, label):
        """El campo de la ventana abierta con ese rótulo. El rótulo de `has` es relativo al campo, no a la ventana."""
        dialog = self._dialog()
        return dialog.locator(".md-field").filter(has=self.page.locator("label").filter(has_text=exact(label))).first

    def fill_field(self, label, value):
        """Completa el campo de la ventana abierta que tiene ese rótulo."""
        field = self._field_labeled(label)
        field.wait_for(state="visible", timeout=WAIT_MS)
        field.locator("input").first.fill(value)
        self.counters["fills"] += 1
        self._logged("fill «%s»" % label)

    def dialog_field_value(self, label):
        return self._field_labeled(label).locator("input").first.input_value()

    def choose_radio(self, label):
        dialog = self._dialog()
        self._click(dialog.locator(".md-radio").filter(has_text=exact(label)).first, "click en la opción «%s»" % label)

    def save_variable(self):
        """Pulsa «Guardar». Devuelve los avisos nativos; sin avisos, espera a que la ventana se cierre."""
        dialog = self._dialog()
        open_before = self.visible_dialogs()
        messages = self._click_collecting_alerts(self._button("Guardar", dialog).first, "click en «Guardar»")
        if len(messages) == 0:
            self._wait_dialog_closed(open_before)
        return messages

    def try_save_variable(self):
        """Pulsa «Guardar» sin esperar que la ventana se cierre: para los guardados que el servidor puede rechazar."""
        dialog = self._dialog()
        messages = self._click_collecting_alerts(self._button("Guardar", dialog).first, "click en «Guardar»")
        self.wait_idle()
        return messages

    def cancel_dialog(self):
        dialog = self._dialog()
        open_before = self.visible_dialogs()
        self._click(self._button("Cancelar", dialog).first, "click en «Cancelar»")
        self._wait_dialog_closed(open_before)

    def dialog_text(self):
        return " ".join(self._dialog().inner_text().split())

    def visible_dialogs(self):
        return self.page.locator(DIALOG).count()

    # ── Diccionario ────────────────────────────────────────────────────────────

    def open_dictionary(self):
        self._click(self._button("Diccionario").first, "click en «Diccionario»")
        dialog = self._dialog()
        dialog.get_by_text("Diccionario de").first.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def dictionary_rows(self):
        return self.grid_rows(self._dialog())

    def select_variable(self, variable):
        self.select_grid_row(variable, self._dialog())

    def open_variable_from_dictionary(self, variable):
        """Doble clic en la fila: abre la ventana «Variable» para modificarla."""
        row = self._grid_scope(self._dialog()).locator(DATA_ROWS).filter(has_text=variable).first
        row.wait_for(state="visible", timeout=WAIT_MS)
        row.dblclick()
        self.counters["clicks"] += 2
        self._logged("doble clic en la fila «%s»" % variable)
        self.wait_idle()
        self._variable_dialog()

    def dictionary_action_enabled(self, label):
        return self._button(label, self._dialog()).first.is_enabled()

    def dictionary_action(self, label):
        """Pulsa un botón de la ventana abierta por su rótulo (Nueva variable, Modificar, Categorías, Eliminar…)."""
        self._click(self._button(label, self._dialog()).first, "click en «%s»" % label)

    def move_variable(self, direction):
        """Mueve la variable seleccionada: «Subir» o «Bajar»."""
        icon = MOVE_UP_ICON
        if direction == "Bajar":
            icon = MOVE_DOWN_ICON
        dialog = self._dialog()
        button = dialog.locator("button.md-icon-button").filter(has_text=starts_with(icon)).first
        self._click(button, "click en «%s»" % direction)

    def close_dictionary(self):
        dialog = self._dialog()
        open_before = self.visible_dialogs()
        self._click(self._button("Listo", dialog).first, "click en «Listo»")
        self._wait_dialog_closed(open_before)

    def reload_page(self):
        """Recarga la pantalla: lo que no se guardó en el servidor se pierde, lo guardado reaparece."""
        self.page.reload()
        self._logged("recarga de la página")
        self.wait_idle(reload_if_unarmed=True)
