"""Ingreso con la cuenta de prueba «editor». Necesita una instalación de prueba: no correr contra el sitio público."""

from adaptador import Scenario

TAGS = ["panel", "cuenta"]

sc = Scenario(
    id="panel_ingreso",
    goal="Quien edita ingresa con su correo y su contraseña, en dos pasos, y llega al panel de cartografías.",
    accounts=["editor"],
)

with sc.as_user("editor") as editor:
    editor.snap(
        "despues_de_ingresar",
        focus="both",
        expect=["Se ve el panel de cartografías, sin volver a pedir las credenciales"],
    )

sc.finish()
