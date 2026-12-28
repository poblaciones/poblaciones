-- Contenidos del sitio (/content y /studio). Se ejecuta una sola vez sobre la base de Poblaciones (MySQL 5.7).

SET NAMES utf8mb4;

-- Los temas del sitio son las temáticas del catálogo (metric_group). Solo se agrega lo que el sitio necesita para mostrarlas.
-- El orden es el existente, lgr_order.
ALTER TABLE metric_group
	ADD COLUMN lgr_short_caption varchar(60) COLLATE utf8_unicode_ci NULL COMMENT 'Nombre breve para el sitio. Nulo: se usa lgr_caption',
	ADD COLUMN lgr_slug varchar(60) COLLATE utf8_unicode_ci NULL COMMENT 'Parte de la dirección en /content/tema/',
	ADD COLUMN lgr_palette varchar(20) COLLATE utf8_unicode_ci NULL COMMENT 'Clave de la familia de color (paleta del módulo content)',
	ADD UNIQUE KEY lgr_slug_unique (lgr_slug);


-- Contenidos del sitio. Los ids de cartografías, indicadores y variables son los publicados (borrador x 100 + shard).
-- No llevan clave foránea a las tablas publicadas: esas filas se borran y se vuelven a crear en cada publicación.

-- ---------------------------------------------------------------- Videos

CREATE TABLE content_video_type (
	cvt_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del tipo de video',
	cvt_caption varchar(60) NOT NULL COMMENT 'Nombre en singular: Tutorial',
	cvt_caption_plural varchar(60) NOT NULL COMMENT 'Nombre en plural, para grupos y filas',
	cvt_slug varchar(60) NOT NULL COMMENT 'Parte de la dirección que identifica al tipo',
	cvt_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden en que se listan los tipos',
	cvt_profile varchar(10) NOT NULL DEFAULT '720p' COMMENT 'Perfil de conversión propuesto. 720p: lado menor de 720 píxeles; 1080p: lado menor de 1080 píxeles',
	cvt_file_prefix varchar(30) NOT NULL COMMENT 'Comienzo del nombre de los archivos de este tipo: tutoriales, que_son',
	PRIMARY KEY (cvt_id),
	UNIQUE KEY cvt_slug_unique (cvt_slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_video (
	cvi_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del video',
	cvi_video_type_id int(11) NOT NULL COMMENT 'Tipo de video',
	cvi_long_video_id int(11) NULL COMMENT 'En un video vertical, el video largo del que deriva',
	cvi_caption varchar(200) NOT NULL COMMENT 'Título',
	cvi_slug varchar(120) NOT NULL COMMENT 'Parte de la dirección en /content/video/',
	cvi_summary text NULL COMMENT 'Resumen breve, para listados y para compartir',
	cvi_description mediumtext NULL COMMENT 'Texto que acompaña al video en su página',
	cvi_credits mediumtext NULL COMMENT 'Música, licencias, fotos y referencias',
	cvi_status char(1) NOT NULL DEFAULT 'D' COMMENT 'Estado. D: borrador; P: publicado',
	cvi_date date NOT NULL COMMENT 'Fecha de publicación que se muestra y por la que se ordena',
	cvi_is_vertical tinyint(1) NOT NULL DEFAULT 0 COMMENT 'Orientación. 1: vertical; 0: horizontal',
	cvi_duration_seconds int(11) NULL COMMENT 'Duración en segundos',
	cvi_width int(11) NULL COMMENT 'Ancho en píxeles',
	cvi_height int(11) NULL COMMENT 'Alto en píxeles',
	cvi_file varchar(100) NULL COMMENT 'Archivo de video, relativo a MediaPath (reels/ o tutorials/)',
	cvi_file_version char(8) NULL COMMENT 'Huella del archivo de video, para que el navegador renueve su copia',
	cvi_file_bytes bigint(20) NULL COMMENT 'Tamaño del archivo de video en bytes',
	cvi_cover varchar(100) NULL COMMENT 'Imagen de carátula, relativa a MediaPath',
	cvi_cover_version char(8) NULL COMMENT 'Huella de la carátula, para que el navegador renueve su copia',
	cvi_youtube_id varchar(20) NULL COMMENT 'Identificador del video en YouTube. Nulo: todavía no se subió',
	cvi_source varchar(255) NULL COMMENT 'Nombre del archivo original, para poder rehacer la conversión',
	cvi_update datetime NOT NULL COMMENT 'Fecha y hora de la última modificación',
	cvi_user_id int(11) NULL COMMENT 'Usuario que hizo la última modificación',
	PRIMARY KEY (cvi_id),
	UNIQUE KEY cvi_slug_unique (cvi_slug),
	KEY cvi_status_date_idx (cvi_status, cvi_date),
	CONSTRAINT fk_content_video_video_type FOREIGN KEY (cvi_video_type_id) REFERENCES content_video_type (cvt_id),
	CONSTRAINT fk_content_video_long FOREIGN KEY (cvi_long_video_id) REFERENCES content_video (cvi_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_video_topic (
	cvp_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	cvp_video_id int(11) NOT NULL COMMENT 'Video',
	cvp_metric_group_id int(11) NOT NULL COMMENT 'Tema del video (temática del catálogo)',
	cvp_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden de los temas del video. El primero da el color',
	PRIMARY KEY (cvp_id),
	UNIQUE KEY cvp_video_topic_unique (cvp_video_id, cvp_metric_group_id),
	CONSTRAINT fk_content_video_topic_video FOREIGN KEY (cvp_video_id) REFERENCES content_video (cvi_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_video_topic_metric_group FOREIGN KEY (cvp_metric_group_id) REFERENCES metric_group (lgr_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cartografías o delimitaciones que presenta el video. Cada fila nombra una sola de las dos.
CREATE TABLE content_video_source (
	cvw_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	cvw_video_id int(11) NOT NULL COMMENT 'Video',
	cvw_work_id int(11) NULL COMMENT 'Cartografía que presenta el video (id publicado). Nulo si presenta una delimitación',
	cvw_boundary_id int(11) NULL COMMENT 'Delimitación que presenta el video. Nulo si presenta una cartografía',
	cvw_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden de las fuentes del video',
	PRIMARY KEY (cvw_id),
	KEY cvw_video_idx (cvw_video_id, cvw_order),
	KEY cvw_work_idx (cvw_work_id),
	KEY cvw_boundary_idx (cvw_boundary_id),
	CONSTRAINT fk_content_video_source_video FOREIGN KEY (cvw_video_id) REFERENCES content_video (cvi_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_video_source_boundary FOREIGN KEY (cvw_boundary_id) REFERENCES boundary (bou_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_video_chapter (
	cvc_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del capítulo',
	cvc_video_id int(11) NOT NULL COMMENT 'Video',
	cvc_second int(11) NOT NULL COMMENT 'Segundo en que comienza el capítulo',
	cvc_caption varchar(120) NOT NULL COMMENT 'Título del capítulo',
	PRIMARY KEY (cvc_id),
	KEY cvc_video_second_idx (cvc_video_id, cvc_second),
	CONSTRAINT fk_content_video_chapter_video FOREIGN KEY (cvc_video_id) REFERENCES content_video (cvi_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- Novedades y páginas de texto

CREATE TABLE content_page (
	cpa_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la página',
	cpa_type char(1) NOT NULL COMMENT 'Tipo. N: novedad; T: página de texto',
	cpa_caption varchar(200) NOT NULL COMMENT 'Título',
	cpa_slug varchar(120) NOT NULL COMMENT 'Parte de la dirección de la página',
	cpa_summary text NULL COMMENT 'Copete de la novedad',
	cpa_body mediumtext NULL COMMENT 'Cuerpo en HTML saneado',
	cpa_image varchar(100) NULL COMMENT 'Imagen principal, relativa a MediaPath',
	cpa_image_description varchar(255) NULL COMMENT 'Texto alternativo de la imagen',
	cpa_status char(1) NOT NULL DEFAULT 'D' COMMENT 'Estado. D: borrador; P: publicada',
	cpa_date date NOT NULL COMMENT 'Fecha que se muestra. En las novedades migradas, la original',
	cpa_work_id int(11) NULL COMMENT 'Cartografía que presenta la novedad (id publicado)',
	cpa_boundary_id int(11) NULL COMMENT 'Delimitación que presenta la novedad',
	cpa_update datetime NOT NULL COMMENT 'Fecha y hora de la última modificación',
	cpa_user_id int(11) NULL COMMENT 'Usuario que hizo la última modificación',
	PRIMARY KEY (cpa_id),
	UNIQUE KEY cpa_type_slug_unique (cpa_type, cpa_slug),
	KEY cpa_type_status_date_idx (cpa_type, cpa_status, cpa_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Enlaces del pie, de «¿Qué necesita preparar?» y de redes: nada de esto queda escrito en el código.
CREATE TABLE content_link (
	clk_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del enlace',
	clk_block varchar(30) NOT NULL COMMENT 'Lugar del sitio donde se muestra. footer_site: pie, secciones; footer_data: pie, datos; footer_social: pie, redes; footer_logo: pie, logos; needs: ¿Qué necesita preparar?; home_row: filas del inicio',
	clk_caption varchar(120) NOT NULL COMMENT 'Texto del enlace',
	clk_url varchar(500) NULL COMMENT 'Ruta interna, dirección completa o, en home_row, colección de la fila. Nulo: solo se muestra',
	clk_icon varchar(100) NULL COMMENT 'Clase de ícono, dibujo del bloque needs o archivo de MediaPath/logos',
	clk_metric_group_id int(11) NULL COMMENT 'Tema que da el color en el bloque needs',
	clk_video_id int(11) NULL COMMENT 'Video que ejemplifica, en el bloque needs',
	clk_summary text NULL COMMENT 'Texto explicativo, en el bloque needs',
	clk_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden dentro del bloque',
	PRIMARY KEY (clk_id),
	KEY clk_block_idx (clk_block, clk_order),
	CONSTRAINT fk_content_link_metric_group FOREIGN KEY (clk_metric_group_id) REFERENCES metric_group (lgr_id),
	CONSTRAINT fk_content_link_video FOREIGN KEY (clk_video_id) REFERENCES content_video (cvi_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_redirect (
	crd_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la redirección',
	crd_source varchar(255) NOT NULL COMMENT 'Ruta anterior, sin dominio ni barra final',
	crd_target varchar(500) NOT NULL COMMENT 'Dirección a la que se redirige',
	PRIMARY KEY (crd_id),
	UNIQUE KEY crd_source_unique (crd_source)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- Lugares

-- Qué recortes tienen ficha. El país es una fila más, cuyo recorte es el que contiene a CurrentCountryId.
CREATE TABLE content_place_level (
	cpl_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del nivel de lugar',
	cpl_clipping_region_id int(11) NOT NULL COMMENT 'Región de recorte cuyos ítems son los lugares de este nivel',
	cpl_caption varchar(60) NOT NULL COMMENT 'Nombre en singular: Provincia',
	cpl_caption_plural varchar(60) NOT NULL COMMENT 'Nombre en plural',
	cpl_slug varchar(60) NOT NULL COMMENT 'Parte de la dirección en /content/lugares/',
	cpl_order int(11) NOT NULL COMMENT 'Orden, del nivel más amplio al más pequeño',
	cpl_is_country tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: es el nivel del país; 0: no lo es',
	cpl_is_grouping tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: reúne lugares de otros niveles (regiones, aglomerados) y no figura en la ruta; 0: nivel común',
	cpl_is_enabled tinyint(1) NOT NULL DEFAULT 1 COMMENT '1: tiene fichas; 0: deshabilitado',
	PRIMARY KEY (cpl_id),
	UNIQUE KEY cpl_region_unique (cpl_clipping_region_id),
	UNIQUE KEY cpl_slug_unique (cpl_slug)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- En qué niveles se desagrega cada nivel. El primero por orden es el que listan las tarjetas de la ficha.
CREATE TABLE content_place_level_child (
	cph_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	cph_place_level_id int(11) NOT NULL COMMENT 'Nivel que se desagrega',
	cph_child_place_level_id int(11) NOT NULL COMMENT 'Nivel en que se desagrega',
	cph_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden. El primero es el que listan las tarjetas de la ficha',
	PRIMARY KEY (cph_id),
	UNIQUE KEY cph_pair_unique (cph_place_level_id, cph_child_place_level_id),
	CONSTRAINT fk_content_place_level_child_level FOREIGN KEY (cph_place_level_id) REFERENCES content_place_level (cpl_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_level_child_child FOREIGN KEY (cph_child_place_level_id) REFERENCES content_place_level (cpl_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Diferencias dentro de un lugar: en CABA un departamento es una comuna; en Buenos Aires, partido y municipio son lo mismo.
CREATE TABLE content_place_level_exception (
	cpx_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la excepción',
	cpx_place_level_id int(11) NOT NULL COMMENT 'Nivel de lugar al que se aplica',
	cpx_clipping_region_item_id int(11) NOT NULL COMMENT 'Lugar que contiene a los exceptuados, o el propio lugar',
	cpx_caption varchar(60) NULL COMMENT 'Nombre que reemplaza al del nivel, en singular',
	cpx_caption_plural varchar(60) NULL COMMENT 'Nombre que reemplaza al del nivel, en plural',
	cpx_hide tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: no se ofrecen fichas de este nivel ahí porque repiten otro; 0: se ofrecen',
	PRIMARY KEY (cpx_id),
	UNIQUE KEY cpx_level_item_unique (cpx_place_level_id, cpx_clipping_region_item_id),
	CONSTRAINT fk_content_place_level_exception_level FOREIGN KEY (cpx_place_level_id) REFERENCES content_place_level (cpl_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Lo que se muestra de cada lugar: una medida simple o una composición con varias categorías.
CREATE TABLE content_measure (
	cme_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la medida',
	cme_metric_id int(11) NOT NULL COMMENT 'Indicador del que sale (id publicado)',
	cme_key varchar(40) NOT NULL COMMENT 'Nombre estable: hogares_con_cloaca. Lo usan las videografías',
	cme_caption varchar(120) NOT NULL COMMENT 'Nombre que se muestra',
	cme_unit varchar(60) NOT NULL COMMENT 'Lo que se cuenta: hogares, personas, escuelas',
	cme_kind char(1) NOT NULL COMMENT 'Clase de medida. P: proporción; T: total; C: conteo de ubicaciones; R: total de otra medida por ubicación',
	cme_ratio_measure_id int(11) NULL COMMENT 'En la clase R, la medida que se divide (habitantes por escuela)',
	cme_metric_group_id int(11) NOT NULL COMMENT 'Tema de la medida (temática del catálogo)',
	cme_chart char(1) NULL COMMENT 'Gráfico de la ficha. B: barras de composición; F: filas comparadas; H: cabecera. Nulo: no se muestra en la ficha',
	cme_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden dentro del tema',
	PRIMARY KEY (cme_id),
	UNIQUE KEY cme_key_unique (cme_key),
	CONSTRAINT fk_content_measure_metric_group FOREIGN KEY (cme_metric_group_id) REFERENCES metric_group (lgr_id),
	CONSTRAINT fk_content_measure_ratio FOREIGN KEY (cme_ratio_measure_id) REFERENCES content_measure (cme_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_measure_category (
	cmc_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la categoría',
	cmc_measure_id int(11) NOT NULL COMMENT 'Medida a la que pertenece',
	cmc_caption varchar(60) NOT NULL COMMENT 'Nombre de la categoría. Vacío en las medidas simples',
	cmc_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden dentro de la medida',
	cmc_table_caption varchar(60) NULL COMMENT 'Encabezado en la tabla de lugares. Nulo: no es una columna',
	cmc_search_caption varchar(120) NULL COMMENT 'Nombre de la cifra en el buscador. Nulo: no se ofrece',
	PRIMARY KEY (cmc_id),
	KEY cmc_measure_idx (cmc_measure_id, cmc_order),
	CONSTRAINT fk_content_measure_category_measure FOREIGN KEY (cmc_measure_id) REFERENCES content_measure (cme_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- De qué variables sale cada categoría en cada edición. Es la única definición de dónde está el dato.
CREATE TABLE content_measure_category_source (
	cms_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la fuente',
	cms_measure_category_id int(11) NOT NULL COMMENT 'Categoría cuyo dato se define',
	cms_metric_version_id int(11) NOT NULL COMMENT 'Edición del indicador (id publicado)',
	cms_metric_version_level_id int(11) NOT NULL COMMENT 'Nivel más detallado con datos: radios o ubicaciones (id publicado)',
	cms_variable_id int(11) NOT NULL COMMENT 'Variable de la que sale el dato (id publicado)',
	cms_factor smallint(6) NOT NULL DEFAULT 1 COMMENT 'Signo con que se acumula la variable. 1: suma; -1: resta',
	cms_is_complement tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: se toma el total menos la variable; 0: se toma la variable',
	cms_is_excluded tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: la edición existe y no es comparable, por lo que no se muestra; 0: se muestra',
	cms_status char(1) NOT NULL DEFAULT 'P' COMMENT 'Revisión. P: propuesta por el sistema; C: confirmada',
	PRIMARY KEY (cms_id),
	UNIQUE KEY cms_category_version_variable_unique (cms_measure_category_id, cms_metric_version_id, cms_variable_id),
	KEY cms_version_idx (cms_metric_version_id),
	CONSTRAINT fk_content_measure_category_source_category FOREIGN KEY (cms_measure_category_id) REFERENCES content_measure_category (cmc_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cómo se nombra y cuándo se tomó cada edición de los lugares: «Censo 2010», 27/10/2010. La fecha hace falta para las tasas anuales.
CREATE TABLE content_edition (
	ced_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la edición',
	ced_edition varchar(20) NOT NULL COMMENT 'Año o rótulo de la edición, como figura en la cartografía (mvr_caption)',
	ced_caption varchar(80) NOT NULL COMMENT 'Nombre que se muestra: Censo 2010',
	ced_note varchar(120) NULL COMMENT 'Alcance que se muestra junto a la población: viviendas particulares',
	ced_date date NOT NULL COMMENT 'Fecha del relevamiento, para las tasas anuales',
	PRIMARY KEY (ced_id),
	UNIQUE KEY ced_edition_unique (ced_edition)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ------- Derivadas: se recalculan desde «studio» y al publicar. No se editan.
-- El recálculo actualiza cada lugar por su ítem de recorte, para que cpc_id no cambie.

CREATE TABLE content_place (
	cpc_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador interno del lugar',
	cpc_clipping_region_item_id int(11) NOT NULL COMMENT 'Ítem de recorte que es el lugar. Es el número que usan las direcciones',
	cpc_place_level_id int(11) NOT NULL COMMENT 'Nivel del lugar',
	cpc_parent_place_id int(11) NULL COMMENT 'Lugar más próximo que lo contiene y tiene ficha',
	cpc_caption varchar(100) NOT NULL COMMENT 'Nombre del lugar',
	cpc_search_text varchar(255) NOT NULL COMMENT 'Nombre propio y de sus contenedores, sin acentos y en minúsculas',
	cpc_population int(11) NULL COMMENT 'Población de la edición más reciente',
	cpc_outline mediumtext NULL COMMENT 'JSON: contorno, vecinos y fondo de la silueta, en un cuadro de 400 x 400',
	cpc_neighbors varchar(255) NULL COMMENT 'JSON: hasta 6 ids de ítems de recorte, primero los limítrofes',
	PRIMARY KEY (cpc_id),
	UNIQUE KEY cpc_clipping_region_item_unique (cpc_clipping_region_item_id),
	KEY cpc_level_population_idx (cpc_place_level_id, cpc_population),
	KEY cpc_parent_idx (cpc_parent_place_id),
	FULLTEXT KEY cpc_search_fulltext (cpc_search_text),
	CONSTRAINT fk_content_place_level FOREIGN KEY (cpc_place_level_id) REFERENCES content_place_level (cpl_id),
	CONSTRAINT fk_content_place_parent FOREIGN KEY (cpc_parent_place_id) REFERENCES content_place (cpc_id) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Lugares que reúne uno de un nivel con cpl_is_grouping (las regiones del país).
CREATE TABLE content_place_member (
	cpm_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	cpm_place_id int(11) NOT NULL COMMENT 'Lugar de un nivel que agrupa',
	cpm_member_place_id int(11) NOT NULL COMMENT 'Lugar reunido',
	PRIMARY KEY (cpm_id),
	UNIQUE KEY cpm_place_member_unique (cpm_place_id, cpm_member_place_id),
	KEY cpm_member_idx (cpm_member_place_id),
	CONSTRAINT fk_content_place_member_place FOREIGN KEY (cpm_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_member_member FOREIGN KEY (cpm_member_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_place_value (
	cpv_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del valor',
	cpv_place_id int(11) NOT NULL COMMENT 'Lugar',
	cpv_measure_category_id int(11) NOT NULL COMMENT 'Categoría de la medida',
	cpv_edition_id int(11) NOT NULL COMMENT 'Edición del dato',
	cpv_value double NOT NULL COMMENT 'Cantidad',
	cpv_total double NULL COMMENT 'Base de cálculo. Nulo en totales y conteos',
	PRIMARY KEY (cpv_id),
	UNIQUE KEY cpv_place_value_unique (cpv_place_id, cpv_measure_category_id, cpv_edition_id),
	KEY cpv_category_edition_idx (cpv_measure_category_id, cpv_edition_id),
	CONSTRAINT fk_content_place_value_place FOREIGN KEY (cpv_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_value_category FOREIGN KEY (cpv_measure_category_id) REFERENCES content_measure_category (cmc_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_value_edition FOREIGN KEY (cpv_edition_id) REFERENCES content_edition (ced_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_place_edition (
	cpe_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	cpe_place_id int(11) NOT NULL COMMENT 'Lugar',
	cpe_edition_id int(11) NOT NULL COMMENT 'Edición con datos para el lugar',
	cpe_is_comparable tinyint(1) NOT NULL COMMENT '1: comparable con la edición más reciente; 0: no comparable',
	PRIMARY KEY (cpe_id),
	UNIQUE KEY cpe_place_edition_unique (cpe_place_id, cpe_edition_id),
	CONSTRAINT fk_content_place_edition_place FOREIGN KEY (cpe_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_edition_edition FOREIGN KEY (cpe_edition_id) REFERENCES content_edition (ced_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Qué se calculó y con qué publicación. Si la cartografía se publica después, queda pendiente.
CREATE TABLE content_calculation (
	cca_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del cálculo',
	cca_kind varchar(20) NOT NULL COMMENT 'Qué se calculó. places: lugares; values: valores; slides: láminas; videographies: videografías',
	cca_metric_version_id int(11) NULL COMMENT 'Edición del indicador que se usó (id publicado)',
	cca_work_id int(11) NULL COMMENT 'Cartografía que se usó (id publicado)',
	cca_status char(1) NOT NULL COMMENT 'Estado. V: vigente; P: pendiente; E: con error',
	cca_error text NULL COMMENT 'Mensaje del error',
	cca_rows int(11) NULL COMMENT 'Cantidad de filas generadas',
	cca_update datetime NOT NULL COMMENT 'Fecha y hora del cálculo',
	PRIMARY KEY (cca_id),
	UNIQUE KEY cca_kind_version_unique (cca_kind, cca_metric_version_id),
	KEY cca_status_idx (cca_status)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- Láminas del inicio

CREATE TABLE content_variable_text (
	cvx_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del texto',
	cvx_variable_id int(11) NOT NULL COMMENT 'Variable que se describe (id publicado)',
	cvx_unit_singular varchar(120) NULL COMMENT 'Unidad en singular: hogar que alquila su vivienda',
	cvx_unit_plural varchar(120) NULL COMMENT 'Unidad en plural',
	cvx_predicate_singular varchar(120) NULL COMMENT 'Predicado en singular: alquila su vivienda',
	cvx_predicate_plural varchar(120) NULL COMMENT 'Predicado en plural',
	cvx_scope varchar(160) NULL COMMENT 'Alcance, si no cubre todo el país o todo el fenómeno: pagados con SUBE',
	cvx_count_is_informative tinyint(1) NOT NULL DEFAULT 1 COMMENT '1: la cantidad de registros informa; 0: no informa (zonas de una lengua)',
	cvx_is_weighted tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: la cantidad está ponderada y no se escribe; 0: se escribe',
	cvx_grouping_labels text NULL COMMENT 'JSON: ids de categorías que agrupan a otras',
	PRIMARY KEY (cvx_id),
	UNIQUE KEY cvx_variable_unique (cvx_variable_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_slide (
	csl_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la lámina',
	csl_type varchar(20) NOT NULL COMMENT 'Clase de lámina. question: pregunta; amount: cantidad; share: proporción; periods: períodos; names: nombres; bands: franjas; change: cambio; territory: territorio; presentation: presentación; manual: hecha a mano',
	csl_work_id int(11) NULL COMMENT 'Cartografía de la lámina (id publicado)',
	csl_boundary_id int(11) NULL COMMENT 'Delimitación que se presenta. Una lámina tiene cartografía o delimitación',
	csl_metric_id int(11) NULL COMMENT 'Indicador (id publicado)',
	csl_metric_version_id int(11) NULL COMMENT 'Edición del indicador (id publicado)',
	csl_metric_version_level_id int(11) NULL COMMENT 'Nivel de la edición (id publicado)',
	csl_variable_id int(11) NULL COMMENT 'Variable (id publicado)',
	csl_recipe mediumtext NOT NULL COMMENT 'JSON: cifras, categorías, dibujo y reglas aplicadas. Se rehace, no se edita',
	csl_recipe_hash char(40) NOT NULL COMMENT 'Huella de la receta, para saber si un recálculo la cambió',
	csl_text varchar(200) NOT NULL COMMENT 'Frase generada',
	csl_custom_text varchar(200) NULL COMMENT 'Frase corregida, con las mismas llaves de la plantilla',
	csl_status char(1) NOT NULL DEFAULT 'P' COMMENT 'Revisión. P: propuesta; A: aprobada; R: rechazada',
	csl_status_reason varchar(255) NULL COMMENT 'Motivo del estado',
	csl_status_user_id int(11) NULL COMMENT 'Usuario que fijó el estado',
	csl_last_shown date NULL COMMENT 'Última fecha en que se mostró',
	csl_update datetime NOT NULL COMMENT 'Fecha y hora de la última modificación',
	PRIMARY KEY (csl_id),
	KEY csl_work_status_idx (csl_work_id, csl_status),
	KEY csl_variable_idx (csl_variable_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- La selección del día es igual para todas las personas y se puede revisar o cambiar por anticipado.
CREATE TABLE content_slide_day (
	csd_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	csd_date date NOT NULL COMMENT 'Día en que se muestra',
	csd_order int(11) NOT NULL COMMENT 'Posición dentro del día',
	csd_slide_id int(11) NOT NULL COMMENT 'Lámina',
	csd_is_fixed tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: elegida a mano y el sorteo no la cambia; 0: sorteada',
	PRIMARY KEY (csd_id),
	UNIQUE KEY csd_slide_day_unique (csd_date, csd_order),
	CONSTRAINT fk_content_slide_day_slide FOREIGN KEY (csd_slide_id) REFERENCES content_slide (csl_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- Uso e historia

-- Lo visto por quien inició sesión. Sin sesión queda en el navegador.
CREATE TABLE content_user_view (
	cvu_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del registro',
	cvu_user_id int(11) NOT NULL COMMENT 'Usuario',
	cvu_content varchar(60) NOT NULL COMMENT 'Contenido visto, como tipo e id: video/12, place/79082/salud, work/3701',
	cvu_date datetime NOT NULL COMMENT 'Fecha y hora en que se vio por última vez',
	PRIMARY KEY (cvu_id),
	UNIQUE KEY cvu_user_view_unique (cvu_user_id, cvu_content),
	KEY cvu_user_date_idx (cvu_user_id, cvu_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_history (
	chi_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del cambio',
	chi_table varchar(40) NOT NULL COMMENT 'Tabla modificada',
	chi_row_id int(11) NOT NULL COMMENT 'Id de la fila modificada en esa tabla',
	chi_user_id int(11) NOT NULL COMMENT 'Usuario que hizo el cambio',
	chi_date datetime NOT NULL COMMENT 'Fecha y hora del cambio',
	chi_previous mediumtext NULL COMMENT 'JSON de la fila antes del cambio. Nulo en un alta',
	PRIMARY KEY (chi_id),
	KEY chi_table_row_idx (chi_table, chi_row_id, chi_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- ---------------------------------------------------------------- Firmas de caché

-- VersionUpdater::Increment solo actualiza: las filas tienen que existir.
INSERT INTO version (ver_name, ver_value) VALUES
	('CONTENT_EDIT', 1),
	('CONTENT_PLACES', 1),
	('CONTENT_SLIDES', 1),
	('CONTENT_VIDEOGRAPHIES', 1);

-- ---------------------------------------------------------------- Uso de los videos

-- Los archivos los entrega el servidor web sin pasar por PHP: el tráfico se estima con lo que informa el reproductor.
CREATE TABLE content_video_usage (
	cvs_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del registro',
	cvs_video_id int(11) NOT NULL COMMENT 'Video',
	cvs_month char(7) NOT NULL COMMENT 'Mes, con formato AAAA-MM',
	cvs_plays int(11) NOT NULL DEFAULT 0 COMMENT 'Reproducciones iniciadas',
	cvs_halves int(11) NOT NULL DEFAULT 0 COMMENT 'Reproducciones que llegaron a la mitad',
	cvs_ends int(11) NOT NULL DEFAULT 0 COMMENT 'Reproducciones que llegaron al final',
	cvs_bytes bigint(20) NOT NULL DEFAULT 0 COMMENT 'Tráfico estimado en bytes: peso del archivo por la fracción reproducida',
	PRIMARY KEY (cvs_id),
	UNIQUE KEY cvs_video_usage_unique (cvs_video_id, cvs_month),
	KEY cvs_month_idx (cvs_month),
	CONSTRAINT fk_content_video_usage_video FOREIGN KEY (cvs_video_id) REFERENCES content_video (cvi_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;


UPDATE version SET ver_value = '159' WHERE ver_name = 'DB';