"""Verbos de la solapa «Identificación» del dataset: opciones del marcador y selector de íconos.

Se derivan de frontend/src/backoffice (IdentityTab, IconPickerPopup, MpIconFontPanel). «Opciones del marcador» solo
existe en datasets de ubicaciones: hay que haberlos georreferenciado por latitud y longitud. Cada cambio de una opción
se guarda en el momento, sin botón.
"""

import re

from arturito.errors import AssertionFailed

from .carga import DIALOG, TABS, WAIT_MS, exact, starts_with

PICKER_TITLE = "Seleccione un ícono"
# Las colecciones que no están a la vista quedan en el documento: solo se cuentan los íconos visibles.
ICON_ITEMS = ".iconPicker__icons a.item:visible"
CUSTOM_ICON_ITEMS = ".iconPicker__icons a.customItem:visible"
VISIBLE_CUSTOM_ICONS_SCRIPT = """
([expected]) => Array.from(document.querySelectorAll('.md-dialog .iconPicker__icons a.customItem')).filter(
    (icon) => icon.offsetParent !== null).length >= expected
"""
CURRENT_ICON = ".currentIcon"
CUSTOM_TAG_INPUT = ".tagText input"
FILE_INPUT = "input[type=file]"
NO_ICON_TEXT = "[Ninguno]"
TAG = re.compile(r"Tag:\s*(\S+)")
CUSTOM_PREFIX = "usu-"


class IdentificacionDelMarcador:
    """Se mezcla con EdicionDeColumnas y CargaDeCartografias: usa sus pestañas, botones y avisos."""

    def open_identity_tab(self):
        self.open_tab("Identificación")
        self.page.get_by_text(exact("Opciones del marcador")).first.wait_for(state="visible", timeout=WAIT_MS)

    def choose_marker_option(self, label):
        """Elige una opción de las tarjetas de marcador (Pin, Círculo, Ícono, Texto, Fijo, Variable…)."""
        option = self.page.locator(".md-radio").filter(has_text=exact(label)).first
        self._click(option, "click en la opción «%s» del marcador" % label)

    def marker_icon_text(self):
        """Texto del ícono actual del marcador: «[Ninguno]» cuando no tiene."""
        return " ".join(self.page.locator(CURRENT_ICON).first.inner_text().split())

    def has_marker_icon(self):
        return NO_ICON_TEXT not in self.marker_icon_text()

    def remove_marker_icon(self):
        remove = self.page.locator(CURRENT_ICON).locator("button.md-icon-button").first
        self._click(remove, "click en «Quitar» el ícono")

    def set_marker_text(self, text):
        field = self.page.locator(CURRENT_ICON).locator("input").first
        field.wait_for(state="visible", timeout=WAIT_MS)
        field.fill(text)
        self.counters["fills"] += 1
        self._logged("fill del texto del marcador")
        field.press("Tab")
        self.wait_idle()

    def marker_text(self):
        return self.page.locator(CURRENT_ICON).locator("input").first.input_value()

    # ── Selector de íconos ─────────────────────────────────────────────────────

    def _picker(self):
        dialog = self.page.locator(DIALOG).filter(has=self.page.get_by_text(exact(PICKER_TITLE))).last
        dialog.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def open_icon_picker(self):
        select = self.page.locator("button").filter(has_text=starts_with("Seleccionar")).first
        self._click(select, "click en «Seleccionar»")
        self._picker()
        self.page.locator(ICON_ITEMS).first.wait_for(state="visible", timeout=WAIT_MS)

    def open_picker_tab(self, name):
        picker = self._picker()
        self._click(picker.locator(TABS).filter(has_text=starts_with(name)).first, "click en la pestaña «%s»" % name)

    def picker_icon_count(self):
        return self._picker().locator(ICON_ITEMS).count()

    def choose_picker_icon(self, position):
        """Elige el ícono que ocupa esa posición (desde 0) de la colección visible."""
        icon = self._picker().locator(ICON_ITEMS).nth(position)
        icon.wait_for(state="visible", timeout=WAIT_MS)
        self._click(icon, "click en el ícono número %s" % (position + 1))

    def picker_selected_tag(self):
        """Etiqueta («Tag: …») del ícono elegido en la colección visible; None si no hay selección."""
        found = TAG.search(" ".join(self._picker().inner_text().split()))
        if found is None:
            return None
        return found.group(1)

    def accept_icon_picker(self):
        """Pulsa «Aceptar». Devuelve los avisos nativos; sin avisos, espera a que la ventana se cierre."""
        picker = self._picker()
        messages = self._click_collecting_alerts(self._button("Aceptar", picker).first, "click en «Aceptar» del selector")
        if len(messages) == 0:
            picker.wait_for(state="hidden", timeout=WAIT_MS)
            self.wait_idle()
        return messages

    def cancel_icon_picker(self):
        picker = self._picker()
        self._click(self._button("Cancelar", picker).first, "click en «Cancelar» del selector")
        picker.wait_for(state="hidden", timeout=WAIT_MS)

    # ── Íconos personalizados ──────────────────────────────────────────────────

    def custom_icon_count(self):
        return self._picker().locator(CUSTOM_ICON_ITEMS).count()

    def upload_custom_icon(self, path):
        """Sube la imagen desde «Personalizados» y espera a que aparezca como un ícono más."""
        picker = self._picker()
        before = picker.locator(CUSTOM_ICON_ITEMS).count()
        picker.locator(FILE_INPUT).first.set_input_files(str(path))
        self.counters["uploads"] += 1
        self._logged("subida del ícono %s" % path)
        self._run_check(
            "expect_icon_uploaded",
            "el ícono subido aparece entre los personalizados",
            lambda: self._wait_custom_icons(before + 1),
        )
        self.wait_idle()

    def _wait_custom_icons(self, expected):
        self.page.wait_for_function(VISIBLE_CUSTOM_ICONS_SCRIPT, arg=[expected], timeout=WAIT_MS)

    def custom_icon_tag(self):
        """Etiqueta completa («usu-…») del ícono personalizado elegido."""
        partial = self._picker().locator(CUSTOM_TAG_INPUT).first.input_value()
        return CUSTOM_PREFIX + partial

    def rename_custom_icon(self, partial):
        field = self._picker().locator(CUSTOM_TAG_INPUT).first
        field.wait_for(state="visible", timeout=WAIT_MS)
        field.fill(partial)
        self.counters["fills"] += 1
        self._logged("fill de la etiqueta del ícono")
        field.press("Tab")
        self.wait_idle()

    def delete_custom_icon(self):
        picker = self._picker()
        self._click(self._button("Eliminar", picker).first, "click en «Eliminar» ícono")
        confirmation = self._dialog()
        open_before = self.visible_dialogs()
        self._click(self._button("Aceptar", confirmation).first, "click en «Aceptar» de «Eliminar ícono»")
        self._wait_dialog_closed(open_before)
        self.wait_idle()

    def expect_custom_icon_count(self, count):
        def verify():
            shown = self.custom_icon_count()
            if shown != count:
                raise AssertionFailed("El selector muestra %s íconos personalizados y se esperaban %s." % (shown, count))

        self._run_check("expect_custom_icon_count", "hay %s íconos personalizados" % count, verify)
