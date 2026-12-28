"""Verbos de Poblaciones: visor público, ingreso y panel de carga.

Los de consulta (zonas, indicadores, tablas) están en consulta.py y los del panel, repartidos por tema: carga.py
(cartografías, datasets, importación, publicación), edicion.py (columnas y diccionario), etiquetas.py (categorías),
georreferenciacion.py (filas con error) e identificacion.py (marcador e íconos). El sitio público y «studio»
están en contenidos.py."""

from urllib.parse import urlparse

from arturito import UserSession
from arturito.errors import GuardError, SetupError
from arturito.guards import is_reserved_email

from .carga import CargaDeCartografias
from .consulta import ConsultasDelVisor
from .contenidos import ContenidosDelSitio
from .edicion import EdicionDeColumnas
from .etiquetas import EtiquetasDeValores
from .georreferenciacion import GeorreferenciaConErrores
from .identificacion import IdentificacionDelMarcador

OWN_ADDRESS_PREFIX = "arturito."
MAP_STATE_SCRIPT = "window.__arturito.mapState()"
MAP_ZOOM_SCRIPT = """
(zoom) => {
	const state = window.__arturito.mapState();
	return state !== null && state.zoom === zoom;
}
"""
# El ingreso es en dos pasos: tras el correo aparece el campo de la contraseña o un mensaje de error.
PASSWORD_STEP_OR_ERROR_SCRIPT = """
() => document.querySelector('[data-testid="ingreso.contrasena"]') !== null
	|| document.querySelector('.mp-input-error') !== null
"""
LEFT_LOGIN_OR_ERROR_SCRIPT = """
() => /\\/cr\\/?$/.test(location.pathname) === false || document.querySelector('.mp-input-error') !== null
"""
MAP_TIMEOUT_MS = 10000
SATELLITE_BUTTON = "Cambiar a satélite"
SATELLITE_OPTION = "Satélite"


class PoblacionesSession(
    ConsultasDelVisor,
    GeorreferenciaConErrores,
    IdentificacionDelMarcador,
    EtiquetasDeValores,
    EdicionDeColumnas,
    CargaDeCartografias,
    ContenidosDelSitio,
    UserSession,
):
    error_message_selector = '.mp-input-error, [role="alert"]'

    def open_viewer(self):
        self.goto("visor")
        self.expect_visible("barra.explorar")

    def open_explorer(self):
        self.click("barra.explorar")
        self.expect_visible("selector.panel")

    def open_filter(self):
        self.click("barra.filtrar")
        self.expect_visible("selector.panel")

    def open_search(self):
        self.click("barra.buscar")
        self.expect_visible("buscador.panel")

    def close_selector(self):
        self.click("selector.cerrar")
        self.expect_absent("selector.panel")

    def close_search(self):
        self.click("buscador.cerrar")
        self.expect_absent("buscador.panel")

    def category_names(self):
        return self.locator("selector.categoria").locator(".category-name").all_inner_texts()

    def enter_category(self, name):
        self.locator("selector.categoria").filter(has_text=name).first.click()
        self.counters["clicks"] += 1
        self._logged("click en la categoría «%s»" % name)

    def type_search(self, testid, text):
        """Tecla por tecla: el buscador del visor reacciona a `keyup`, que `fill` no dispara."""
        self.locator(testid).press_sequentially(text)
        self.counters["fills"] += 1
        self._logged("escribir «%s» en %s" % (text, testid))

    def search_result(self, text):
        """El primer resultado del buscador general que contiene el texto, de cualquiera de sus secciones."""
        return self.locator("buscador.panel").locator(".result-item").filter(has_text=text).first

    def choose_search_result(self, text):
        self.search_result(text).click()
        self.counters["clicks"] += 1
        self._logged("click en el resultado «%s»" % text)

    def zoom_in(self):
        self.click_button("Zoom in")

    def zoom_out(self):
        self.click_button("Zoom out")

    def switch_to_satellite(self):
        """En celular el botón no cambia el mapa: abre «Detalles del mapa», donde se elige el tipo."""
        self.click_button(SATELLITE_BUTTON)
        if self.is_mobile:
            self.page.get_by_text(SATELLITE_OPTION, exact=True).click()
            self.counters["clicks"] += 1
            self._logged("click en la opción «%s»" % SATELLITE_OPTION)

    def map_zoom(self):
        state = self.page.evaluate(MAP_STATE_SCRIPT)
        if state is None:
            raise SetupError("La página no tiene un mapa de Leaflet del que leer el acercamiento.")
        return state["zoom"]

    def expect_map_zoom(self, zoom):
        """El acercamiento se anima sin pedidos de red: se espera el valor en lugar de leerlo una sola vez."""
        self._run_check(
            "expect_map_zoom",
            "el mapa quedó en el nivel de acercamiento %s" % zoom,
            lambda: self._wait_for_zoom(zoom),
        )

    def _wait_for_zoom(self, zoom):
        self.page.wait_for_function(MAP_ZOOM_SCRIPT, arg=zoom, timeout=MAP_TIMEOUT_MS)

    def fill_input(self, testid, value):
        """Poblaciones pone el identificador en el contenedor del campo, no en el <input>."""
        self.locator(testid).locator("input").fill(value)
        self.counters["fills"] += 1
        self._logged("fill %s" % testid)

    def _perform_login(self, account, from_current_page):
        if from_current_page == False:
            self.goto("ingreso")
        refuse_unless_test_account(account, urlparse(self.page.url).hostname)
        self.fill_input("ingreso.correo", account.user)
        self.click("ingreso.siguiente")
        self.page.wait_for_function(PASSWORD_STEP_OR_ERROR_SCRIPT)
        self._stop_on_login_error()
        self.fill_input("ingreso.contrasena", account.password.reveal())
        self.click("ingreso.siguiente")
        self.page.wait_for_function(LEFT_LOGIN_OR_ERROR_SCRIPT)
        self._stop_on_login_error()

    def _stop_on_login_error(self):
        messages = self._visible_validation_messages()
        if len(messages) > 0:
            raise SetupError("No se pudo ingresar con la cuenta '%s': %s" % (self.alias, " | ".join(messages)))


def refuse_unless_test_account(account, site_host):
    """Poblaciones no marca las cuentas de prueba: se exige una dirección que ninguna persona ajena pueda tener.

    Son las de un dominio reservado (example.org, .test) y las «arturito.…» del dominio del propio sitio, que su
    responsable administra: con base_url en next.poblaciones.org, arturito.editor@poblaciones.org.
    """
    if is_reserved_email(account.user) == False and is_own_test_address(account.user, site_host) == False:
        raise GuardError(
            "La cuenta '%s' (%s) no es de un dominio reservado (example.org, .test) ni una dirección «%s…» del dominio "
            "del sitio (%s): Arturito no ingresa con ella." % (account.alias, account.user, OWN_ADDRESS_PREFIX, site_host)
        )


def is_own_test_address(email, site_host):
    local_part, separator, domain = email.lower().partition("@")
    if separator == "" or site_host is None:
        return False
    host = site_host.lower()
    has_registrable_domain = domain.count(".") >= 1
    belongs_to_site = host == domain or host.endswith("." + domain)
    return local_part.startswith(OWN_ADDRESS_PREFIX) and has_registrable_domain and belongs_to_site
