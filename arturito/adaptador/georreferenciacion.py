"""Verbos de georreferenciación con filas problemáticas: ventana de errores, relocalización y corrección de códigos.

Se derivan de frontend/src/backoffice/views/Dataset/Georeference (GeoreferenceTab, ErrorsPopup) y de los
componentes Relocate y FixCode. Cuando el servidor encuentra filas que no puede ubicar, interrumpe el proceso y el panel
abre la ventana «Georreferenciando» con una grilla de las filas con error: quien edita las omite, las relocaliza o las
corrige y pulsa «Continuar» para que el proceso se repita.
"""

import re

from arturito.errors import AssertionFailed

from .carga import DIALOG, SELECT_OPTIONS, WAIT_MS, WIZARD_DONE_IMAGE, WIZARD_TIMEOUT_MS, exact, starts_with

ERRORS_NOTICE = "no han podido ser georreferenciados"
ERRORS_OR_DONE_SCRIPT = f"""
() => document.querySelector("{WIZARD_DONE_IMAGE}") !== null
    || /{ERRORS_NOTICE}/.test(document.body.innerText)
"""
NOT_GEOREFERENCED = re.compile(r"Sin georreferenciar\.")
GEOREFERENCED_STATE = re.compile(r"Georreferenciado\.")
GO_ICON = "keyboard_arrow_right"


class GeorreferenciaConErrores:
    """Se mezcla con EdicionDeColumnas y CargaDeCartografias: usa sus grillas, campos y asistentes."""

    # ── Inicio del proceso ─────────────────────────────────────────────────────

    def _press_georeference(self):
        run = self.page.locator("button.md-raised:visible").filter(has_text=exact("Georreferenciar")).first
        self._click(run, "click en «Georreferenciar»")

    def _wait_errors_or_done(self):
        """Devuelve «errores» si el panel abrió la ventana de filas con error y «listo» si el proceso terminó."""
        self.page.wait_for_function(ERRORS_OR_DONE_SCRIPT, timeout=WIZARD_TIMEOUT_MS)
        self.wait_idle()
        if self.page.locator(WIZARD_DONE_IMAGE).count() > 0:
            return "listo"
        return "errores"

    def georeference_by_location(self, latitude, longitude):
        """Georreferencia por ubicaciones y devuelve cómo terminó el proceso: «errores» o «listo»."""
        self.open_tab("Georreferenciar")
        self.open_tab("Ubicaciones")
        self.choose_in_list("Latitud", latitude)
        self.choose_in_list("Longitud", longitude)
        self._press_georeference()
        return self._wait_errors_or_done()

    def georeference_by_codes(self, code_column, geography):
        """Georreferencia por códigos y devuelve cómo terminó el proceso: «errores» o «listo»."""
        self.open_tab("Georreferenciar")
        self.open_tab("Códigos")
        self.choose_in_list("Variable", code_column)
        self.choose_in_list("Geografía", geography)
        self._press_georeference()
        return self._wait_errors_or_done()

    def geography_options(self):
        """Opciones que ofrece la lista «Geografía» de la pestaña «Códigos»; deja la lista cerrada."""
        field = self.page.locator(".md-field").filter(has=self.page.locator("label").filter(has_text=exact("Geografía"))).first
        self._click(field.locator(".md-select"), "click en la lista «Geografía»")
        self.page.locator(SELECT_OPTIONS).first.wait_for(state="visible", timeout=WAIT_MS)
        options = [" ".join(text.split()) for text in self.page.locator(SELECT_OPTIONS).all_inner_texts()]
        self.page.keyboard.press("Escape")
        self.page.locator(SELECT_OPTIONS).first.wait_for(state="hidden", timeout=WAIT_MS)
        return options

    def show_geography_values(self):
        """«Consultar valores»: abre la ventana con los códigos de la geografía elegida y devuelve sus filas."""
        self._click(self._button("Consultar valores").first, "click en «Consultar valores»")
        dialog = self._dialog()
        rows = self.grid_rows(dialog)
        close = self._button("Cerrar", dialog)
        if close.count() == 0:
            close = self._button("Cancelar", dialog)
        open_before = self.visible_dialogs()
        self._click(close.first, "click para cerrar la ventana de valores")
        self._wait_dialog_closed(open_before)
        return rows

    # ── Ventana de filas con error ─────────────────────────────────────────────

    def _errors_dialog(self):
        dialog = self.page.locator(DIALOG).filter(has_text=ERRORS_NOTICE).last
        dialog.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def expect_errors_dialog(self):
        self._run_check("expect_errors_dialog", "el panel abrió la ventana de filas con error", self._errors_dialog)

    def error_rows(self):
        return self.grid_rows(self._errors_dialog())

    def error_buttons(self):
        """Rótulos de los botones visibles de la ventana de errores, para ver qué acciones ofrece."""
        dialog = self._errors_dialog()
        labels = []
        for button in dialog.locator("button").all():
            if button.is_visible():
                labels.append(" ".join(button.inner_text().split()))
        return labels

    def select_error_row(self, fragment):
        self.select_grid_row(fragment, self._errors_dialog())

    def error_explanation(self):
        """Texto de la barra de estado que explica el problema de la fila seleccionada."""
        dialog = self._errors_dialog()
        texts = []
        for bar in dialog.locator(".gridStatusBar").all():
            texts.append(" ".join(bar.inner_text().split()))
        return " | ".join(texts)

    def skip_selected_errors(self):
        self._click(self._button("Omitir fila(s)", self._errors_dialog()).first, "click en «Omitir fila(s)»")

    def skip_all_errors(self):
        self._click(self._button("Omitir todas", self._errors_dialog()).first, "click en «Omitir todas»")

    def relocate_selected_error(self, latitude, longitude):
        """«Relocalizar» la fila seleccionada con coordenadas escritas en la ventana del mapa."""
        self._click(self._button("Relocalizar", self._errors_dialog()).first, "click en «Relocalizar»")
        dialog = self._dialog()
        dialog.get_by_text(exact("Indique la ubicación:")).first.wait_for(state="visible", timeout=WAIT_MS)
        self.fill_field("Latitud", latitude)
        self.fill_field("Longitud", longitude)
        go = dialog.locator("button.md-icon-button").filter(has_text=starts_with(GO_ICON)).first
        if go.is_enabled():
            self._click(go, "click en «Ir»")
        open_before = self.visible_dialogs()
        self._click(self._button("Aceptar", dialog).first, "click en «Aceptar» de «Relocalizar»")
        self._wait_dialog_closed(open_before)

    def fix_selected_code(self, code):
        self._click(self._button("Corregir código", self._errors_dialog()).first, "click en «Corregir código»")
        dialog = self._dialog()
        dialog.get_by_text(exact("Corregir valor")).first.wait_for(state="visible", timeout=WAIT_MS)
        self.fill_field("Código", code)
        open_before = self.visible_dialogs()
        self._click(self._button("Aceptar", dialog).first, "click en «Aceptar» de «Corregir valor»")
        self._wait_dialog_closed(open_before)

    def continue_after_errors(self):
        """«Continuar» repite la georreferenciación. Devuelve «errores» o «listo»; con «listo», cierra el asistente."""
        dialog = self._errors_dialog()
        self._click(self._button("Continuar", dialog).first, "click en «Continuar»")
        dialog.wait_for(state="hidden", timeout=WAIT_MS)
        outcome = self._wait_errors_or_done()
        if outcome == "listo":
            self.close_wizard()
        return outcome

    def cancel_errors(self):
        dialog = self._errors_dialog()
        self._click(self._button("Cancelar", dialog).first, "click en «Cancelar»")
        dialog.wait_for(state="hidden", timeout=WAIT_MS)

    # ── Estado del dataset ─────────────────────────────────────────────────────

    def georeference_state(self):
        """«Sin georreferenciar», «Georreferenciado» o None si el panel no muestra el estado."""
        text = " ".join(self.page.locator("body").inner_text().split())
        if NOT_GEOREFERENCED.search(text) is not None:
            return "Sin georreferenciar"
        if GEOREFERENCED_STATE.search(text) is not None:
            return "Georreferenciado"
        return None

    def expect_georeference_state(self, state):
        def verify():
            self.page.get_by_text(re.compile(rf"{re.escape(state)}\.")).first.wait_for(state="visible", timeout=WAIT_MS)
            shown = self.georeference_state()
            if shown != state:
                raise AssertionFailed("El panel informa «%s» y se esperaba «%s»." % (shown, state))

        self._run_check("expect_georeference_state", "el panel informa «%s»" % state, verify)
