"""Recorrido de «studio», la administración de contenidos. No modifica datos: simula el recálculo y compone
una vista previa sin guardarla. Requiere una cuenta de prueba con permiso de administración (alias «contenidos»).
"""

from adaptador import Scenario

TAGS = ["studio", "cuenta", "content"]

sc = Scenario(
    id="studio_recorrido",
    goal="Quien administra los contenidos recorre «studio» para revisar el estado del sitio y de las videografías.",
    accounts=["contenidos"],
)
place = sc.config.extra["place"]

SECTIONS = (
    ("home", "Se ve un resumen del estado de los contenidos"),
    ("videos", "Se listan los videos con su estado"),
    ("news", "Se listan las novedades con fecha y estado"),
    ("pages", "Se listan las páginas de texto"),
    ("links", "Se ven los enlaces y filas de la portada"),
    ("redirects", "Se listan las redirecciones"),
    ("slides", "Se ven las láminas y su calendario"),
    ("statistics", "Se ven las estadísticas de uso o el aviso de que todavía no hay"),
)

with sc.as_user("contenidos") as editor:
    for section, expectation in SECTIONS:
        editor.open_studio(section)
        editor.snap(
            "studio_" + section,
            focus="both",
            expect=[expectation],
            appraise=["¿Quien administra entiende qué puede hacer en esta solapa sin ayuda?"],
        )

    editor.open_studio("places")
    for name in ("Niveles", "Medidas", "Ediciones", "Recalcular", "Comprobar un lugar"):
        editor.open_studio_section(name)
        editor.snap("lugares_" + name.split()[0].lower(), focus="visual",
                    appraise=["¿El vocabulario es el de quien mantiene los datos?"])

    editor.open_studio("videographies")
    with editor.task("Simular el recálculo de las videografías"):
        editor.simulate_videography_update()
    editor.snap("videografias_estado", focus="both",
                expect=["El informe indica, por tema, cuántas videografías cambiarían"],
                appraise=["¿Se entiende qué consecuencia tiene «Aplicar»?"])
    for name in ("Textos", "Indicadores", "Niveles", "Estilos y recursos"):
        editor.open_studio_section(name)
        editor.snap("videografias_" + name.split()[0].lower(), focus="both",
                    appraise=["¿Se encuentra con facilidad lo que se quiere corregir?"])

    editor.open_studio_section("Plantillas y vista previa")
    with editor.task("Ver una plantilla sobre un lugar"):
        editor.preview_videography(place)
    editor.snap("videografias_vista_previa", focus="visual",
                expect=["La vista previa muestra la videografía del lugar elegido junto a la lista de plantillas"],
                appraise=["¿La vista previa permite decidir si una plantilla queda habilitada?"])

sc.finish()
