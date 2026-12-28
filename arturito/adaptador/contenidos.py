"""Verbos del sitio público y de «studio» (administración de contenidos). Solo leen: no modifican datos."""

VIDEOGRAPHY_PLAY = ".ct-videography-shelf .ct-play"
VIEWER = ".ct-viewer"
VIEWER_STAGE = ".ct-viewer .sintesis"
# El reproductor se descarga aparte la primera vez.
PLAYER_TIMEOUT_MS = 20000
PREVIEW_SEARCH = ".preview input"
PREVIEW_PLACE = ".places button"
PREVIEW_STAGE = ".preview .sintesis"


class ContenidosDelSitio:

    def open_home(self):
        self.goto("portada")
        self.page.locator(".ct-row").first.wait_for()

    def open_site_path(self, path, expect_status=None):
        self.goto_url("/content/" + path, expect_status=expect_status)

    def scroll_to_heading(self, name):
        self.page.get_by_role("heading", name=name).first.scroll_into_view_if_needed()
        self.wait_idle()

    def search_site(self, text):
        box = self.page.locator("header input").first
        box.fill(text)
        box.press("Enter")
        self.wait_idle()

    def play_first_videography(self):
        play = self.page.locator(VIDEOGRAPHY_PLAY).first
        play.scroll_into_view_if_needed()
        play.click()
        self.page.locator(VIEWER_STAGE).first.wait_for(timeout=PLAYER_TIMEOUT_MS)
        self.wait_idle()

    def next_in_viewer(self):
        self.page.keyboard.press("ArrowDown")
        self.wait_idle()

    def close_viewer(self):
        self.page.keyboard.press("Escape")
        self.page.locator(VIEWER).wait_for(state="detached")
        self.wait_idle()

    def open_studio(self, section):
        self.goto_url("/studio#/" + section)

    def open_studio_section(self, name):
        self.page.get_by_role("tab", name=name).first.click()
        self.wait_idle()

    def simulate_videography_update(self):
        self.page.get_by_role("button", name="Simular").click()
        self.page.get_by_text("Simulación terminada.").wait_for(timeout=PLAYER_TIMEOUT_MS * 6)

    def preview_videography(self, place):
        box = self.page.locator(PREVIEW_SEARCH)
        box.fill(place)
        box.press("Enter")
        self.page.locator(PREVIEW_PLACE).first.click()
        self.page.get_by_role("button", name="Ver").first.click()
        self.page.locator(PREVIEW_STAGE).first.wait_for(timeout=PLAYER_TIMEOUT_MS)
        self.wait_idle()
