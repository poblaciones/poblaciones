"""Recorrido del sitio público desde la portada, sin cuenta. Solo lee.

Requiere un sitio con los lugares calculados, videos y novedades cargados y las definiciones de videografías.
El lugar que se busca se elige en arturito.ini: [poblaciones] place.
"""

from adaptador import Scenario

TAGS = ["sitio", "datos", "content"]

sc = Scenario(
    id="sitio_recorrido_portada",
    goal="Una persona que no conoce Poblaciones entra a la portada, mira un lugar y sus videografías y busca el suyo.",
)
place = sc.config.extra["place"]

with sc.as_anonymous() as visitor:
    with visitor.task("Conocer la portada"):
        visitor.open_home()
    visitor.snap(
        "portada",
        focus="visual",
        expect=["La portada muestra las láminas (en computadora), filas de cartografías y videos, y el buscador"],
        appraise=[
            "Para quien llega por primera vez, ¿se entiende qué ofrece el sitio y por dónde empezar?",
            "¿La jerarquía entre láminas, filas y bloques ayuda a recorrer la página o compiten entre sí?",
        ],
    )
    visitor.scroll_to_heading("Lugares")
    visitor.snap(
        "portada_lugares",
        focus="visual",
        expect=["Cada portada de videografía muestra su título y el lugar al que corresponde"],
        must_not=["Tarjetas vacías o con el fondo sin dibujar"],
        appraise=["¿Se distingue que son animaciones con datos de un lugar y no videos comunes?"],
    )

    with visitor.task("Ver videografías y llegar a la ficha del lugar"):
        visitor.play_first_videography()
        visitor.snap(
            "visor_primera",
            focus="both",
            expect=["El visor muestra la videografía con subtítulos y el enlace a los datos del lugar"],
            appraise=["¿Los textos se leen con comodidad y el ritmo permite seguirlos?",
                      "¿Se descubre cómo pasar a la siguiente y cómo salir?"],
        )
        visitor.next_in_viewer()
        visitor.snap("visor_siguiente", focus="visual", expect=["Se ve otra videografía o un video vertical"],
                     appraise=["¿El paso de una a otra resulta claro?"])
        visitor.close_viewer()
    visitor.snap(
        "despues_de_cerrar",
        focus="both",
        expect=["Queda la ficha de lo que se estaba viendo"],
        watch=["¿Quien cierra el visor entiende por qué quedó en esta página y cómo volver a la portada?"],
    )

    with visitor.task("Buscar el propio lugar"):
        visitor.search_site(place)
        visitor.expect_text_present(place)
    visitor.snap(
        "resultados",
        focus="both",
        expect=["Los lugares encontrados aparecen primero, con sus cifras y videografías"],
        appraise=["¿Se distingue el lugar buscado de otros con nombre parecido?"],
    )
    with visitor.task("Leer la ficha del lugar"):
        visitor.click_link(place)
    visitor.snap(
        "ficha_del_lugar",
        focus="both",
        full_page=True,
        expect=["La ficha muestra población, comparaciones, videografías, fuentes y sugerencias"],
        must_not=["Valores «undefined», «NaN» o porcentajes mayores que cien"],
        appraise=[
            "Para quien quiere saber cómo está su lugar, ¿las comparaciones se entienden sin explicación?",
            "¿Las videografías están donde se las espera o quedan demasiado abajo?",
        ],
    )

    visitor.scroll_to_heading("Videografías")
    visitor.snap("ficha_videografias", focus="visual", expect=["Las portadas de las videografías de la ficha están dibujadas"],
                 appraise=["¿Los títulos permiten elegir cuál ver?"])
    visitor.open_site_path("linea-de-tiempo")
    visitor.snap("linea_de_tiempo", focus="both", expect=["Se ve qué datos hay para cada año"],
                 appraise=["¿Se entiende cómo pasar de un año a las cartografías de ese año?"])
    visitor.open_site_path("catalogo")
    visitor.snap("catalogo", focus="visual", expect=["El catálogo agrupa las cartografías por tema"],
                 appraise=["¿Un recién llegado encuentra un tema con facilidad?"])
    visitor.open_site_path("novedades")
    visitor.snap("novedades", focus="visual", expect=["Se listan novedades con título, fecha e imagen"],
                 appraise=["¿Las novedades migradas se leen bien o muestran restos del sitio anterior?"])
    visitor.open_site_path("terminos")
    visitor.snap("terminos", focus="visual", expect=["El texto se lee ordenado, con sus apartados"],
                 must_not=["Códigos del maquetador anterior entre corchetes"])

sc.finish()
