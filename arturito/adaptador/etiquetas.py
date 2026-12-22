"""Verbos de las etiquetas de valores: ventana «Categorías» y auto-recodificación.

Se derivan de frontend/src/backoffice/views/Dataset/ValuesPopup.vue. La ventana «Categorías» abre otra, «Etiquetas»,
para cada valor que se agrega o modifica; ambas validan con alert() nativo, cuyos mensajes devuelven estos verbos.
"""

from .carga import DIALOG, WAIT_MS, exact, starts_with

CATEGORIES_TITLE = "Categorías"
LABEL_DIALOG_TITLE = "Etiquetas"
MOVE_UP_ICON = "arrow_upward"
MOVE_DOWN_ICON = "arrow_downward"


class EtiquetasDeValores:
    """Se mezcla con EdicionDeColumnas: usa sus grillas, campos y avisos."""

    def _categories_dialog(self):
        dialog = self.page.locator(DIALOG).filter(has=self.page.get_by_text(exact(CATEGORIES_TITLE))).last
        dialog.wait_for(state="visible", timeout=WAIT_MS)
        return dialog

    def open_categories(self, variable):
        self.open_column_menu(variable)
        self.choose_in_column_menu("Categorías")
        self._categories_dialog()
        self.wait_idle()

    def start_auto_recode(self, variable):
        self.open_column_menu(variable)
        self.choose_in_column_menu("Auto-recodificar")
        self._categories_dialog()
        self.wait_idle()

    def category_rows(self):
        return self.grid_rows(self._categories_dialog())

    def expect_category(self, fragment):
        self.expect_grid_row(fragment, self._categories_dialog())

    def expect_no_category(self, fragment):
        self.expect_no_grid_row(fragment, self._categories_dialog())

    def category_occurrences(self):
        """Ocurrencias por texto original en la auto-recodificación.

        La grilla trae el código asignado (valor), el texto original (etiqueta) y la cantidad (ocurrencias), en ese orden.
        """
        occurrences = {}
        for row in self.category_rows():
            cells = row.split(" | ")
            occurrences[cells[1]] = cells[-1]
        return occurrences

    def category_buttons(self):
        """Rótulos de los botones de la ventana «Categorías», para ver qué acciones ofrece."""
        dialog = self._categories_dialog()
        labels = []
        for button in dialog.locator("button").all():
            if button.is_visible():
                labels.append(" ".join(button.inner_text().split()))
        return labels

    def add_category(self, value, label):
        """Agrega un valor con su etiqueta. Devuelve los avisos; sin avisos, la ventana «Etiquetas» se cierra."""
        categories = self._categories_dialog()
        self._click(self._button("Agregar", categories).first, "click en «Agregar»")
        return self._complete_label_dialog(value, label)

    def modify_category(self, fragment, value, label):
        categories = self._categories_dialog()
        self.select_grid_row(fragment, categories)
        self._click(self._button("Modificar", categories).first, "click en «Modificar»")
        return self._complete_label_dialog(value, label)

    def _complete_label_dialog(self, value, label):
        dialog = self._dialog()
        dialog.get_by_text(exact(LABEL_DIALOG_TITLE)).first.wait_for(state="visible", timeout=WAIT_MS)
        if value is not None:
            self.fill_field("Valor", value)
        if label is not None:
            self.fill_field("Etiqueta", label)
        open_before = self.visible_dialogs()
        messages = self._click_collecting_alerts(self._button("Aceptar", dialog).first, "click en «Aceptar» de «Etiquetas»")
        if len(messages) == 0:
            self._wait_dialog_closed(open_before)
        return messages

    def dismiss_label_dialog(self):
        """Cierra «Etiquetas» sin guardar, para dejar la ventana «Categorías» como estaba."""
        dialog = self._dialog()
        open_before = self.visible_dialogs()
        self._click(self._button("Cancelar", dialog).first, "click en «Cancelar» de «Etiquetas»")
        self._wait_dialog_closed(open_before)

    def delete_category(self, fragment):
        categories = self._categories_dialog()
        self.select_grid_row(fragment, categories)
        self._click(self._button("Eliminar", categories).first, "click en «Eliminar»")

    def move_category(self, fragment, direction):
        """Mueve la categoría que contiene el texto: «Subir» o «Bajar»."""
        categories = self._categories_dialog()
        self.select_grid_row(fragment, categories)
        icon = MOVE_UP_ICON
        if direction == "Bajar":
            icon = MOVE_DOWN_ICON
        button = categories.locator("button.md-icon-button").filter(has_text=starts_with(icon)).first
        self._click(button, "click en «%s»" % direction)

    def accept_categories(self):
        """Pulsa «Aceptar» de «Categorías». Devuelve los avisos; sin avisos, espera a que la ventana se cierre."""
        categories = self._categories_dialog()
        messages = self._click_collecting_alerts(self._button("Aceptar", categories).first, "click en «Aceptar» de «Categorías»")
        if len(messages) == 0:
            categories.wait_for(state="hidden", timeout=WAIT_MS)
            self.wait_idle()
        return messages

    def cancel_categories(self):
        categories = self._categories_dialog()
        self._click(self._button("Cancelar", categories).first, "click en «Cancelar» de «Categorías»")
        categories.wait_for(state="hidden", timeout=WAIT_MS)
