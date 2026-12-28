
-- ============ 159 - content_etapa1.sql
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

-- ============ 161 - content_etapa2.sql
-- Datos iniciales de /content. Se ejecuta una vez, después-- Etapa 2 (lugares). Se ejecuta una vez, después de content_etapa1.sql.
-- Luego hay que volver a ejecutar content_datos_iniciales.sql, que no duplica lo ya cargado.
SET NAMES utf8mb4;

ALTER TABLE content_place
	ADD COLUMN cpc_has_page tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: alcanza los mínimos y tiene ficha; 0: no la tiene' AFTER cpc_population,
	ADD KEY cpc_page_level_idx (cpc_has_page, cpc_place_level_id, cpc_population);

ALTER TABLE content_place_edition
	ADD COLUMN cpe_area_m2 double NULL COMMENT 'Superficie de las geografías asignadas al lugar en la edición',
	ADD COLUMN cpe_covered_population double NULL COMMENT 'Población de las geografías con dato de la medida de referencia';

ALTER TABLE content_measure_category_source
	ADD COLUMN cms_exclusion_reason varchar(255) NULL COMMENT 'Por qué la edición no es comparable, cuando está excluida' AFTER cms_is_excluded;

UPDATE version SET ver_value = '161' WHERE ver_name = 'DB';

-- ============ 162 - content_etapa2_delimitaciones.sql
-- Cada nivel de lugar pasa a tomar una delimitación completa, que puede reunir varios recortes.
-- Se ejecuta una vez, después de content_etapa2.sql, y luego se vuelve a ejecutar content_datos_iniciales.sql.
SET NAMES utf8mb4;

-- Los niveles se habían cargado con números de delimitación como si fueran de recorte: se rehacen, salvo el país.
DELETE content_place FROM content_place JOIN content_place_level ON cpl_id = cpc_place_level_id WHERE cpl_is_country = 0;
DELETE FROM content_place_level WHERE cpl_is_country = 0;

ALTER TABLE content_place_level
	DROP INDEX cpl_region_unique,
	CHANGE cpl_clipping_region_id cpl_boundary_id int(11) NULL COMMENT 'Delimitación cuyos ítems son los lugares del nivel. Nulo: el país',
	ADD UNIQUE KEY cpl_boundary_unique (cpl_boundary_id);

UPDATE content_place_level SET cpl_boundary_id = NULL;

-- Variables de medidas que esta base no tiene.
DELETE FROM content_measure_category_source WHERE NOT EXISTS (SELECT 1 FROM metric_version
	JOIN metric_version_level ON mvl_metric_version_id = mvr_id
	JOIN variable ON mvv_metric_version_level_id = mvl_id
	WHERE mvr_id = cms_metric_version_id AND mvl_id = cms_metric_version_level_id AND mvv_id = cms_variable_id);

-- «Suscribirse» pasa a la segunda columna del pie, arriba de «Catálogo».
UPDATE content_link SET clk_block = 'footer_data', clk_order = -1 WHERE clk_block = 'footer_site' AND clk_url = 'suscribirse';

UPDATE version SET ver_value = '162' WHERE ver_name = 'DB';

-- ============ 163 - content_datos_iniciales.sql
-- Datos iniciales de /content. Se ejecuta después de content_etapa2_delimitaciones.sql; puede repetirse.
-- Los videos quedan como borradores: se publican desde /studio.
SET NAMES utf8mb4;

-- ---------------------------------------------------------------- Temas
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'poblacion', lgr_palette = 'celeste' WHERE lgr_caption = 'Población' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'educacion', lgr_palette = 'lila' WHERE lgr_caption = 'Educación' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'salud', lgr_palette = 'verde' WHERE lgr_caption = 'Salud' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = 'Trabajo', lgr_slug = 'trabajo', lgr_palette = 'indigo' WHERE lgr_caption = 'Trabajo y seguridad social' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'cultura', lgr_palette = 'oliva' WHERE lgr_caption = 'Cultura y deporte' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'historia', lgr_palette = 'amarillo' WHERE lgr_caption = 'Censos históricos' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'servicios', lgr_palette = 'turquesa' WHERE lgr_caption = 'Servicios' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = 'Participación ciudadana', lgr_slug = 'participacion', lgr_palette = 'pizarra' WHERE lgr_caption = 'Resultados electorales y participación ciudadana' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'justicia', lgr_palette = 'arena' WHERE lgr_caption = 'Justicia y derechos humanos' AND lgr_slug IS NULL;
UPDATE metric_group SET lgr_short_caption = NULL, lgr_slug = 'habitat', lgr_palette = 'durazno' WHERE lgr_caption = 'Hábitat' AND lgr_slug IS NULL;

-- ---------------------------------------------------------------- Tipos de video
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Presentación de cartografía', 'Cartografías presentadas', 'cartografias', '1', '720p', 'cartografia' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'cartografias');
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Dato', 'Datos', 'datos', '2', '720p', 'datos' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'datos');
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Caso de uso', 'Casos de uso', 'casos', '3', '1080p', 'casos' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'casos');
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Tutorial', 'Tutoriales', 'tutoriales', '4', '1080p', 'tutoriales' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'tutoriales');
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Concepto', 'Qué son', 'que-son', '5', '720p', 'que_son' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'que-son');
INSERT INTO content_video_type (cvt_caption, cvt_caption_plural, cvt_slug, cvt_order, cvt_profile, cvt_file_prefix) SELECT 'Novedad', 'Novedades', 'novedades', '6', '720p', 'novedades' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video_type WHERE cvt_slug = 'novedades');

-- ---------------------------------------------------------------- Ediciones
INSERT INTO content_edition (ced_edition, ced_caption, ced_note, ced_date) SELECT '1991', 'Censo 1991', 'viviendas particulares', '1991-05-15' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_edition WHERE ced_edition = '1991');
INSERT INTO content_edition (ced_edition, ced_caption, ced_note, ced_date) SELECT '2001', 'Censo 2001', 'viviendas particulares', '2001-11-17' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_edition WHERE ced_edition = '2001');
INSERT INTO content_edition (ced_edition, ced_caption, ced_note, ced_date) SELECT '2010', 'Censo 2010', 'viviendas particulares', '2010-10-27' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_edition WHERE ced_edition = '2010');
INSERT INTO content_edition (ced_edition, ced_caption, ced_note, ced_date) SELECT '2022', 'Censo 2022', 'viviendas particulares', '2022-05-18' FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_edition WHERE ced_edition = '2022');

-- ---------------------------------------------------------------- Niveles de lugar
INSERT INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT NULL, 'País', 'Países', 'paises', 1, 1, 0, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_place_level WHERE cpl_is_country = 1);
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Región', 'Regiones', 'regiones', 2, 0, 1, 1 FROM boundary WHERE bou_id = 3;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Provincia', 'Provincias', 'provincias', 3, 0, 0, 1 FROM boundary WHERE bou_id = 1;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Municipio', 'Municipios', 'municipios', 4, 0, 0, 1 FROM boundary WHERE bou_id = 2;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Departamento', 'Departamentos', 'departamentos', 5, 0, 0, 1 FROM boundary WHERE bou_id = 4;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Localidad', 'Localidades', 'localidades', 6, 0, 0, 1 FROM boundary WHERE bou_id = 11;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Barrio', 'Barrios', 'barrios', 7, 0, 0, 1 FROM boundary WHERE bou_id = 10;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Aglomerado', 'Aglomerados', 'aglomerados', 8, 0, 1, 0 FROM boundary WHERE bou_id = 9;
INSERT IGNORE INTO content_place_level (cpl_boundary_id, cpl_caption, cpl_caption_plural, cpl_slug, cpl_order, cpl_is_country, cpl_is_grouping, cpl_is_enabled) SELECT bou_id, 'Zona', 'Zonas', 'conurbano', 9, 0, 1, 0 FROM boundary WHERE bou_id = 23;
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'regiones' WHERE parent.cpl_slug = 'paises';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 1 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'provincias' WHERE parent.cpl_slug = 'paises';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'provincias' WHERE parent.cpl_slug = 'regiones';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'departamentos' WHERE parent.cpl_slug = 'provincias';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 1 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'municipios' WHERE parent.cpl_slug = 'provincias';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 2 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'localidades' WHERE parent.cpl_slug = 'provincias';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 3 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'barrios' WHERE parent.cpl_slug = 'provincias';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'localidades' WHERE parent.cpl_slug = 'municipios';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 1 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'barrios' WHERE parent.cpl_slug = 'municipios';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'localidades' WHERE parent.cpl_slug = 'departamentos';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 1 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'barrios' WHERE parent.cpl_slug = 'departamentos';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'barrios' WHERE parent.cpl_slug = 'localidades';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'localidades' WHERE parent.cpl_slug = 'aglomerados';
INSERT IGNORE INTO content_place_level_child (cph_place_level_id, cph_child_place_level_id, cph_order) SELECT parent.cpl_id, child.cpl_id, 0 FROM content_place_level AS parent JOIN content_place_level AS child ON child.cpl_slug = 'municipios' WHERE parent.cpl_slug = 'conurbano';
INSERT IGNORE INTO content_place_level_exception (cpx_place_level_id, cpx_clipping_region_item_id, cpx_caption, cpx_caption_plural, cpx_hide) SELECT level.cpl_id, cli_id, 'Ciudad autónoma', 'Ciudades autónomas', 0 FROM content_place_level AS level JOIN content_place_level AS container ON container.cpl_slug = 'provincias' JOIN clipping_region_item ON cli_clipping_region_id IN (SELECT bcr_clipping_region_id FROM boundary_version_clipping_region WHERE bcr_boundary_version_id = (SELECT bvr_id FROM boundary_version WHERE bvr_boundary_id = container.cpl_boundary_id ORDER BY bvr_caption DESC, bvr_id DESC LIMIT 1)) AND cli_caption = 'Ciudad Autónoma de Buenos Aires' WHERE level.cpl_slug = 'provincias';
INSERT IGNORE INTO content_place_level_exception (cpx_place_level_id, cpx_clipping_region_item_id, cpx_caption, cpx_caption_plural, cpx_hide) SELECT level.cpl_id, cli_id, 'Comuna', 'Comunas', 0 FROM content_place_level AS level JOIN content_place_level AS container ON container.cpl_slug = 'provincias' JOIN clipping_region_item ON cli_clipping_region_id IN (SELECT bcr_clipping_region_id FROM boundary_version_clipping_region WHERE bcr_boundary_version_id = (SELECT bvr_id FROM boundary_version WHERE bvr_boundary_id = container.cpl_boundary_id ORDER BY bvr_caption DESC, bvr_id DESC LIMIT 1)) AND cli_caption = 'Ciudad Autónoma de Buenos Aires' WHERE level.cpl_slug = 'departamentos';
INSERT IGNORE INTO content_place_level_exception (cpx_place_level_id, cpx_clipping_region_item_id, cpx_caption, cpx_caption_plural, cpx_hide) SELECT level.cpl_id, cli_id, NULL, NULL, 1 FROM content_place_level AS level JOIN content_place_level AS container ON container.cpl_slug = 'provincias' JOIN clipping_region_item ON cli_clipping_region_id IN (SELECT bcr_clipping_region_id FROM boundary_version_clipping_region WHERE bcr_boundary_version_id = (SELECT bvr_id FROM boundary_version WHERE bvr_boundary_id = container.cpl_boundary_id ORDER BY bvr_caption DESC, bvr_id DESC LIMIT 1)) AND cli_caption = 'Buenos Aires' WHERE level.cpl_slug = 'departamentos';

-- ---------------------------------------------------------------- Medidas
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 627601, 'poblacion', 'Población', 'personas', 'T', lgr_id, 'H', 1 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 627701, 'hogares', 'Hogares', 'hogares', 'T', lgr_id, 'H', 2 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 12301, 'edades', 'Edades', 'personas', 'P', lgr_id, 'B', 3 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6401, 'tenencia', 'Tenencia de la vivienda', 'hogares', 'P', lgr_id, 'B', 4 FROM metric_group WHERE lgr_slug = 'habitat';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137701, 'cobertura', 'Población con obra social o prepaga', 'personas', 'P', lgr_id, 'F', 5 FROM metric_group WHERE lgr_slug = 'salud';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 8701, 'secundaria', 'Población de 18 años y más con secundaria completa', 'personas', 'P', lgr_id, 'F', 6 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494601, 'solas', 'Hogares de personas solas', 'hogares', 'P', lgr_id, 'F', 7 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6301, 'agua', 'Hogares con agua de red', 'hogares', 'P', lgr_id, 'F', 8 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 3701, 'cloaca', 'Hogares con cloaca', 'hogares', 'P', lgr_id, 'F', 9 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 3801, 'primarias', 'Escuelas primarias', 'escuelas', 'C', lgr_id, NULL, 10 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 3801, 'habitantes_por_primaria', 'Habitantes por escuela primaria', 'habitantes por escuela', 'R', lgr_id, 'F', 11 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, 'Población', NULL FROM content_measure WHERE cme_key = 'poblacion' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'hogares' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '0 a 17', 0, NULL, NULL FROM content_measure WHERE cme_key = 'edades' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '0 a 17');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '18 a 29', 1, NULL, NULL FROM content_measure WHERE cme_key = 'edades' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '18 a 29');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '30 a 54', 2, NULL, NULL FROM content_measure WHERE cme_key = 'edades' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '30 a 54');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '55 a 69', 3, NULL, NULL FROM content_measure WHERE cme_key = 'edades' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '55 a 69');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '70 y más', 4, NULL, 'Población de 70 años y más' FROM content_measure WHERE cme_key = 'edades' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '70 y más');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, 'Propietarios', 0, NULL, NULL FROM content_measure WHERE cme_key = 'tenencia' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = 'Propietarios');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, 'Inquilinos', 1, 'Hogares inquilinos', 'Hogares inquilinos' FROM content_measure WHERE cme_key = 'tenencia' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = 'Inquilinos');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, 'Otra situación', 2, NULL, NULL FROM content_measure WHERE cme_key = 'tenencia' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = 'Otra situación');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, 'Obra social o prepaga', 'Población con obra social o prepaga' FROM content_measure WHERE cme_key = 'cobertura' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, 'Secundaria completa', 'Población de 18 años y más con secundaria completa' FROM content_measure WHERE cme_key = 'secundaria' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, 'Hogares de personas solas' FROM content_measure WHERE cme_key = 'solas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, 'Agua de red', 'Hogares con agua de red' FROM content_measure WHERE cme_key = 'agua' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, 'Cloaca', 'Hogares con cloaca' FROM content_measure WHERE cme_key = 'cloaca' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'primarias' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
UPDATE content_measure AS measure JOIN content_measure AS ratio ON ratio.cme_key = 'poblacion' SET measure.cme_ratio_measure_id = ratio.cme_id WHERE measure.cme_key = 'habitantes_por_primaria';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'habitantes_por_primaria' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767101, 822201, 1431601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767101 AND mvl_id = 822201 AND mvv_id = 1431601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767001, 822101, 1431501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767001 AND mvl_id = 822101 AND mvv_id = 1431501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 766901, 822001, 1431401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 766901 AND mvl_id = 822001 AND mvv_id = 1431401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 766801, 821901, 1431301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 766801 AND mvl_id = 821901 AND mvv_id = 1431301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767501, 823401, 1433901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767501 AND mvl_id = 823401 AND mvv_id = 1433901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767401, 823301, 1433801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767401 AND mvl_id = 823301 AND mvv_id = 1433801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767301, 823201, 1433701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767301 AND mvl_id = 823201 AND mvv_id = 1433701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 767201, 823101, 1433601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 767201 AND mvl_id = 823101 AND mvv_id = 1433601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13201, 21901, 44701, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '0 a 17' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 44701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11101, 19601, 39001, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '0 a 17' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11001, 19501, 37801, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '0 a 17' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 37801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563901, 596801, 1000501, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '0 a 17' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13201, 21901, 44801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 44801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11101, 19601, 39101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11001, 19501, 37901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 37901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563901, 596801, 1000601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13201, 21901, 44901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '30 a 54' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 44901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11101, 19601, 39201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '30 a 54' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11001, 19501, 38001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '30 a 54' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 38001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563901, 596801, 1000701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '30 a 54' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13201, 21901, 45001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '55 a 69' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 45001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11101, 19601, 39301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '55 a 69' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11001, 19501, 38101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '55 a 69' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 38101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563901, 596801, 1000801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '55 a 69' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13201, 21901, 45101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '70 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 45101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11101, 19601, 39401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '70 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11001, 19501, 38301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '70 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 38301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563901, 596801, 1000901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'edades' AND cmc_caption = '70 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 12501, 21001, 41601, 1, 0, 1, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Propietarios' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12501 AND mvl_id = 21001 AND mvv_id = 41601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10301, 18701, 34901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Propietarios' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10301 AND mvl_id = 18701 AND mvv_id = 34901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 3501, 11801, 23401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Propietarios' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3501 AND mvl_id = 11801 AND mvv_id = 23401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 561501, 595601, 995901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Propietarios' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561501 AND mvl_id = 595601 AND mvv_id = 995901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 12501, 21001, 41801, 1, 0, 1, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Inquilinos' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12501 AND mvl_id = 21001 AND mvv_id = 41801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10301, 18701, 35001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Inquilinos' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10301 AND mvl_id = 18701 AND mvv_id = 35001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 3501, 11801, 23501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Inquilinos' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3501 AND mvl_id = 11801 AND mvv_id = 23501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 561501, 595601, 996001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Inquilinos' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561501 AND mvl_id = 595601 AND mvv_id = 996001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 12501, 21001, 41901, 1, 0, 1, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Otra situación' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12501 AND mvl_id = 21001 AND mvv_id = 41901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10301, 18701, 35101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Otra situación' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10301 AND mvl_id = 18701 AND mvv_id = 35101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 3501, 11801, 23601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Otra situación' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3501 AND mvl_id = 11801 AND mvv_id = 23601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 561501, 595601, 996101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'tenencia' AND cmc_caption = 'Otra situación' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561501 AND mvl_id = 595601 AND mvv_id = 996101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 151501, 185301, 275801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cobertura' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151501 AND mvl_id = 185301 AND mvv_id = 275801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 151501, 185301, 275901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cobertura' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151501 AND mvl_id = 185301 AND mvv_id = 275901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 151501, 185301, 276001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cobertura' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151501 AND mvl_id = 185301 AND mvv_id = 276001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 579801, 617301, 1071301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cobertura' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 579801 AND mvl_id = 617301 AND mvv_id = 1071301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 13101, 21801, 44401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13101 AND mvl_id = 21801 AND mvv_id = 44401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10701, 19201, 42701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10701 AND mvl_id = 19201 AND mvv_id = 42701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 5801, 14101, 42401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 5801 AND mvl_id = 14101 AND mvv_id = 42401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 563801, 596501, 998801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563801 AND mvl_id = 596501 AND mvv_id = 998801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1087201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1079001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1079001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 11801, 20301, 40401, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'agua' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11801 AND mvl_id = 20301 AND mvv_id = 40401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 9301, 17701, 32901, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'agua' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 9301 AND mvl_id = 17701 AND mvv_id = 32901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 3401, 11701, 23201, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'agua' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3401 AND mvl_id = 11701 AND mvv_id = 23201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 560401, 595501, 995601, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'agua' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 560401 AND mvl_id = 595501 AND mvv_id = 995601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 801, 9101, 17601, 1, 1, 1, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cloaca' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 801 AND mvl_id = 9101 AND mvv_id = 17601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 701, 9001, 17501, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cloaca' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 701 AND mvl_id = 9001 AND mvv_id = 17501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 501, 8801, 17301, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cloaca' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 501 AND mvl_id = 8801 AND mvv_id = 17301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 561301, 595201, 994901, 1, 1, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cloaca' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561301 AND mvl_id = 595201 AND mvv_id = 994901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 1101, 9401, 17901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 1101 AND mvl_id = 9401 AND mvv_id = 17901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 144301, 178101, 267201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 144301 AND mvl_id = 178101 AND mvv_id = 267201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 550401, 585301, 968601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 550401 AND mvl_id = 585301 AND mvv_id = 968601);
-- Respaldo para bases sin las cartografías de población: usa «Densidad de población» (12201).
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 12901, 21601, 43101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12901 AND mvl_id = 21601 AND mvv_id = 43101) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 12201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10901, 19401, 36601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10901 AND mvl_id = 19401 AND mvv_id = 36601) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 12201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 10601, 19101, 35701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10601 AND mvl_id = 19101 AND mvv_id = 35701) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 12201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 560101, 596701, 999801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'poblacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 560101 AND mvl_id = 596701 AND mvv_id = 999801) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 12201);
-- Cuando están las fuentes propias, el respaldo se quita para no contar dos veces.
DELETE fallback FROM content_measure_category_source AS fallback JOIN metric_version AS fallback_version ON fallback_version.mvr_id = fallback.cms_metric_version_id JOIN content_measure_category_source AS own ON own.cms_measure_category_id = fallback.cms_measure_category_id JOIN metric_version AS own_version ON own_version.mvr_id = own.cms_metric_version_id WHERE fallback_version.mvr_metric_id = 12201 AND own_version.mvr_metric_id <> 12201;

-- ---------------------------------------------------------------- Enlaces
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Institucional', 'institucional', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Institucional');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Novedades', 'novedades', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Novedades');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Contacto', 'contacto', NULL, 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Contacto');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_data', 'Suscribirse', 'suscribirse', NULL, -1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_url = 'suscribirse' AND clk_block = 'footer_data');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_data', 'Catálogo', 'catalogo', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_data' AND clk_caption = 'Catálogo');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_data', 'Ayuda', '/ayuda', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_data' AND clk_caption = 'Ayuda');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'YouTube', 'https://youtube.com/c/poblaciones', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'YouTube');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'Instagram', 'https://instagram.com/poblacionesar', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'Instagram');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'Facebook', 'https://facebook.com/poblacionesar', NULL, 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'Facebook');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'X', 'https://x.com/poblacionesar', NULL, 3 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'X');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'header_logo', 'Poblaciones', NULL, 'logos/poblaciones.png', 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'header_logo');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_logo', 'CONICET', NULL, 'logos/logo_conicet.png', 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_logo' AND clk_caption = 'CONICET');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_logo', 'Observatorio de la Deuda Social Argentina', NULL, 'logos/logo_odsa.png', 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_logo' AND clk_caption = 'Observatorio de la Deuda Social Argentina');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_logo', 'Universidad Católica Argentina', NULL, 'logos/logo_uca.png', 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_logo' AND clk_caption = 'Universidad Católica Argentina');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Publicaciones recientes', 'recent', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Publicaciones recientes');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Lugares', 'places', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Lugares');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Hacer mapas', 'maps', NULL, 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Hacer mapas');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'En un minuto', 'vertical', NULL, 3 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'En un minuto');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Casos de uso', 'type:casos', NULL, 4 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Casos de uso');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Salud', 'topic:salud', NULL, 5 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Salud');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Educación', 'topic:educacion', NULL, 6 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Educación');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Hábitat', 'topic:habitat', NULL, 7 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Hábitat');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'home_row', 'Cultura y deporte', 'topic:cultura', NULL, 8 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'home_row' AND clk_caption = 'Cultura y deporte');

-- ---------------------------------------------------------------- Redirecciones
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('institucional', '/content/institucional');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('contacto', '/content/contacto');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('terminos', '/content/terminos');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('privacidad', '/content/privacidad');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('catalogo', '/content/catalogo');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/11/02/proyecciones-de-poblacion-2015-2033', '/content/cartografia/353101');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/28/organizacion-territorial-de-la-gestion-educativa-en-argentina', '/content/delimitacion/26');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/22/mortalidad-infantil-2024', '/content/cartografia/352001');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/27/indice-de-vulnerabilidad-sanitaria-2022-2025', '/content/cartografia/19501');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/24/estratificacion-y-desigualdad-social-2022', '/content/cartografia/324001');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/21/mapa-de-inquilinizacion-en-argentina-1991-2022', '/content/cartografia/341301');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/07/estadisticas-vitales-2024', '/content/cartografia/341001');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/20/actualizacion-establecimientos-de-salud-2025', '/content/cartografia/311101');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/18/areas-desmontadas-en-el-chaco-seco-argentino-1976-2023', '/content/cartografia/221701');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/13/dispositivos-de-la-red-sedronar', '/content/cartografia/297701');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/09/04/basurales-rellenos-sanitarios-y-plantas-de-tratamiento', '/content/cartografia/286401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/08/19/elecciones-presidenciales-2023', '/content/cartografia/263401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/05/28/mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', '/content/cartografia/81801');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/04/29/parques-nacionales-de-argentina', '/content/cartografia/276501');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/02/19/mapa-educativo-2024', '/content/cartografia/225201');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/14/habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/cartografia/229301');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/13/poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/cartografia/229401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/12/educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/cartografia/228501');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/11/empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/cartografia/228601');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/03/27/relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021', '/content/cartografia/173401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/12/22/registro-nacional-de-barrios-populares-renabap-2023', '/content/cartografia/191801');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/12/13/comedores-y-merenderos-comunitarios-libres-del-sur', '/content/cartografia/174601');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/08/22/registro-nacional-de-comedores-y-merenderos-comunitarios-renacom', '/content/cartografia/173801');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/28/elevacion-precipitaciones-y-temperaturas', '/content/cartografia/167401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/23/actualizacion-de-infraestructura-agentes-y-actividades-culturales', '/content/cartografia/145401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/05/establecimientos-para-actividades-deportivas-2023', '/content/cartografia/166101');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/05/04/malnutricion-infantil-en-comedores-comunitarios-2021', '/content/cartografia/84601');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/03/07/cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010', '/content/cartografia/83401');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/10/27/entorno-urbano-2001-2010', '/content/cartografia/83301');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/urbanizaciones-cerradas', '/content/cartografia/7001');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/centros-clandestinos-de-detencion', '/content/cartografia/3901');

-- ---------------------------------------------------------------- Videos

-- capacitacion_2_panel_de_estadisticas
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Interpretar el panel de estadísticas', 'interpretar-el-panel-de-estadisticas', 'En este video aprendemos a interpretar el panel de estadísticas de Poblaciones con la situación del acceso al agua de red en Santa Fe: vemos las categorías y el total, pasamos del porcentaje a la cantidad, ordenamos los departamentos con el ranking, comparamos con el censo de 2010, seleccionamos el departamento General López, fijamos el nivel de radios, filtramos las áreas rurales y apagamos categorías. Al final vemos dónde descargar los datos y guardar el mapa como imagen.', 'D', '2026-12-22', 0, 255, 1920, 1080, 'En este video aprendemos a interpretar el panel de estadísticas de Poblaciones con la situación del acceso al agua de red en Santa Fe: vemos las categorías y el total, pasamos del porcentaje a la cantidad, ordenamos los departamentos con el ranking, comparamos con el censo de 2010, seleccionamos el departamento General López, fijamos el nivel de radios, filtramos las áreas rurales y apagamos categorías. Al final vemos dónde descargar los datos y guardar el mapa como imagen.

Datos: Indicadores de los Censos Nacionales de Población, Hogares y Viviendas 2010 y 2022, publicados en Poblaciones.

Mapa: https://mapa.poblaciones.org', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Shixart1985, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Filling_a_glass_with_water_in_a_kitchen_sink_closeup.jpg
Apertura. Foto: TitiNicola, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Puente_colgante_Santa_Fe_1_atardecer.jpg', 'tutorials/tutoriales_interpretar_el_panel_de_estadisticas.mp4', 'af1fdddb', 24079523, 'tutorials/tutoriales_interpretar_el_panel_de_estadisticas.jpg', '297ef19f', 'capacitacion_2_panel_de_estadisticas_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas';

-- cartografia_actividades_deportivas_2023_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Establecimientos para actividades deportivas (2023)', 'establecimientos-para-actividades-deportivas-2023', 'Clubes, gimnasios e instalaciones municipales de Argentina, con la ubicación, el nombre, el teléfono y la modalidad de funcionamiento de cada uno.', 'D', '2026-12-27', 1, 57, 720, 1280, 'Clubes, gimnasios e instalaciones municipales de Argentina, con la ubicación, el nombre, el teléfono y la modalidad de funcionamiento de cada uno.

Fuente: OpenStreetMap, 2023.

Mapa: https://mapa.poblaciones.org/map/166101

#Deporte #Clubes #Poblaciones', 'Música: Water Droplets on the River, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_establecimientos_para_actividades_deportivas_2023_reel.mp4', '0368fa59', 3063282, 'reels/cartografia_establecimientos_para_actividades_deportivas_2023_reel.jpg', '0e060033', 'cartografia_actividades_deportivas_2023_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'establecimientos-para-actividades-deportivas-2023');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'cultura' WHERE cvi_slug = 'establecimientos-para-actividades-deportivas-2023';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 166101, 0 FROM content_video WHERE cvi_slug = 'establecimientos-para-actividades-deportivas-2023' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 166101);

-- cartografia_aglomerados_urbanos_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Aglomerados urbanos (2022)', 'aglomerados-urbanos-2022', 'Las manchas urbanas continuas de Argentina, incluidas las que cruzan límites provinciales, como el Área Metropolitana de Buenos Aires, listas para usar en el visor.', 'D', '2026-12-26', 1, 45, 720, 1280, 'Las manchas urbanas continuas de Argentina, incluidas las que cruzan límites provinciales, como el Área Metropolitana de Buenos Aires, listas para usar en el visor.

Fuente: elaboración propia a partir de INDEC.

Mapa: https://mapa.poblaciones.org

#Ciudades #Geografía #Poblaciones', 'Música: Carefree, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Ricardo Patiño, CC BY-SA 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Aerial_view_-_Palermo,_Buenos_Aires_(2).jpg', 'reels/cartografia_aglomerados_urbanos_2022_reel.mp4', 'cd51452a', 2419776, 'reels/cartografia_aglomerados_urbanos_2022_reel.jpg', '63fdfb13', 'cartografia_aglomerados_urbanos_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'aglomerados-urbanos-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'aglomerados-urbanos-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 9 WHERE cvi_slug = 'aglomerados-urbanos-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 9);

-- cartografia_bancos_de_alimentos_2021_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Relevamiento de organizaciones sociales de la Red Argentina de Bancos de Alimentos (2021)', 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021', 'Las organizaciones relevadas por la red, clasificadas por tipo de institución, tipo de servicio y formato del servicio que brindan.', 'D', '2026-12-26', 1, 53, 720, 1280, 'Las organizaciones relevadas por la red, clasificadas por tipo de institución, tipo de servicio y formato del servicio que brindan.

Fuente: Red Argentina de Bancos de Alimentos, 2021.

Mapa: https://mapa.poblaciones.org/map/173401

#SeguridadAlimentaria #Solidaridad #Poblaciones', 'Música: Sock Hop, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_relevamiento_de_organizaciones_sociales_de_la_red_argentina_de_bancos_reel.mp4', 'a970c624', 2835281, 'reels/cartografia_relevamiento_de_organizaciones_sociales_de_la_red_argentina_de_bancos_reel.jpg', '72dc90d2', 'cartografia_bancos_de_alimentos_2021_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 173401, 0 FROM content_video WHERE cvi_slug = 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 173401);

-- cartografia_barrios_populares_2023_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Registro Nacional de Barrios Populares (RENABAP, 2023)', 'registro-nacional-de-barrios-populares-renabap-2023', 'Villas, asentamientos y urbanizaciones informales registrados, con cantidad de familias, antigüedad, situación dominial y acceso a servicios.', 'D', '2026-12-26', 1, 56, 720, 1280, 'Villas, asentamientos y urbanizaciones informales registrados, con cantidad de familias, antigüedad, situación dominial y acceso a servicios.

Fuente: RENABAP, Decreto 573/2023.

Mapa: https://mapa.poblaciones.org/map/191801

#Hábitat #BarriosPopulares #Poblaciones', 'Música: Son of a Rocket, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Cenital: https://cenital.com/hay-ley-de-barrios-populares/', 'reels/cartografia_registro_nacional_de_barrios_populares_renabap_2023_reel.mp4', '29dcd1af', 2982173, 'reels/cartografia_registro_nacional_de_barrios_populares_renabap_2023_reel.jpg', '1930b40a', 'cartografia_barrios_populares_2023_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'registro-nacional-de-barrios-populares-renabap-2023');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'registro-nacional-de-barrios-populares-renabap-2023';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 191801, 0 FROM content_video WHERE cvi_slug = 'registro-nacional-de-barrios-populares-renabap-2023' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 191801);

-- cartografia_basurales_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Basurales, rellenos sanitarios y plantas de tratamiento', 'basurales-rellenos-sanitarios-y-plantas-de-tratamiento', 'Ubicación de los sitios de disposición de residuos del país, a partir del Mapa Federal de Basurales a Cielo Abierto del Ministerio de Ambiente.', 'D', '2026-12-28', 1, 43, 720, 1280, 'Ubicación de los sitios de disposición de residuos del país, a partir del Mapa Federal de Basurales a Cielo Abierto del Ministerio de Ambiente.

Fuente: Ministerio de Ambiente y Desarrollo Sostenible, 2023.

Mapa: https://mapa.poblaciones.org/map/286401

#Ambiente #Residuos #Poblaciones', 'Música: Comin Round the Mountain, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_basurales_rellenos_sanitarios_y_plantas_de_tratamiento_reel.mp4', '0ed3f239', 2283712, 'reels/cartografia_basurales_rellenos_sanitarios_y_plantas_de_tratamiento_reel.jpg', '3fdf304b', 'cartografia_basurales_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'basurales-rellenos-sanitarios-y-plantas-de-tratamiento');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'basurales-rellenos-sanitarios-y-plantas-de-tratamiento';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 286401, 0 FROM content_video WHERE cvi_slug = 'basurales-rellenos-sanitarios-y-plantas-de-tratamiento' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 286401);

-- cartografia_censo_2010_cuestionario_ampliado_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Cuestionario ampliado del Censo Nacional de Población, Hogares y Viviendas 2010', 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010', 'Discapacidad, pueblos originarios, afrodescendientes, cobertura de salud y previsión social, a partir del cuestionario aplicado a una muestra de la población.', 'D', '2026-12-27', 1, 48, 720, 1280, 'Discapacidad, pueblos originarios, afrodescendientes, cobertura de salud y previsión social, a partir del cuestionario aplicado a una muestra de la población.

Fuente: INDEC, 2010.

Mapa: https://mapa.poblaciones.org/map/83401

#Censo2010 #Discapacidad #Poblaciones', 'Música: Sock Hop, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_cuestionario_ampliado_del_censo_nacional_de_poblacion_hogares_y_vivien_reel.mp4', 'e11ae033', 2590965, 'reels/cartografia_cuestionario_ampliado_del_censo_nacional_de_poblacion_hogares_y_vivien_reel.jpg', '8e36ca3d', 'cartografia_censo_2010_cuestionario_ampliado_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 83401, 0 FROM content_video WHERE cvi_slug = 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 83401);

-- cartografia_censo_2022_educacion_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Educación en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', 'Asistencia y máximo nivel educativo de la población y de los jefes de hogar, por provincia, departamento y radio censal.', 'D', '2026-12-26', 1, 50, 720, 1280, 'Asistencia y máximo nivel educativo de la población y de los jefes de hogar, por provincia, departamento y radio censal.

Fuente: INDEC, censos 2001 y 2022.

Mapa: https://mapa.poblaciones.org/map/257701

#Censo2022 #Educación #Poblaciones', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_educacion_en_el_censo_nacional_de_poblacion_hogares_y_viviendas_2022_reel.mp4', '5a082641', 2697657, 'reels/cartografia_educacion_en_el_censo_nacional_de_poblacion_hogares_y_viviendas_2022_reel.jpg', '68b2227c', 'cartografia_censo_2022_educacion_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 257701, 0 FROM content_video WHERE cvi_slug = 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 257701);

-- cartografia_censo_2022_empleo_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Empleo y previsión social en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', 'Actividad, empleo y desocupación de varones y mujeres por edad, cobertura de salud, jubilaciones y pensiones.', 'D', '2026-12-26', 1, 46, 720, 1280, 'Actividad, empleo y desocupación de varones y mujeres por edad, cobertura de salud, jubilaciones y pensiones.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org/map/228601

#Censo2022 #Trabajo #Poblaciones', 'Música: Aerosol of my Love, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_empleo_y_prevision_social_en_el_censo_nacional_de_poblacion_hogares_y_reel.mp4', 'c7040b64', 2479573, 'reels/cartografia_empleo_y_prevision_social_en_el_censo_nacional_de_poblacion_hogares_y_reel.jpg', 'fee9830d', 'cartografia_censo_2022_empleo_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'trabajo' WHERE cvi_slug = 'empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 228601, 0 FROM content_video WHERE cvi_slug = 'empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 228601);

-- cartografia_censo_2022_habitat_y_servicios_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Hábitat y servicios en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', 'Calidad de la vivienda, necesidades básicas, hacinamiento, tenencia y acceso a servicios, por provincia, departamento y radio censal.', 'D', '2026-12-27', 1, 51, 720, 1280, 'Calidad de la vivienda, necesidades básicas, hacinamiento, tenencia y acceso a servicios, por provincia, departamento y radio censal.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org/map/257701

#Censo2022 #Vivienda #Poblaciones', 'Música: Happy Bee, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_habitat_y_servicios_en_el_censo_nacional_de_poblacion_hogares_y_vivien_reel.mp4', '772e0fdc', 2747718, 'reels/cartografia_habitat_y_servicios_en_el_censo_nacional_de_poblacion_hogares_y_vivien_reel.jpg', 'ce4b5089', 'cartografia_censo_2022_habitat_y_servicios_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 257701, 0 FROM content_video WHERE cvi_slug = 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 257701);

-- cartografia_censo_2022_poblacion_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Población en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', 'Densidad, edades, tipos y tamaños de hogar, jefatura y fecundidad, con detalle por provincia, departamento y radio censal.', 'D', '2026-12-26', 1, 46, 720, 1280, 'Densidad, edades, tipos y tamaños de hogar, jefatura y fecundidad, con detalle por provincia, departamento y radio censal.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org/map/257701

#Censo2022 #Hogares #Poblaciones', 'Música: Gonna Start v2, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_poblacion_en_el_censo_nacional_de_poblacion_hogares_y_viviendas_2022_reel.mp4', '6109cdf1', 2510340, 'reels/cartografia_poblacion_en_el_censo_nacional_de_poblacion_hogares_y_viviendas_2022_reel.jpg', 'f5c7e645', 'cartografia_censo_2022_poblacion_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 257701, 0 FROM content_video WHERE cvi_slug = 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 257701);

-- cartografia_centros_clandestinos_de_detencion_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Centros clandestinos de detención', 'centros-clandestinos-de-detencion', 'Centros clandestinos y otros lugares de reclusión ilegal del terrorismo de Estado en Argentina, según el listado de la Red Federal de Sitios de la Memoria.', 'D', '2026-12-28', 1, 52, 720, 1280, 'Centros clandestinos y otros lugares de reclusión ilegal del terrorismo de Estado en Argentina, según el listado de la Red Federal de Sitios de la Memoria.

Fuente: Secretaría de Derechos Humanos de la Nación.

Mapa: https://mapa.poblaciones.org/map/3901

#MemoriaVerdadJusticia #DerechosHumanos #Poblaciones', 'Música: Somewhere Sunny (ver 2), Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_centros_clandestinos_de_detencion_reel.mp4', '0f566e76', 2778863, 'reels/cartografia_centros_clandestinos_de_detencion_reel.jpg', 'd834cfdb', 'cartografia_centros_clandestinos_de_detencion_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'centros-clandestinos-de-detencion');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'justicia' WHERE cvi_slug = 'centros-clandestinos-de-detencion';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 3901, 0 FROM content_video WHERE cvi_slug = 'centros-clandestinos-de-detencion' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 3901);

-- cartografia_comedores_libres_del_sur_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Comedores y merenderos comunitarios Libres del Sur', 'comedores-y-merenderos-comunitarios-libres-del-sur', 'Espacios relevados por el Instituto de Investigación Social, Económica y Política Ciudadana (ISEPCi) para su informe nacional de situación nutricional.', 'D', '2026-12-28', 1, 47, 720, 1280, 'Espacios relevados por el Instituto de Investigación Social, Económica y Política Ciudadana (ISEPCi) para su informe nacional de situación nutricional.

Fuente: ISEPCi, Libres del Sur.

Mapa: https://mapa.poblaciones.org/map/174601

#Comedores #Comunidad #Poblaciones', 'Música: Water Droplets on the River, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_comedores_y_merenderos_comunitarios_libres_del_sur_reel.mp4', '9a8fd46c', 2527766, 'reels/cartografia_comedores_y_merenderos_comunitarios_libres_del_sur_reel.jpg', '44a1bd30', 'cartografia_comedores_libres_del_sur_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'comedores-y-merenderos-comunitarios-libres-del-sur');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'comedores-y-merenderos-comunitarios-libres-del-sur';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 174601, 0 FROM content_video WHERE cvi_slug = 'comedores-y-merenderos-comunitarios-libres-del-sur' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 174601);

-- cartografia_comedores_renacom_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Registro Nacional de Comedores y Merenderos Comunitarios (ReNaCoM)', 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom', 'La información del ReNaCoM, georreferenciada a partir de los domicilios, sobre espacios comunitarios que sostienen el derecho a la alimentación.', 'D', '2026-12-23', 1, 32, 720, 1280, 'La información del ReNaCoM, georreferenciada a partir de los domicilios, sobre espacios comunitarios que sostienen el derecho a la alimentación.

Fuente: ReNaCoM, Ministerio de Desarrollo Social.

Mapa: https://mapa.poblaciones.org/map/173801

#Alimentación #Comunidad #Poblaciones', 'Música: Back on Track, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_registro_nacional_de_comedores_y_merenderos_comunitarios_renacom_reel.mp4', '130b57a6', 1777341, 'reels/cartografia_registro_nacional_de_comedores_y_merenderos_comunitarios_renacom_reel.jpg', 'eee5bd5d', 'cartografia_comedores_renacom_reel.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 173801, 0 FROM content_video WHERE cvi_slug = 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 173801);

-- cartografia_cultura_2023_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Actualización de infraestructura, agentes y actividades culturales', 'actualizacion-de-infraestructura-agentes-y-actividades-culturales', 'Bibliotecas, editoriales, ferias, librerías, medios, fiestas, monumentos, museos, organizaciones y salas de cine y teatro de todo el país.', 'D', '2026-12-28', 1, 53, 720, 1280, 'Bibliotecas, editoriales, ferias, librerías, medios, fiestas, monumentos, museos, organizaciones y salas de cine y teatro de todo el país.

Fuente: SInCA y CONABIP.

Mapa: https://mapa.poblaciones.org/map/145401

#Cultura #Argentina #Poblaciones', 'Música: Gymnopedie No. 2, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_actualizacion_de_infraestructura_agentes_y_actividades_culturales_reel.mp4', '96e10288', 2858506, 'reels/cartografia_actualizacion_de_infraestructura_agentes_y_actividades_culturales_reel.jpg', 'fcf4a877', 'cartografia_cultura_2023_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'actualizacion-de-infraestructura-agentes-y-actividades-culturales');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'cultura' WHERE cvi_slug = 'actualizacion-de-infraestructura-agentes-y-actividades-culturales';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 145401, 0 FROM content_video WHERE cvi_slug = 'actualizacion-de-infraestructura-agentes-y-actividades-culturales' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 145401);

-- cartografia_desmonte_chaco_seco_2023_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Áreas desmontadas en el Chaco Seco argentino (1976-2023)', 'areas-desmontadas-en-el-chaco-seco-argentino-1976-2023', 'La superficie natural desmontada, por departamento y por grupos de lotes, a partir del Monitoreo de Deforestación en el Chaco Seco.', 'D', '2026-12-26', 1, 43, 720, 1280, 'La superficie natural desmontada, por departamento y por grupos de lotes, a partir del Monitoreo de Deforestación en el Chaco Seco.

Fuente: Piderit y Bonfiglio, ODSA-UCA.

Mapa: https://mapa.poblaciones.org/map/221701

#Ambiente #ChacoSeco #Poblaciones', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_areas_desmontadas_en_el_chaco_seco_argentino_1976_2023_reel.mp4', 'a2ca1eff', 2291502, 'reels/cartografia_areas_desmontadas_en_el_chaco_seco_argentino_1976_2023_reel.jpg', '98ae83b6', 'cartografia_desmonte_chaco_seco_2023_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'areas-desmontadas-en-el-chaco-seco-argentino-1976-2023');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'areas-desmontadas-en-el-chaco-seco-argentino-1976-2023';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 221701, 0 FROM content_video WHERE cvi_slug = 'areas-desmontadas-en-el-chaco-seco-argentino-1976-2023' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 221701);

-- cartografia_elecciones_2023_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Elecciones presidenciales (2023)', 'elecciones-presidenciales-2023', 'Resultados por radio censal, departamento y provincia. La información de 2019 y 2023 es producto del trabajo conjunto entre La Nación Data y Poblaciones. La de 2023 incluye la elección general y el balotaje.', 'D', '2026-12-27', 1, 49, 720, 1280, 'Resultados por radio censal, departamento y provincia. La información de 2019 y 2023 es producto del trabajo conjunto entre La Nación Data y Poblaciones. La de 2023 incluye la elección general y el balotaje.

Fuente: Dirección Nacional Electoral, La Nación Data y Poblaciones.

Mapa: https://mapa.poblaciones.org/map/263401

#Elecciones #DatosAbiertos #Poblaciones', 'Música: Son of a Rocket, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_elecciones_presidenciales_2023_reel.mp4', '2ef3b2d6', 2673715, 'reels/cartografia_elecciones_presidenciales_2023_reel.jpg', 'e1b4f99f', 'cartografia_elecciones_2023_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'elecciones-presidenciales-2023');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'elecciones-presidenciales-2023';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 263401, 0 FROM content_video WHERE cvi_slug = 'elecciones-presidenciales-2023' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 263401);

-- cartografia_elevacion_y_clima_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Elevación, precipitaciones y temperaturas medias', 'elevacion-precipitaciones-y-temperaturas-medias', 'Altitudes obtenidas del Modelo Digital de Elevación del IGN y promedios de lluvia y temperatura del Atlas de Bianchi y Cravero, por radio y departamento.', 'D', '2026-12-28', 1, 57, 720, 1280, 'Altitudes obtenidas del Modelo Digital de Elevación del IGN y promedios de lluvia y temperatura del Atlas de Bianchi y Cravero, por radio y departamento.

Fuente: IGN y Atlas Climático Digital de la República Argentina.

Mapa: https://mapa.poblaciones.org/map/167401

#Geografía #Clima #Poblaciones', 'Música: Beachfront Celebration, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_elevacion_precipitaciones_y_temperaturas_medias_reel.mp4', '2576600b', 3031328, 'reels/cartografia_elevacion_precipitaciones_y_temperaturas_medias_reel.jpg', 'ff4443f4', 'cartografia_elevacion_y_clima_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'elevacion-precipitaciones-y-temperaturas-medias');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'elevacion-precipitaciones-y-temperaturas-medias';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 167401, 0 FROM content_video WHERE cvi_slug = 'elevacion-precipitaciones-y-temperaturas-medias' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 167401);

-- cartografia_entorno_urbano_2001_2010_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Entorno urbano (2001-2010)', 'entorno-urbano-2001-2010', 'Alumbrado, pavimento, recolección de residuos, telefonía y transporte en el entorno de las viviendas, por provincia, departamento y radio.', 'D', '2026-12-28', 1, 63, 720, 1280, 'Alumbrado, pavimento, recolección de residuos, telefonía y transporte en el entorno de las viviendas, por provincia, departamento y radio.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org/map/83301

#Ciudad #Servicios #Poblaciones', 'Música: Nowhere Land, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_entorno_urbano_2001_2010_reel.mp4', 'ddcb2db4', 3366087, 'reels/cartografia_entorno_urbano_2001_2010_reel.jpg', 'ea44fb7b', 'cartografia_entorno_urbano_2001_2010_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'entorno-urbano-2001-2010');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'servicios' WHERE cvi_slug = 'entorno-urbano-2001-2010';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 83301, 0 FROM content_video WHERE cvi_slug = 'entorno-urbano-2001-2010' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 83301);

-- cartografia_establecimientos_de_salud_2025_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Actualización establecimientos de salud (2025)', 'actualizacion-establecimientos-de-salud-2025', 'Hospitales, centros de salud, farmacias y establecimientos de diagnóstico y tratamiento, georreferenciados a partir de los registros nacionales.', 'D', '2026-12-28', 1, 56, 720, 1280, 'Hospitales, centros de salud, farmacias y establecimientos de diagnóstico y tratamiento, georreferenciados a partir de los registros nacionales.

Fuente: REFES y REFAR, Ministerio de Salud.

Mapa: https://mapa.poblaciones.org

#Salud #MapaSanitario #Poblaciones', 'Música: Wallpaper, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_actualizacion_establecimientos_de_salud_2025_reel.mp4', '8a4fa209', 3038312, 'reels/cartografia_actualizacion_establecimientos_de_salud_2025_reel.jpg', 'fe29d820', 'cartografia_establecimientos_de_salud_2025_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'actualizacion-establecimientos-de-salud-2025');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'actualizacion-establecimientos-de-salud-2025';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 311101, 0 FROM content_video WHERE cvi_slug = 'actualizacion-establecimientos-de-salud-2025' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 311101);

-- cartografia_estadisticas_vitales_2024_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Estadísticas vitales (2024)', 'estadisticas-vitales-2024', 'Nacimientos y defunciones por provincia y departamento, con indicadores por grupos de edad. Continúa la serie de 2005, 2010, 2015, 2018 y 2021.', 'D', '2026-12-26', 1, 51, 720, 1280, 'Nacimientos y defunciones por provincia y departamento, con indicadores por grupos de edad. Continúa la serie de 2005, 2010, 2015, 2018 y 2021.

Fuente: DEIS, Ministerio de Salud de la Nación.

Mapa: https://mapa.poblaciones.org/map/341001

#Demografía #Natalidad #Poblaciones', 'Música: Newer Wave, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: JULIANA FAGGII&lt; / Cenital: https://cenital.com/derechos-garantizados-cuando-aborto-y-maternidad-comparten-pasillo/', 'reels/cartografia_estadisticas_vitales_2024_reel.mp4', '72eb2dfa', 2738003, 'reels/cartografia_estadisticas_vitales_2024_reel.jpg', 'bc12dea9', 'cartografia_estadisticas_vitales_2024_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'estadisticas-vitales-2024');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'estadisticas-vitales-2024';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 341001, 0 FROM content_video WHERE cvi_slug = 'estadisticas-vitales-2024' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 341001);

-- cartografia_estratificacion_social_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Estratificación y desigualdad social (2022)', 'estratificacion-y-desigualdad-social-2022', 'Los radios censales del país clasificados en segmentos socioeconómicos, según características de la vivienda y del capital socioeducativo de los hogares.', 'D', '2026-12-28', 1, 52, 720, 1280, 'Los radios censales del país clasificados en segmentos socioeconómicos, según características de la vivienda y del capital socioeducativo de los hogares.

Fuente: ODSA-UCA e IGEHCS (UNCPBA-CONICET).

Mapa: https://mapa.poblaciones.org/map/324001

#Desigualdad #CienciasSociales #Poblaciones', 'Música: Stoic Morning, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_estratificacion_y_desigualdad_social_2022_reel.mp4', '1ca186f1', 2778125, 'reels/cartografia_estratificacion_y_desigualdad_social_2022_reel.jpg', 'f349ba8f', 'cartografia_estratificacion_social_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'estratificacion-y-desigualdad-social-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'estratificacion-y-desigualdad-social-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 324001, 0 FROM content_video WHERE cvi_slug = 'estratificacion-y-desigualdad-social-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 324001);

-- cartografia_gobiernos_locales_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Municipios y otras formas de gobiernos locales (2022)', 'municipios-y-otras-formas-de-gobiernos-locales-2022', 'Las delimitaciones de municipios, comunas, comisiones de fomento y juntas de gobierno, según la clasificación de cada provincia, disponibles en el visor.', 'D', '2026-12-26', 1, 59, 720, 1280, 'Las delimitaciones de municipios, comunas, comisiones de fomento y juntas de gobierno, según la clasificación de cada provincia, disponibles en el visor.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org

#GobiernoLocal #Municipios #Poblaciones', 'Música: Chipper Doodle, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_municipios_y_otras_formas_de_gobiernos_locales_2022_reel.mp4', '263ac6f5', 3117769, 'reels/cartografia_municipios_y_otras_formas_de_gobiernos_locales_2022_reel.jpg', '6077dd2c', 'cartografia_gobiernos_locales_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'municipios-y-otras-formas-de-gobiernos-locales-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'municipios-y-otras-formas-de-gobiernos-locales-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 19 WHERE cvi_slug = 'municipios-y-otras-formas-de-gobiernos-locales-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 19);

-- cartografia_inquilinizacion_1991_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Mapa de inquilinización en Argentina (1991-2022)', 'mapa-de-inquilinizacion-en-argentina-1991-2022', 'La cartografía de la Dra. Sara M. Boccolini (CIECS, CONICET-UNC), publicada en Postciudad.ar, muestra cómo creció el alquiler frente a la propiedad.', 'D', '2026-12-26', 1, 51, 720, 1280, 'La cartografía de la Dra. Sara M. Boccolini (CIECS, CONICET-UNC), publicada en Postciudad.ar, muestra cómo creció el alquiler frente a la propiedad.

Fuente: INDEC y Postciudad.ar.

Mapa: https://mapa.poblaciones.org

#Vivienda #Alquiler #Poblaciones', 'Música: Funkorama, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_mapa_de_inquilinizacion_en_argentina_1991_2022_reel.mp4', 'd9546f68', 2736081, 'reels/cartografia_mapa_de_inquilinizacion_en_argentina_1991_2022_reel.jpg', '9610941d', 'cartografia_inquilinizacion_1991_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mapa-de-inquilinizacion-en-argentina-1991-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'mapa-de-inquilinizacion-en-argentina-1991-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 341301, 0 FROM content_video WHERE cvi_slug = 'mapa-de-inquilinizacion-en-argentina-1991-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 341301);

-- cartografia_localidades_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Localidades (2022)', 'localidades-2022', 'Se actualizaron las localidades del país según el Censo 2022. Se pueden buscar, seleccionar y usar para consultar indicadores de cada ciudad o pueblo.', 'D', '2026-12-26', 1, 46, 720, 1280, 'Se actualizaron las localidades del país según el Censo 2022. Se pueden buscar, seleccionar y usar para consultar indicadores de cada ciudad o pueblo.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org

#Localidades #Censo2022 #Poblaciones', 'Música: Son of a Rocket, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Bichos de Campo: https://bichosdecampo.com/cuando-la-ruralidad-se-vuelve-el-escenario-arte-situado-en-un-pueblo-fantasma-tambien-llamado-epecuen/', 'reels/cartografia_localidades_2022_reel.mp4', 'ed86f7a2', 2464224, 'reels/cartografia_localidades_2022_reel.jpg', '4e4f4f95', 'cartografia_localidades_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'localidades-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'localidades-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 11 WHERE cvi_slug = 'localidades-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 11);

-- cartografia_malnutricion_en_comedores_2021_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Malnutrición infantil en comedores comunitarios (2021)', 'malnutricion-infantil-en-comedores-comunitarios-2021', 'Resultados del Índice Barrial de Situación Nutricional, por provincia y por comedor. Describen a quienes asisten a los espacios relevados.', 'D', '2026-12-28', 1, 54, 720, 1280, 'Resultados del Índice Barrial de Situación Nutricional, por provincia y por comedor. Describen a quienes asisten a los espacios relevados.

Fuente: ISEPCi, 2021.

Mapa: https://mapa.poblaciones.org/map/84601

#Nutrición #Infancia #Poblaciones', 'Música: Happy Alley, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_malnutricion_infantil_en_comedores_comunitarios_2021_reel.mp4', '0e7394ec', 2920796, 'reels/cartografia_malnutricion_infantil_en_comedores_comunitarios_2021_reel.jpg', '4da34456', 'cartografia_malnutricion_en_comedores_2021_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'malnutricion-infantil-en-comedores-comunitarios-2021');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'malnutricion-infantil-en-comedores-comunitarios-2021';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 84601, 0 FROM content_video WHERE cvi_slug = 'malnutricion-infantil-en-comedores-comunitarios-2021' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 84601);

-- cartografia_mapa_educativo_2024_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Mapa Educativo (2024)', 'mapa-educativo-2024', 'Establecimientos de nivel inicial, primario, secundario y superior, ahora con matrícula por sexo, egresados y secciones para inicial, primaria y secundaria.', 'D', '2026-12-28', 1, 45, 720, 1280, 'Establecimientos de nivel inicial, primario, secundario y superior, ahora con matrícula por sexo, egresados y secciones para inicial, primaria y secundaria.

Fuente: Ministerio de Capital Humano de la Nación.

Mapa: https://mapa.poblaciones.org/map/225201

#Educación #Escuelas #Poblaciones', 'Música: Funky Chunk, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_mapa_educativo_2024_reel.mp4', '0da9bbd1', 2422502, 'reels/cartografia_mapa_educativo_2024_reel.jpg', 'c2c6ad4b', 'cartografia_mapa_educativo_2024_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mapa-educativo-2024');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'mapa-educativo-2024';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 225201, 0 FROM content_video WHERE cvi_slug = 'mapa-educativo-2024' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 225201);

-- cartografia_mortalidad_infantil_2024_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Mortalidad Infantil (2024)', 'mortalidad-infantil-2024', 'Natalidad y mortalidad por provincia y departamento, a partir de datos obtenidos mediante un pedido de acceso a la información pública.', 'D', '2026-12-28', 1, 42, 720, 1280, 'Natalidad y mortalidad por provincia y departamento, a partir de datos obtenidos mediante un pedido de acceso a la información pública.

Fuente: DEIS, Ministerio de Salud de la Nación.

Mapa: https://mapa.poblaciones.org/map/341001

#Salud #EstadísticasVitales #Poblaciones', 'Música: Wallpaper, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_mortalidad_infantil_2024_reel.mp4', '0551b35f', 2259688, 'reels/cartografia_mortalidad_infantil_2024_reel.jpg', '68433cc1', 'cartografia_mortalidad_infantil_2024_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mortalidad-infantil-2024');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'mortalidad-infantil-2024';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 341001, 0 FROM content_video WHERE cvi_slug = 'mortalidad-infantil-2024' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 341001);

-- cartografia_parques_nacionales_2025_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Parques Nacionales de Argentina (2025)', 'parques-nacionales-de-argentina-2025', 'Ubicación, extensión, región, ecorregión y año de creación de cada parque, a partir del Sistema de Información de Biodiversidad.', 'D', '2026-12-28', 1, 45, 720, 1280, 'Ubicación, extensión, región, ecorregión y año de creación de cada parque, a partir del Sistema de Información de Biodiversidad.

Fuente: Administración de Parques Nacionales.

Mapa: https://mapa.poblaciones.org/map/276501

#Naturaleza #ParquesNacionales #Poblaciones', 'Música: Fretless, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_parques_nacionales_de_argentina_2025_reel.mp4', '19d394a4', 2427197, 'reels/cartografia_parques_nacionales_de_argentina_2025_reel.jpg', '6e95ae1f', 'cartografia_parques_nacionales_2025_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'parques-nacionales-de-argentina-2025');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'parques-nacionales-de-argentina-2025';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 276501, 0 FROM content_video WHERE cvi_slug = 'parques-nacionales-de-argentina-2025' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 276501);

-- cartografia_proyecciones_de_poblacion_2033_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Proyecciones de población (2015-2033)', 'proyecciones-de-poblacion-2015-2033', '¿Qué son las proyecciones de población, y qué anticipan para la Argentina? La cartografía reúne las proyecciones oficiales del INDEC por provincia y departamento, entre 2015 y 2033.', 'D', '2026-12-26', 1, 59, 720, 1280, '¿Qué son las proyecciones de población, y qué anticipan para la Argentina? La cartografía reúne las proyecciones oficiales del INDEC por provincia y departamento, entre 2015 y 2033.

Fuente: INDEC.

Mapa: https://mapa.poblaciones.org/map/353101

#Demografía #Argentina #Poblaciones', 'Música: Montauk Point, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_proyecciones_de_poblacion_2015_2033_reel.mp4', 'ec3f9485', 3181329, 'reels/cartografia_proyecciones_de_poblacion_2015_2033_reel.jpg', '5d93f608', 'cartografia_proyecciones_de_poblacion_2033_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'proyecciones-de-poblacion-2015-2033');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'proyecciones-de-poblacion-2015-2033';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 353101, 0 FROM content_video WHERE cvi_slug = 'proyecciones-de-poblacion-2015-2033' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 353101);

-- cartografia_pueblos_indigenas_y_lenguas_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Mapa de pueblos indígenas, lenguas y educación intercultural en Argentina', 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', 'Regiones de cada lengua, comunidades, resultados de Aprender y escuelas bilingües, validados por más de veinte especialistas. Portada: Mural de la resistencia, Emilio Haro Galli, 2023.', 'D', '2026-12-27', 1, 55, 720, 1280, 'Regiones de cada lengua, comunidades, resultados de Aprender y escuelas bilingües, validados por más de veinte especialistas. Portada: Mural de la resistencia, Emilio Haro Galli, 2023.

Fuente: IGEHCS, INAPL, ISES y UBA.

Mapa: https://mapa.poblaciones.org/map/81801

#LenguasIndígenas #EducaciónIntercultural #Poblaciones', 'Música: Allada, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_mapa_de_pueblos_indigenas_lenguas_y_educacion_intercultural_en_argenti_reel.mp4', '1c78e55e', 2949126, 'reels/cartografia_mapa_de_pueblos_indigenas_lenguas_y_educacion_intercultural_en_argenti_reel.jpg', 'f93f0726', 'cartografia_pueblos_indigenas_y_lenguas_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 81801, 0 FROM content_video WHERE cvi_slug = 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 81801);

-- cartografia_red_sedronar_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Dispositivos de la Red SEDRONAR', 'dispositivos-de-la-red-sedronar', 'Centros de Atención Inmediata, Dispositivos Territoriales Comunitarios e Instituciones Conveniadas: la red de atención, acompañamiento y tratamiento en todo el país.', 'D', '2026-12-23', 1, 34, 720, 1280, 'Centros de Atención Inmediata, Dispositivos Territoriales Comunitarios e Instituciones Conveniadas: la red de atención, acompañamiento y tratamiento en todo el país.

Fuente: SEDRONAR y ODSA-UCA.

Mapa: https://mapa.poblaciones.org/map/297701

#SaludMental #Comunidad #Poblaciones', 'Música: Electrodoodle, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_dispositivos_de_la_red_sedronar_reel.mp4', '4e67b243', 1890463, 'reels/cartografia_dispositivos_de_la_red_sedronar_reel.jpg', '0d265c8b', 'cartografia_red_sedronar_reel.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'dispositivos-de-la-red-sedronar');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'dispositivos-de-la-red-sedronar';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 297701, 0 FROM content_video WHERE cvi_slug = 'dispositivos-de-la-red-sedronar' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 297701);

-- cartografia_regiones_educativas_2026_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Regiones educativas (2026)', 'regiones-educativas-2026', 'Las unidades territoriales de gestión educativa de cada jurisdicción, con la denominación que usa cada una, disponibles para consultar y cruzar con otros datos.', 'D', '2026-12-28', 1, 50, 720, 1280, 'Las unidades territoriales de gestión educativa de cada jurisdicción, con la denominación que usa cada una, disponibles para consultar y cruzar con otros datos.

Fuente: normativa y organismos educativos jurisdiccionales.

Mapa: https://mapa.poblaciones.org

#Educación #Argentina #Poblaciones', 'Música: Funky Chunk, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Canal Abierto: https://canalabierto.com.ar/2021/11/18/desvalijan-escuelas-de-la-ciudad-a-larreta-le-es-indiferente-el-deterioro-de-la-educacion-publica/', 'reels/cartografia_regiones_educativas_2026_reel.mp4', 'a40089b2', 2665811, 'reels/cartografia_regiones_educativas_2026_reel.jpg', '7580befb', 'cartografia_regiones_educativas_2026_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'regiones-educativas-2026');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'regiones-educativas-2026';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 26 WHERE cvi_slug = 'regiones-educativas-2026' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 26);

-- cartografia_regiones_sanitarias_2020_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Regiones y zonas sanitarias (2020)', 'regiones-y-zonas-sanitarias-2020', 'La delimitación de las regiones sanitarias de cada provincia, para ver, descargar y usar como recorte de escuelas, censo, establecimientos de salud o datos propios.', 'D', '2026-12-28', 1, 48, 720, 1280, 'La delimitación de las regiones sanitarias de cada provincia, para ver, descargar y usar como recorte de escuelas, censo, establecimientos de salud o datos propios.

Fuente: información pública provincial.

Mapa: https://mapa.poblaciones.org

#SaludPública #Geografía #Poblaciones', 'Música: Funky Chunk, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_regiones_y_zonas_sanitarias_2020_reel.mp4', '1879a298', 2551288, 'reels/cartografia_regiones_y_zonas_sanitarias_2020_reel.jpg', 'a2868594', 'cartografia_regiones_sanitarias_2020_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'regiones-y-zonas-sanitarias-2020');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'regiones-y-zonas-sanitarias-2020';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 6 WHERE cvi_slug = 'regiones-y-zonas-sanitarias-2020' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 6);

-- cartografia_sistema_judicial_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Organización territorial del sistema judicial argentino', 'organizacion-territorial-del-sistema-judicial-argentino', 'Regiones judiciales nacionales y circunscripciones provinciales, reconstruidas con leyes orgánicas, mapas y visores oficiales, para consultar y segmentar datos.', 'D', '2026-12-26', 1, 53, 720, 1280, 'Regiones judiciales nacionales y circunscripciones provinciales, reconstruidas con leyes orgánicas, mapas y visores oficiales, para consultar y segmentar datos.

Fuente: Consejo de la Magistratura y normativa provincial.

Mapa: https://mapa.poblaciones.org

#Justicia #Geografía #Poblaciones', 'Música: Aitech, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: A S, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Buenos_Aires_(32868452598).jpg', 'reels/cartografia_organizacion_territorial_del_sistema_judicial_argentino_reel.mp4', '5ba5fe8e', 2835540, 'reels/cartografia_organizacion_territorial_del_sistema_judicial_argentino_reel.jpg', '5c45278d', 'cartografia_sistema_judicial_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'organizacion-territorial-del-sistema-judicial-argentino');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'justicia' WHERE cvi_slug = 'organizacion-territorial-del-sistema-judicial-argentino';
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 0 FROM content_video JOIN boundary ON bou_id = 20 WHERE cvi_slug = 'organizacion-territorial-del-sistema-judicial-argentino' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 20);
INSERT INTO content_video_source (cvw_video_id, cvw_boundary_id, cvw_order) SELECT cvi_id, bou_id, 1 FROM content_video JOIN boundary ON bou_id = 21 WHERE cvi_slug = 'organizacion-territorial-del-sistema-judicial-argentino' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_boundary_id = 21);

-- cartografia_urbanizaciones_cerradas_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Urbanizaciones cerradas', 'urbanizaciones-cerradas', 'Barrios cerrados y countries publicados por la Secretaría de Energía a partir de una exportación parcial de Wikimapia, en 2018.', 'D', '2026-12-26', 1, 44, 720, 1280, 'Barrios cerrados y countries publicados por la Secretaría de Energía a partir de una exportación parcial de Wikimapia, en 2018.

Fuente: Secretaría de Energía, 2018.

Mapa: https://mapa.poblaciones.org/map/7001

#Ciudad #Countries #Poblaciones', 'Música: Comin Round the Mountain, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/cartografia_urbanizaciones_cerradas_reel.mp4', 'de29f080', 2377679, 'reels/cartografia_urbanizaciones_cerradas_reel.jpg', 'cd571c9b', 'cartografia_urbanizaciones_cerradas_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'urbanizaciones-cerradas');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'urbanizaciones-cerradas';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 7001, 0 FROM content_video WHERE cvi_slug = 'urbanizaciones-cerradas' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 7001);

-- cartografia_vulnerabilidad_sanitaria_2025_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'cartografias'), 'Índice de vulnerabilidad sanitaria (2022-2025)', 'indice-de-vulnerabilidad-sanitaria-2022-2025', 'Desarrollado por Fractal, laboratorio de la Fundación Bunge y Born, aporta una mirada territorial sobre las condiciones de acceso a la salud pública.', 'D', '2026-12-28', 1, 47, 720, 1280, 'Desarrollado por Fractal, laboratorio de la Fundación Bunge y Born, aporta una mirada territorial sobre las condiciones de acceso a la salud pública.

Fuente: Fundación Bunge y Born, Fractal.

Mapa: https://mapa.poblaciones.org

#SaludPública #Desigualdad #Poblaciones', 'Música: Life of Riley, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Cenital: https://cenital.com/entre-la-escuela-y-el-hospital-como-deciden-las-adolescentes-embarazadas/', 'reels/cartografia_indice_de_vulnerabilidad_sanitaria_2022_2025_reel.mp4', '22703404', 2552672, 'reels/cartografia_indice_de_vulnerabilidad_sanitaria_2022_2025_reel.jpg', '281e594d', 'cartografia_vulnerabilidad_sanitaria_2025_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'indice-de-vulnerabilidad-sanitaria-2022-2025');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'indice-de-vulnerabilidad-sanitaria-2022-2025';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 19501, 0 FROM content_video WHERE cvi_slug = 'indice-de-vulnerabilidad-sanitaria-2022-2025' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 19501);

-- caso_cu03_salud_en_san_juan
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Salud en San Juan', 'salud-en-san-juan', 'Actividad de formación en Enfermería: análisis de situación de salud de un departamento de San Juan. Se consultan la mortalidad infantil en 2021 y 2024, la cobertura de salud del censo 2022 y los establecimientos con internación, se compara 25 de Mayo con la provincia y con el departamento Capital y se arma un afiche con las fuentes.', 'D', '2026-12-23', 0, 303, 1920, 1080, 'Actividad de formación en Enfermería: análisis de situación de salud de un departamento de San Juan. Se consultan la mortalidad infantil en 2021 y 2024, la cobertura de salud del censo 2022 y los establecimientos con internación, se compara 25 de Mayo con la provincia y con el departamento Capital y se arma un afiche con las fuentes.

Datos: Poblaciones, a partir de las estadísticas vitales de la Dirección de Estadísticas e Información en Salud, el Censo Nacional de Población, Hogares y Viviendas 2022 (INDEC) y el registro de establecimientos de salud 2025. Las tasas de departamentos con pocos nacimientos varían mucho de un año a otro.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Feen, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Esfigmoman%C3%B4metro.jpg', 'tutorials/casos_salud_en_san_juan.mp4', '11846af1', 29096406, 'tutorials/casos_salud_en_san_juan.jpg', 'b6cdc492', 'caso_cu03_salud_en_san_juan_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'salud-en-san-juan');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'salud-en-san-juan';

-- caso_cu03_salud_en_san_juan_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Salud en San Juan', 'salud-en-san-juan-en-un-minuto', 'Cómo comparar un departamento con su provincia en Poblaciones: mortalidad infantil, cobertura de salud y establecimientos con internación, con sus fuentes. El ejemplo es un afiche para una cátedra de Enfermería.', 'D', '2026-12-28', 1, 49, 720, 1280, 'Cómo comparar un departamento con su provincia en Poblaciones: mortalidad infantil, cobertura de salud y establecimientos con internación, con sus fuentes. El ejemplo es un afiche para una cátedra de Enfermería.

Datos: estadísticas vitales (DEIS), censo 2022 y registro de establecimientos de salud, en Poblaciones.

Caso completo: <COMPLETAR>

#Poblaciones #Salud #Enfermería', 'Música: Brightly Fancy, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/casos_salud_en_san_juan_reel.mp4', '5b0672f1', 2627042, 'reels/casos_salud_en_san_juan_reel.jpg', 'b6142c6e', 'caso_cu03_salud_en_san_juan_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'salud-en-san-juan-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'salud-en-san-juan-en-un-minuto';

-- caso_cu04_cordoba_1869_y_2022
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Córdoba en 1869 y en 2022', 'cordoba-en-1869-y-en-2022', 'Actividad de secundaria: dónde vivía la población de la provincia de Córdoba en 1869 y dónde vive en 2022. Se consultan la densidad y la cantidad de habitantes por departamento en el primer censo nacional y en el censo 2022, se comparan los dos mapas y se arma un afiche con la respuesta y las fuentes.', 'D', '2026-12-27', 0, 266, 1920, 1080, 'Actividad de secundaria: dónde vivía la población de la provincia de Córdoba en 1869 y dónde vive en 2022. Se consultan la densidad y la cantidad de habitantes por departamento en el primer censo nacional y en el censo 2022, se comparan los dos mapas y se arma un afiche con la respuesta y las fuentes.

Datos: Poblaciones, a partir del primer censo de la República Argentina (1869) y del Censo Nacional de Población, Hogares y Viviendas 2022 (INDEC). En 2022 la cifra corresponde a la población en hogares familiares. Los departamentos censales de 1869 no coinciden en todos los casos con los actuales.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'tutorials/casos_cordoba_en_1869_y_en_2022.mp4', 'e71aeb55', 25667334, 'tutorials/casos_cordoba_en_1869_y_en_2022.jpg', '006971f1', 'caso_cu04_cordoba_1869_y_2022_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'historia' WHERE cvi_slug = 'cordoba-en-1869-y-en-2022';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 351201, 0 FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 351201);

-- caso_cu04_cordoba_1869_y_2022_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Córdoba en 1869 y en 2022', 'cordoba-en-1869-y-en-2022-en-un-minuto', 'Dónde vivía la población de la provincia en el primer censo nacional y dónde vive hoy, comparado en Poblaciones con los mapas por departamento. El tutorial presenta el escenario de una consigna para un aula de una escuela secundaria.', 'D', '2026-12-27', 1, 52, 720, 1280, 'Dónde vivía la población de la provincia en el primer censo nacional y dónde vive hoy, comparado en Poblaciones con los mapas por departamento. El tutorial presenta el escenario de una consigna para un aula de una escuela secundaria.

Datos: primer censo de la República Argentina (1869) y censo 2022 (INDEC), en Poblaciones.

Caso completo: <COMPLETAR>

#Poblaciones #Córdoba #Censo', 'Música: Somewhere Sunny (ver 2), Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/casos_cordoba_en_1869_y_en_2022_reel.mp4', 'fdbc3bb0', 2820690, 'reels/casos_cordoba_en_1869_y_en_2022_reel.jpg', '4537c6d3', 'caso_cu04_cordoba_1869_y_2022_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'historia' WHERE cvi_slug = 'cordoba-en-1869-y-en-2022-en-un-minuto';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 351201, 0 FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022-en-un-minuto' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 351201);

-- caso_cu19_mapeo_popular_del_transporte
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Mapeo colaborativo del transporte', 'mapeo-colaborativo-del-transporte', 'Cómo combinar datos públicos de transporte con un relevamiento colaborativo de los caminos hasta las paradas, en un barrio de Mariano Acosta, partido de Merlo: las redes y el uso de colectivo (SUBE, 2021), la densidad de población (censo 2022) y el acceso al transporte público (censo 2010), un mapeo colaborativo con Street View, una planilla con enlaces a fotos en Google Drive y su publicación en Poblaciones como mapa con ficha y foto por punto.', 'D', '2026-12-24', 0, 460, 1920, 1080, 'Cómo combinar datos públicos de transporte con un relevamiento colaborativo de los caminos hasta las paradas, en un barrio de Mariano Acosta, partido de Merlo: las redes y el uso de colectivo (SUBE, 2021), la densidad de población (censo 2022) y el acceso al transporte público (censo 2010), un mapeo colaborativo con Street View, una planilla con enlaces a fotos en Google Drive y su publicación en Poblaciones como mapa con ficha y foto por punto.

Imágenes de los puntos: Google Street View. Datos: Poblaciones, a partir de SUBE (17/11/2021) y de los censos nacionales de 2010 y 2022.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Carátula. Foto: brianj.lowe, CC BY 2.0, Flickr: https://www.flickr.com/photos/68433569@N02/7809978920
Apertura. Imágenes: Google Street View
Apertura. Foto: Barcex, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Buenos_Aires_-_Colectivo_5_-_120209_112123_1.jpg
Apertura. Imágenes: Google Street View', 'tutorials/casos_mapeo_colaborativo_del_transporte.mp4', '594bb5b8', 44770733, 'tutorials/casos_mapeo_colaborativo_del_transporte.jpg', '2c0b53c5', 'caso_cu19_mapeo_popular_del_transporte_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'servicios' WHERE cvi_slug = 'mapeo-colaborativo-del-transporte';

-- caso_cu19_mapeo_popular_del_transporte_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Mapeo colaborativo del transporte', 'mapeo-colaborativo-del-transporte-en-un-minuto', 'Cómo reunir en un mismo mapa de Poblaciones los datos públicos de colectivo y población con un relevamiento de los caminos hasta las paradas. El tutorial desarrolla el ejemplo de un pedido comunitario en Mariano Acosta, partido de Merlo.', 'D', '2026-12-26', 1, 47, 720, 1280, 'Cómo reunir en un mismo mapa de Poblaciones los datos públicos de colectivo y población con un relevamiento de los caminos hasta las paradas. El tutorial desarrolla el ejemplo de un pedido comunitario en Mariano Acosta, partido de Merlo.

Datos: SUBE (2021) y censos 2010 y 2022, en Poblaciones. Imágenes: Google Street View.

Caso completo: <COMPLETAR>

#Poblaciones #Transporte #MapeoColaborativo', 'Música: Happy Bee, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/casos_mapeo_colaborativo_del_transporte_reel.mp4', '98da6d6a', 2559406, 'reels/casos_mapeo_colaborativo_del_transporte_reel.jpg', '0cb71ae4', 'caso_cu19_mapeo_popular_del_transporte_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'servicios' WHERE cvi_slug = 'mapeo-colaborativo-del-transporte-en-un-minuto';

-- caso_cu20_una_provincia_que_envejece
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Una provincia que envejece', 'una-provincia-que-envejece', 'Cómo preparar una nota periodística sobre el envejecimiento de la población en Neuquén: la proporción de personas de 55 a 69 años y de 70 años y más en la provincia, la comparación entre los censos 1991 y 2022, el recorrido por las localidades, el detalle por radios censales de Neuquén capital, los nacimientos de 2010 y 2024, la cobertura de jubilaciones y la verificación de cada cifra con su fuente.', 'D', '2026-12-27', 0, 446, 1920, 1080, 'Cómo preparar una nota periodística sobre el envejecimiento de la población en Neuquén: la proporción de personas de 55 a 69 años y de 70 años y más en la provincia, la comparación entre los censos 1991 y 2022, el recorrido por las localidades, el detalle por radios censales de Neuquén capital, los nacimientos de 2010 y 2024, la cobertura de jubilaciones y la verificación de cada cifra con su fuente.

Datos: Poblaciones, a partir de los censos nacionales de 1991 y 2022 (INDEC) y de las estadísticas vitales de 2010 y 2024.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: miroab, CC BY-SA 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:29-Ciudad_de_Neuquen.jpg', 'tutorials/casos_una_provincia_que_envejece.mp4', 'a5c2f6c9', 42890688, 'tutorials/casos_una_provincia_que_envejece.jpg', '78d183de', 'caso_cu20_una_provincia_que_envejece_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'una-provincia-que-envejece';

-- caso_cu20_una_provincia_que_envejece_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'casos'), 'Una provincia que envejece', 'una-provincia-que-envejece-en-un-minuto', 'Cómo preparar en Poblaciones una nota sobre el envejecimiento en Neuquén: comparación entre censos, recorrido por las localidades, detalle dentro de la capital y cifras con su fuente.', 'D', '2026-12-28', 1, 66, 720, 1280, 'Cómo preparar en Poblaciones una nota sobre el envejecimiento en Neuquén: comparación entre censos, recorrido por las localidades, detalle dentro de la capital y cifras con su fuente.

Datos: censos 1991 y 2022 (INDEC) y estadísticas vitales (DEIS), en Poblaciones.

Caso completo: <COMPLETAR>

#Poblaciones #Neuquen #Periodismo', 'Música: Nowhere Land, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/casos_una_provincia_que_envejece_reel.mp4', '1743810d', 3528843, 'reels/casos_una_provincia_que_envejece_reel.jpg', '7512938b', 'caso_cu20_una_provincia_que_envejece_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'una-provincia-que-envejece-en-un-minuto';

-- conector_poblaciones
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'novedades'), 'Poblaciones en tu asistente', 'poblaciones-en-tu-asistente', 'Ahora podés conectar Poblaciones a asistentes como Claude o ChatGPT y consultar sus indicadores con tus palabras.', 'D', '2026-12-09', 0, 52, 406, 720, 'Ahora podés conectar Poblaciones a asistentes como Claude o ChatGPT y consultar sus indicadores con tus palabras.

Las respuestas llegan con su fuente y enlaces al mapa, para revisarlas y citarlas. También permite comparar provincias y armar gráficos.

Datos de los ejemplos: INDEC, Censo 2022, en Poblaciones.

En Claude: Buscá Poblaciones en Plugins.        Como conector MCP: https://mcp.poblaciones.org

#Poblaciones #InteligenciaArtificial #DatosAbiertos', 'Música: Funkorama, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Deensel, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Microcentro,_Buenos_Aires_(40774240522).jpg', 'tutorials/novedades_poblaciones_en_tu_asistente.mp4', '489d4770', 2756249, 'tutorials/novedades_poblaciones_en_tu_asistente.jpg', '081ca8c1', 'conector_poblaciones_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'poblaciones-en-tu-asistente');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'poblaciones-en-tu-asistente';

-- conector_poblaciones_9x16
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'novedades'), 'Poblaciones en tu asistente', 'poblaciones-en-tu-asistente-en-un-minuto', NULL, 'D', '2026-12-01', 1, 52, 720, 1280, NULL, NULL, 'reels/novedades_poblaciones_en_tu_asistente_reel.mp4', 'd82508d5', 2770766, 'reels/novedades_poblaciones_en_tu_asistente_reel.jpg', 'cb0cba4b', 'conector_poblaciones_9x16_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'poblaciones-en-tu-asistente-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'poblaciones-en-tu-asistente-en-un-minuto';

-- dato_espartillar
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'Un pueblo, dos municipios', 'un-pueblo-dos-municipios', 'César Vapñarsky señaló en 2004 que Espartillar (Buenos Aires) queda a ambos lados del límite entre Saavedra y Adolfo Alsina. En el censo 2022 había 839 habitantes de un lado y 16 del otro.', 'D', '2026-12-15', 1, 42, 720, 1280, 'César Vapñarsky señaló en 2004 que Espartillar (Buenos Aires) queda a ambos lados del límite entre Saavedra y Adolfo Alsina. En el censo 2022 había 839 habitantes de un lado y 16 del otro.

️ Artículo: «Cuando el caos caracteriza la división oficial del territorio del Estado», Población de Buenos Aires, vol. 1, núm. 1, 2004.

Fuentes: Vapñarsky (2004); INDEC, censo 2022, en Poblaciones.

Artículo: http://www.redalyc.org/articulo.oa?id=74010102

#Poblaciones #Territorio #Municipios #Argentina', 'Música: Jesu, Joy of Man''s Desiring, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: Facu.Morando, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Estaci%C3%B3n_Espartillar.jpg', 'reels/datos_un_pueblo_dos_municipios_reel.mp4', '7dda28fc', 2275034, 'reels/datos_un_pueblo_dos_municipios_reel.jpg', '389b9857', 'dato_espartillar_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'un-pueblo-dos-municipios');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'un-pueblo-dos-municipios';

-- dato_lenguas_indigenas
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'Lenguas indígenas', 'lenguas-indigenas', 'En las pruebas Aprender 2018, el 10,36 % de los chicos de 6.º grado respondió que en su casa se hablaba una lengua indígena (563.933 cuestionarios).', 'D', '2026-12-15', 1, 45, 720, 1280, 'En las pruebas Aprender 2018, el 10,36 % de los chicos de 6.º grado respondió que en su casa se hablaba una lengua indígena (563.933 cuestionarios).

️ Corrientes: 28,96 %
️ Formosa: 26,79 %
️ Ramón Lista (Formosa): 76,13 %

Fuente: De Grande, P. y Longhi, F. (2024), Journal de Ciencias Sociales, 23. https://n2t.net/ark:/13683/pcWP/Bav

Mapa: https://mapa.poblaciones.org/map/81801/#/l=135301!v0

#LenguasIndígenas #Aprender #Poblaciones #Argentina', 'Música: Son of a Rocket, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/datos_lenguas_indigenas_reel.mp4', '9e712b84', 2438562, 'reels/datos_lenguas_indigenas_reel.jpg', 'a8dc9297', 'dato_lenguas_indigenas_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'lenguas-indigenas');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'lenguas-indigenas';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 81801, 0 FROM content_video WHERE cvi_slug = 'lenguas-indigenas' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 81801);

-- dato_municipio_menos_denso
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'El municipio menos denso', 'el-municipio-menos-denso', 'Tolar Grande (Salta): 329 habitantes en 14.254 km² según el censo 2022, 321 de ellos en el pueblo. En el otro extremo está La Matanza. Reúne 1.837.168 en 327 km².', 'D', '2026-12-15', 1, 52, 720, 1280, 'Tolar Grande (Salta): 329 habitantes en 14.254 km² según el censo 2022, 321 de ellos en el pueblo. En el otro extremo está La Matanza. Reúne 1.837.168 en 327 km².

️ 1991: 237 habitantes en viviendas particulares
️ 2001: 130
️ 2010: 215
️ 2022: 329

Fuentes: INDEC, censos 1991 a 2022; altitud y temperaturas medias, en Poblaciones.

Mapa: https://mapa.poblaciones.org/map/344701/#/&!r81107/l=627601!v3!a2!l1

#Poblaciones #Censo2022 #Salta #Argentina', 'Música: Apero Hour, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: kevin.j from Córdoba, Argentina, CC BY-SA 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:TolarGrandeSalta.jpg', 'reels/datos_el_municipio_menos_denso_reel.mp4', '094cf7d5', 2799723, 'reels/datos_el_municipio_menos_denso_reel.jpg', 'c47195f9', 'dato_municipio_menos_denso_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'el-municipio-menos-denso');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'el-municipio-menos-denso';

-- dato_primaria_6_o_7
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'Primaria de seis o de siete años', 'primaria-de-seis-o-de-siete-anos', 'La Ley 26.206 permite dos estructuras. Doce jurisdicciones tienen 6 años de primaria y 6 de secundaria; las otras doce, 7 y 5.', 'D', '2026-12-15', 1, 50, 720, 1280, 'La Ley 26.206 permite dos estructuras. Doce jurisdicciones tienen 6 años de primaria y 6 de secundaria; las otras doce, 7 y 5.

️ 7 años: CABA, Chaco, Jujuy, La Rioja, Mendoza, Misiones, Neuquén, Río Negro, Salta, Santa Cruz, Santa Fe y Santiago del Estero
️ 6 años: las otras doce provincias

Fuentes: Ley de Educación Nacional 26.206; informe nacional de indicadores educativos, en argentina.gob.ar.

Informe: https://argentina.gob.ar/sites/default/files/2017-informe-nacional-final.pdf

#Educación #Federalismo #Argentina #Poblaciones', 'Música: Aerosol of my Love, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/datos_primaria_de_seis_o_de_siete_anos_reel.mp4', '726bcbfb', 2680293, 'reels/datos_primaria_de_seis_o_de_siete_anos_reel.jpg', '9bda8561', 'dato_primaria_6_o_7_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'primaria-de-seis-o-de-siete-anos');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'primaria-de-seis-o-de-siete-anos';

-- equipamientos_2026
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'novedades'), 'Más lugares en el mapa', 'mas-lugares-en-el-mapa', '¿Dónde hay más plazas, cajeros o clubes? En Poblaciones podés ubicarlos en el mapa y comparar provincias y departamentos cada 100.000 habitantes.', 'D', '2026-12-09', 1, 59, 720, 1280, '¿Dónde hay más plazas, cajeros o clubes? En Poblaciones podés ubicarlos en el mapa y comparar provincias y departamentos cada 100.000 habitantes.

¿Qué vas a encontrar?
️ Deporte, cajeros automáticos y plazas
️ Cuarteles de bomberos y tribunales
️ Comisarías, correos, bancos, templos y cárceles

Fuente: OpenStreetMap, 2026 (carga colaborativa, puede haber faltantes), y proyecciones de población del INDEC.

Mapa: <COMPLETAR>

#Poblaciones #OpenStreetMap #Equipamientos #Argentina', 'Música: Brightly Fancy, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/novedades_mas_lugares_en_el_mapa_reel.mp4', '34686b5e', 3179756, 'reels/novedades_mas_lugares_en_el_mapa_reel.jpg', 'b127f350', 'equipamientos_2026_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mas-lugares-en-el-mapa');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'cultura' WHERE cvi_slug = 'mas-lugares-en-el-mapa';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 361401, 0 FROM content_video WHERE cvi_slug = 'mas-lugares-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 361401);

-- fallo_aprender_resultados_por_escuela
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'novedades'), 'Pruebas Aprender por escuela: qué resolvió la Corte Suprema', 'pruebas-aprender-por-escuela-que-resolvio-la-corte-suprema', 'El 19 de noviembre de 2026, la Corte Suprema confirmó que el Estado debe entregar los resultados de Pruebas Aprender y Enseñar 2016 y 2017 de los establecimientos de Salta, sin revelar datos particulares de alumnos y docentes. La decisión fue por mayoría.', 'D', '2026-12-15', 1, 57, 720, 1280, 'El 19 de noviembre de 2026, la Corte Suprema confirmó que el Estado debe entregar los resultados de Pruebas Aprender y Enseñar 2016 y 2017 de los establecimientos de Salta, sin revelar datos particulares de alumnos y docentes. La decisión fue por mayoría.

️ Aprender es la evaluación nacional que mide, desde 2016, el nivel de los estudiantes al terminar primaria y secundaria
️ El Ministerio ofrecía promedios por municipio y sostenía que la Ley de Educación Nacional pide evitar estigmatizar a las escuelas
️ Para reservar información, el Estado debe demostrar un riesgo concreto
️ El caso comenzó con el pedido de un padre de Salta
️ Los resultados permiten fiscalizar qué medidas se toman para mejorar la situación de los grupos con menor desempeño

La información educativa de las escuelas del país se consulta en Poblaciones.

Fuente: Corte Suprema de Justicia de la Nación, causa FSA 517/2019/CS1 (19/11/2026); Infobae (26/11/2026) y La Nación (21/11/2026).

Mapa de establecimientos educativos: https://mapa.poblaciones.org/map/225201/#/l=485201!v2

#Poblaciones #Educación #PruebasAprender #AccesoALaInformación', 'Música: Aurea Carmina, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: A S, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Buenos_Aires_(32868452598).jpg', 'reels/novedades_pruebas_aprender_por_escuela_que_resolvio_la_corte_suprema_reel.mp4', '543e4682', 3068670, 'reels/novedades_pruebas_aprender_por_escuela_que_resolvio_la_corte_suprema_reel.jpg', 'e6c2ff7e', 'fallo_aprender_resultados_por_escuela_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'pruebas-aprender-por-escuela-que-resolvio-la-corte-suprema');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'pruebas-aprender-por-escuela-que-resolvio-la-corte-suprema';

-- fecundidad_en_los_censos
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'La fecundidad en los censos', 'la-fecundidad-en-los-censos', 'Los nacimientos pasaron de 770.040 en 2015 a 413.135 en 2024. En el censo 2022, las madres de 14 a 17 años eran 34.696 (2,5 % de 1.404.637); en 2010, 81.462 (5,8 % de 1.398.686).', 'D', '2026-12-14', 1, 40, 720, 1280, 'Los nacimientos pasaron de 770.040 en 2015 a 413.135 en 2024. En el censo 2022, las madres de 14 a 17 años eran 34.696 (2,5 % de 1.404.637); en 2010, 81.462 (5,8 % de 1.398.686).

️ Formosa, 2022, de 18 a 29 años: 52,9 % con hijos (33.168 de 62.757)
️ Ciudad de Buenos Aires: 15,8 % (43.106 de 272.101)
️ Mayor baja entre 2010 y 2022: Tierra del Fuego, de 54,1 % a 38,0 % (6.856 de 12.685 y 6.447 de 16.988)

Fuentes: DEIS, Ministerio de Salud de la Nación (nacidos vivos 2015 y 2024); INDEC, censos 2001, 2010 y 2022, en Poblaciones.

Mapa: https://mapa.poblaciones.org/map/229201/#/l=491701!v3

#Poblaciones #Censo2022 #Fecundidad #Argentina', 'Música: Nowhere Land, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/datos_la_fecundidad_en_los_censos_reel.mp4', '383ceac6', 2217140, 'reels/datos_la_fecundidad_en_los_censos_reel.jpg', '5eaef09c', 'fecundidad_en_los_censos_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'la-fecundidad-en-los-censos');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'la-fecundidad-en-los-censos';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 229201, 0 FROM content_video WHERE cvi_slug = 'la-fecundidad-en-los-censos' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 229201);

-- que_son_las_estadisticas_educativas
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'que-son'), 'Qué son las estadísticas educativas', 'que-son-las-estadisticas-educativas', 'En 1884 una ley pidió anotar a cada chico en un libro de matrícula. Este video recorre la historia de las estadísticas educativas, cómo se hacen en la Argentina y qué permiten conocer.', 'D', '2026-12-26', 0, 699, 1280, 720, 'En 1884 una ley pidió anotar a cada chico en un libro de matrícula. Este video recorre la historia de las estadísticas educativas, cómo se hacen en la Argentina y qué permiten conocer.

Fuentes principales: Ministerio de Educación, Consejo Federal de Educación, UNICEF-OEI e investigaciones académicas (referencias al final).

Autoría (citar como):
Pablo De Grande (2026). Qué son las estadísticas educativas.

Datos de escuelas y de asistencia escolar: https://poblaciones.org', 'Música: Almost Bliss, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.

Referencias

Agostino, H. N., Artola, A. Y. y Bertune Fatgala, M. N. (2017). La enseñanza primaria como cuestión de Estado provincial y nacional [Ponencia]. IX Congreso Virtual sobre Historia de las Mujeres.
Argentinos por la Educación. (2018). Los sistemas de información educativa en Argentina.
Assaneo, A. (2019). El analfabetismo en el sistema educativo del Territorio de Río Negro. Divulgatio, 4(10), 70-89.
Bonfiglio, J. I. y Tinoboras, C. (s.f.). Indicadores de déficit educativo [Cartografía]. Poblaciones. https://poblaciones.org/@297801
Consejo Federal de Educación. (2025). Resolución CFE N.º 494/25.
De Grande, P. y Pedicino, J. (s.f.). Establecimientos educativos, 2024 [Cartografía]. Poblaciones. https://poblaciones.org/@225201
Del Barro, C. (2024). Educación común universal y obligatoria en los Territorios Nacionales. Cadernos de História da Educação, 23, e2024-34.
Dirección Nacional de Información y Estadística Educativa. (2026). Anuario Estadístico Educativo 2025.
Heyneman, S. P. (1999). The sad story of UNESCO’s education statistics. International Journal of Educational Development, 19(1), 65-74.
Levasseur, É. (1908). Statistique graphique de l’enseignement primaire en France. Journal de la Société Statistique de Paris, 49, 141-148.
Ley 1420 de 1884. Ley de Educación Común. República Argentina.
Ministerio de Cultura y Educación. (s.f.). Censo Nacional de Docentes y Establecimientos Educativos ’94.
Ministerio de Educación. (2018). Anuario Estadístico Educativo 2017.
Ministerio de Educación. (2022). Relevamiento Anual 1996-2020.
Montalbo, A. (s.f.). Guizot Survey [Base de datos].
Rodriguez, G. y De Grande, P. (s.f.). Indicadores muestrales del primer censo de la República Argentina, 1869 [Cartografía]. Poblaciones. https://poblaciones.org/@354801
Sánchez, B. (2014). La producción y la publicación de información estadística sobre educación en la Argentina. Archivos Analíticos de Políticas Educativas, 22(108), 1-20.
Secretaría de Educación de la Nación. (2026). SInIDE. Base Nacional Homologada. Argentina.gob.ar.
Secretaría de Educación y OEI. (2025). Tendencias demográficas recientes e impactos en las ofertas del nivel inicial de la educación común.
SITEAL. (s.f.). Argentina. Perfil del país. IIEP UNESCO.
Taccari, D. O. (s.f.). Indicadores de eficiencia interna del sistema educativo. Tasa de repitencia (Informe metodológico, 1). IDECE.
UNESCO Institute for Statistics. (2025). Celebrating 25 years of the UNESCO Institute for Statistics.
UNICEF-OEI. (2024). Sistema Integral de Información Digital Educativa (SInIDE).
Zapiola, M. C. (2009). Los límites de la obligatoriedad escolar en Buenos Aires, 1884-1915. Cadernos de Pesquisa, 39(136), 69-91.', 'tutorials/que_son_las_estadisticas_educativas.mp4', 'bd85fea3', 36893606, 'tutorials/que_son_las_estadisticas_educativas.jpg', '29e31e81', 'que_son_las_estadisticas_educativas_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'que-son-las-estadisticas-educativas';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 225201, 0 FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 225201);

-- que_son_las_estadisticas_vitales
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'que-son'), 'Qué son las estadísticas vitales', 'que-son-las-estadisticas-vitales', 'Cada nacimiento y cada defunción que se inscriben en la Argentina dejan dos registros: un acta y un informe estadístico. Este video recorre su historia y explica cómo se producen y qué permiten conocer.', 'D', '2026-12-26', 0, 696, 1280, 720, 'Cada nacimiento y cada defunción que se inscriben en la Argentina dejan dos registros: un acta y un informe estadístico. Este video recorre su historia y explica cómo se producen y qué permiten conocer.

Fuentes principales: Ministerio de Salud, Naciones Unidas, OPS e investigaciones académicas (referencias al final).

Autoría (citar como):
Pablo De Grande (2026). Qué son las estadísticas vitales.

Datos por provincia y departamento: https://poblaciones.org', 'Música: Almost Bliss, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.

Referencias

Caviezel, P., Ribotta, B. y Samper, S. (2025). Códigos de muerte poco útiles en la Argentina. Años 2010-2019 [Ponencia]. XVIII Jornadas Argentinas de Estudios de Población, Córdoba, Argentina.
Caviezel, P. y Samper, S. (2024). Códigos de muerte «poco útiles» en la Ciudad y en la Provincia de Buenos Aires (2010-2019). Población de Buenos Aires, 21(33), 1-18.
Celton, D. E. y Carbonetti, A. (2006). La formación de la demografía en Argentina (1869-1947). Estudios, (19), 27-42.
Conde Vinacur, J. (2008). [Reseña de Omisión de registro de nacimientos y muertes infantiles, por M. M. Fernández et al.]. Población de Buenos Aires, 5(8), 43-46.
Daniel, C. (2012). Contar para curar: estadísticas y comunidad médica en Argentina, 1880-1940. História, Ciências, Saúde-Manguinhos, 19(1), 89-114. https://www.redalyc.org/articulo.oa?id=386138059006
De Grande, P., Bonfiglio, J. y Bullo, M. (s.f.). Estadísticas vitales, 2005-2018 [Cartografía]. Poblaciones. https://poblaciones.org/@17901
Di Liscia, M. S. (2009). Cifras y problemas. Las estadísticas y la salud en los Territorios Nacionales (1880-1940). Salud Colectiva, 5(2), 259-278. https://www.redalyc.org/articulo.oa?id=73111763008
Dirección de Estadística de Tucumán. (2026). Estadísticas vitales. Gobierno de Tucumán.
Dirección de Estadísticas e Información de Salud e Instituto Nacional de Estadística y Censos. (2000). Informe nacional sobre el registro civil y las estadísticas vitales en Argentina. Naciones Unidas.
Dirección de Estadísticas e Información en Salud. (s.f.-a). Serie histórica de defunciones ocurridas en Argentina por jurisdicción, 1914-2023 [Conjunto de datos]. Datos Argentina.
Dirección de Estadísticas e Información en Salud. (s.f.-b). Tasa de mortalidad infantil, 1990-2023 [Conjunto de datos]. Datos Argentina.
Dirección de Estadísticas e Información en Salud. (2026). Estadísticas vitales. Información básica. Argentina, año 2024 (Serie 5, N.º 68). Ministerio de Salud de la Nación.
Irarrázaval, A. (2025). La secularización de los registros del estado civil en América del Sur, ¿anticlericalismo o nacionalidad? Autoctonía, 9(especial), 2142-2186. https://doi.org/10.23854/autoc.v9i3.551
Mazzeo, V. (2004). El registro de los hechos vitales de la Ciudad de Buenos Aires. Población de Buenos Aires, 1(0), 45-53. https://www.redalyc.org/articulo.oa?id=74010011
Ministerio de Salud, Administración Nacional de la Seguridad Social y Registro Nacional de las Personas. (2020). Resolución Conjunta 6/2020. Certificado Digital de Hechos Vitales. República Argentina.
Ministerio de Salud de la Nación. (2026). Las estadísticas vitales de 2025 muestran una reducción de la mortalidad general, infantil y materna. Argentina.gob.ar.
Naciones Unidas. (2014). Principios y recomendaciones para un sistema de estadísticas vitales. Revisión 3 (Serie M, N.º 19).
Organización Panamericana de la Salud. (2018). Clasificación estadística internacional de enfermedades y problemas relacionados con la salud. Décima revisión: Vol. 2. Manual de instrucciones.
Pedicino, J. y De Grande, P. (s.f.). Estadísticas vitales, 2024 [Cartografía]. Poblaciones. https://poblaciones.org/@341001
Ribotta, B. S., Salazar Acosta, L. M. y Bertone, C. L. (2019). Evaluaciones subnacionales de la cobertura de las estadísticas vitales. Estudios recientes en América Latina. Revista Gerencia y Políticas de Salud, 18(36). https://doi.org/10.11144/Javeriana.rgps18-36.esce
Salinas, M. L. y Valenzuela, F. (2019). Historias de parentesco en la campaña rioplatense. Indígenas, esclavizados y libres en Corrientes, siglo XIX. Nuevas de Indias. Anuario del CEAC, 4, 163-193.
Secretaría de Educación y OEI. (2025). Tendencias demográficas recientes e impactos en las ofertas del nivel inicial de la educación común.
Sköld, P. (2004). The birth of population statistics in Sweden. The History of the Family, 9(1), 5-21. https://doi.org/10.1016/j.hisfam.2001.10.001
UNICEF Argentina. (2026). Natalidad en Argentina. Descenso reciente y perspectivas.', 'tutorials/que_son_las_estadisticas_vitales.mp4', '260c43ae', 36722624, 'tutorials/que_son_las_estadisticas_vitales.jpg', '5db1ff4c', 'que_son_las_estadisticas_vitales_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'que-son-las-estadisticas-vitales';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 341001, 0 FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 341001);

-- que_son_los_barrios_populares
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'que-son'), 'Qué son los barrios populares', 'que-son-los-barrios-populares', 'Hasta 2016 no había una lista nacional de villas y asentamientos. Este video recorre cómo se los contó a lo largo del tiempo, cómo funciona el Registro Nacional de Barrios Populares y qué permite conocer.', 'D', '2026-12-28', 0, 725, 1280, 720, 'Hasta 2016 no había una lista nacional de villas y asentamientos. Este video recorre cómo se los contó a lo largo del tiempo, cómo funciona el Registro Nacional de Barrios Populares y qué permite conocer.

Fuentes principales: Registro Nacional de Barrios Populares, IDECBA e investigaciones académicas (referencias al final).

Autoría (citar como):
Pablo De Grande (2026). Qué son los barrios populares.

Contorno y datos de cada barrio: https://poblaciones.org/@191801', 'Música: Almost Bliss, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.

Referencias

Bailey, K. (2012). Orville Road, Battersea: a Victorian slum. Transactions of the London and Middlesex Archaeological Society, 63, 235-248.
Ballent, A. (2018). Estado, política y vivienda entre dos peronismos. Estudios Interdisciplinarios de América Latina y el Caribe, 29(1), 34-59.
Cravino, M. C., del Río, J. P. y Duarte, J. I. (2010). Los barrios informales del Área Metropolitana de Buenos Aires. Ciudad y Territorio. Estudios Territoriales, 42(163), 83-95.
Dattoli, J., Gabosi, M. J. y Pérez, I. (2011). Relevamiento de barrios informales en el aglomerado del Gran Buenos Aires y la provincia de Córdoba. Revista CIS, 9(15), 79-86.
Decreto 358 de 2017. Registro Nacional de Barrios Populares. República Argentina.
Dirección de Estadística de Tucumán. (s.f.). Diseño de registros. Registro Nacional de Barrios Populares.
Echevarría, A. (2025). Asentamientos y acceso al suelo urbano. Ts. Territorios, 9, 19-39.
Elorza, A. L. y Alvarado Rodríguez, M. (2019). ¿Concesión estatal o conquista social? Cuaderno Urbano, 26(26), 49-68.
García Lazo, R., Rohr, S., Migliore, M., Maquieyra, J., Groos, M. L. y Poy, S. (2025). De los barrios populares a la ciudad formal. Fundar.
Gonçalves, R. S. (2020). Censos e favelas cariocas. Anais do Museu Paulista, 28, e23.
IDECBA. (2026). Los Barrios Populares Informales de la Ciudad de Buenos Aires. Evolución 2001/2022.
INDEC. (2023). Censo Nacional de Población, Hogares y Viviendas 2022 [Cartografía]. Poblaciones. https://poblaciones.org/@344701
Kaminker, S. A. y Ferrari, M. P. (2025). La intervención estatal a partir del Registro Nacional de Barrios Populares en Puerto Madryn. Geograficando, 21(1), e178.
Lebovits, N. (2026). Barrios visibles [Documento de trabajo]. SSRN.
Ley 27.453 de 2018. Régimen de Regularización Dominial para la Integración Socio Urbana. República Argentina.
Massidda, A., Camelli, E. y Snitcofsky, V. (2023). «Villas miseria» en Buenos Aires hacia mediados del siglo XX. EURE, 49(147), 1-21.
Ministerio de Vivienda y Urbanismo. (2019). Catastro Nacional de Campamentos 2019. Chile.
Pagnoni, A. G. (2026). Técnica estadística, vivienda social y ayuda panamericana para las villas miseria de Rosario. O Social em Questão, 29(64), 213-236.
Palumbo, J., Toscani, M. P., Rosa, P. C. y Martínez Araujo, Z. (2022). Políticas de hábitat, ¿en transición? Pensum, 8, 39-54.
RENABAP. (s.f.-a). Manual para el relevamiento de viviendas familiares en barrios populares.
RENABAP. (s.f.-b). Manual para la conformación y actualización del Registro Nacional de Barrios Populares.
RENABAP y TECHO. (2023). Registro Nacional de Barrios Populares, 2023 [Cartografía]. Poblaciones. https://poblaciones.org/@191801
Snitcofsky, V. (2013). Impactos urbanos de la Gran Depresión: el caso de Villa Desocupación. Cuaderno Urbano, 15(15), 93-109.
Snitcofsky, V. L. (2018). La erradicación de villas en la ciudad de Buenos Aires (1976-1983). Clepsidra, 5(10), 54-75.
TECHO-Chile. (2023). Catastro Nacional de Campamentos 2022-2023.', 'tutorials/que_son_los_barrios_populares.mp4', '5e9a3f54', 38217382, 'tutorials/que_son_los_barrios_populares.jpg', 'e616fe16', 'que_son_los_barrios_populares_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'que-son-los-barrios-populares';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 191801, 0 FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 191801);

-- que_son_los_censos_de_poblacion
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'que-son'), 'Qué son los censos de población', 'que-son-los-censos-de-poblacion', 'En 1869 cada habitante de la Argentina ocupaba un renglón en un libreto. Este video recorre la historia de los censos de población, cómo se organizan y qué permiten conocer.', 'D', '2026-12-26', 0, 675, 1280, 720, 'En 1869 cada habitante de la Argentina ocupaba un renglón en un libreto. Este video recorre la historia de los censos de población, cómo se organizan y qué permiten conocer.

Fuentes principales: INDEC, Naciones Unidas e investigaciones académicas (referencias al final).

Autoría (citar como):
Pablo De Grande (2026). Qué son los censos de población.

Datos de los censos por provincia, departamento y radio: https://poblaciones.org', 'Música: Almost Bliss, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.

Referencias

Cámara de Diputados de la Nación. (2022). Número de diputados por distrito (Proyecto de ley 2417-D-2022).
Chackiel, J. (2001). Censuses in Latin America: New approaches. Naciones Unidas.
De Grande, P. y Salvia, A. (s.f.-a). Indicadores del Censo Nacional de Población, Hogares y Viviendas, 2001 [Cartografía]. Poblaciones. https://poblaciones.org/@3601
De Grande, P. y Salvia, A. (s.f.-b). Indicadores del Censo Nacional de Población, Hogares y Viviendas, 2022 [Cartografía]. Poblaciones. https://poblaciones.org/@257701
de la Mota, L. (2015). Evaluación de cobertura y calidad del Censo 2010: la evaluación demográfica [Ponencia]. XIII Jornadas Argentinas de Estudios de Población, Salta, Argentina.
Dirección General de Estadística y Censos. (2010a). La Ciudad de Buenos Aires en los censos de 1778 y 1810. Población de Buenos Aires, 7(11), 75-85.
Dirección General de Estadística y Censos. (2010b). Los censos modernos y el Censo del Bicentenario. Población de Buenos Aires, 7(12), 69-84.
Fornari, C. G. y Agüero Iturbe, J. L. (2023). Una mirada retrospectiva de la invisibilización. Propedéutica de las estadísticas afrodescendientes en Argentina. UCES.
García-Román, J. y López-Gay, A. (2010). Los censos de población basados en registros (Papers de Demografia, 364). Centre d''Estudis Demogràfics.
Hecht, A. C., Cúneo, P., De Grande, P. y Longhi, F. (s.f.). Mapa de pueblos indígenas, lenguas y educación intercultural en Argentina [Cartografía]. Poblaciones. https://poblaciones.org/@81801
Instituto Nacional de Estadística y Censos. (2010). Manual del censista. Vivienda particular. Cuestionario básico.
Instituto Nacional de Estadística y Censos. (2022). Lecciones aprendidas del Censo Nacional de Población, Hogares y Viviendas 2022.
Instituto Nacional de Estadística y Censos. (2023). Censo 2022. Indicadores demográficos, por sexo y edad.
Instituto Nacional de Estadística y Censos. (2024). Censo 2022. Base de datos REDATAM. Aspectos metodológicos.
Leszczyńska, C. (2022). Polish population censuses in the 19th and 20th centuries. Studia Historiae Oeconomicae, 40(1). https://doi.org/10.14746/sho.2022.40.1.001
Massé, G. (2005). Reflexiones acerca de las metodologías alternativas de medición censal [Ponencia]. VIII Jornadas Argentinas de Estudios de Población, Tandil, Argentina.
Ministerio del Interior. (s.f.). Evolución de la población por provincias. Argentina.gob.ar.
Monti, N. L. (2021). CSJN. Sisti, Pedro Luis y otro c/ Estado Nacional y otros s/ amparo. Debates sobre Derechos Humanos, (5), 97-106.
Naciones Unidas. (2010). Principios y recomendaciones para los censos de población y habitación. Revisión 2 (Serie M, N.º 67).
Northern Ireland Statistics and Research Agency. (s.f.). History of the census.
Novick, S. (2004). Aspectos jurídico-políticos de los censos en la Argentina: 1852-1995 (Documentos de Trabajo, 39). Instituto de Investigaciones Gino Germani.
Ocar, C., Nadali, L. A. y Labat, S. D. (2023). Los tres últimos censos en la Argentina. La experiencia en la Provincia de Misiones. Población de Buenos Aires, 20(32).
Otero, H. (2011). El concepto de población en el sistema estadístico de Argentina, 1869-2001. Estatística e Sociedade, (1), 7-25.
Piñeiro, E. T. (2010). El Censo Nacional de 1869. En A. D. Leiva (Coord.), Los días de Sarmiento (Tomo I). Dunken.
Statistics Canada. (2019). History of the census of Canada.', 'tutorials/que_son_los_censos_de_poblacion.mp4', '0baf5953', 35449710, 'tutorials/que_son_los_censos_de_poblacion.jpg', 'faf176f7', 'que_son_los_censos_de_poblacion_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'que-son-los-censos-de-poblacion';

-- reel_ballotage_2015_densidad
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'Balotaje 2015 y densidad', 'balotaje-2015-y-densidad', 'El nuevo estilo de tramas de Poblaciones muestra los indicadores como puntos, y permite superponer variables de un mismo indicador. El ejemplo compara los votos de dos fórmulas en la elección presidencial de 2015.', 'D', '2026-12-22', 1, 55, 720, 1280, 'El nuevo estilo de tramas de Poblaciones muestra los indicadores como puntos, y permite superponer variables de un mismo indicador. El ejemplo compara los votos de dos fórmulas en la elección presidencial de 2015.

Datos: elecciones presidenciales de 2015 en Poblaciones, a partir del Atlas Electoral de Andy Tow (bases oficiales de la Dirección Nacional Electoral). Los votos por radio censal son estimados.

#Poblaciones #Elecciones #Mapas', 'Música: Newer Wave, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/datos_balotaje_2015_y_densidad_reel.mp4', 'e893e456', 2931662, 'reels/datos_balotaje_2015_y_densidad_reel.jpg', 'fa47b334', 'reel_ballotage_2015_densidad_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'balotaje-2015-y-densidad');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'participacion' WHERE cvi_slug = 'balotaje-2015-y-densidad';
INSERT INTO content_video_source (cvw_video_id, cvw_work_id, cvw_order) SELECT cvi_id, 6701, 0 FROM content_video WHERE cvi_slug = 'balotaje-2015-y-densidad' AND NOT EXISTS (SELECT 1 FROM content_video_source WHERE cvw_video_id = cvi_id AND cvw_work_id = 6701);

-- tutorial_1_1_conocer_el_mapa
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Conocer el mapa', 'conocer-el-mapa', 'Cómo usar el mapa de Poblaciones, con un ejemplo: el acceso a gas de red en Mendoza. Se busca la provincia, se suma al mapa el indicador de acceso a gas de red, se comparan los departamentos según los hogares que cocinan con garrafa o leña, se acerca el mapa al Gran Mendoza hasta los radios censales, se abre la ficha de un radio y se mira el lugar en la imagen satelital.', 'D', '2026-12-23', 0, 206, 1920, 1080, 'Cómo usar el mapa de Poblaciones, con un ejemplo: el acceso a gas de red en Mendoza. Se busca la provincia, se suma al mapa el indicador de acceso a gas de red, se comparan los departamentos según los hogares que cocinan con garrafa o leña, se acerca el mapa al Gran Mendoza hasta los radios censales, se abre la ficha de un radio y se mira el lugar en la imagen satelital.

Datos: Censo Nacional de Población, Hogares y Viviendas 2022. Ficha técnica: https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=257701', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Federico Cardoner, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Gas_Stove_Burner_Blue_Flame_(28409479226).jpg
Apertura. Foto: David, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Vineyard_in_Mendoza,_Argentina.jpg
Apertura. Foto: LWY, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Mendoza_city,_Argentina.jpg', 'tutorials/tutoriales_conocer_el_mapa.mp4', '59343c19', 19822246, 'tutorials/tutoriales_conocer_el_mapa.jpg', '4781a93c', 'tutorial_1_1_conocer_el_mapa_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'conocer-el-mapa');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'conocer-el-mapa';

-- tutorial_1_1_conocer_el_mapa_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Conocer el mapa', 'conocer-el-mapa-en-un-minuto', 'En un minuto: cómo elegir un lugar, sumar un indicador, pasar de la provincia al radio censal y abrir la ficha de un área.', 'D', '2026-12-16', 1, 52, 720, 1280, 'En un minuto: cómo elegir un lugar, sumar un indicador, pasar de la provincia al radio censal y abrir la ficha de un área.

Datos del ejemplo: INDEC, Censo 2022, en Poblaciones.

Mapa: https://mapa.poblaciones.org/map/257701/#/&!r79075/l=6301!v3!a1!l1
Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Censo2022 #Tutorial', 'Música: Backbay Lounge, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_conocer_el_mapa_reel.mp4', '6daf0305', 2777413, 'reels/tutoriales_conocer_el_mapa_reel.jpg', 'f6f5f657', 'tutorial_1_1_conocer_el_mapa_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'conocer-el-mapa-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'conocer-el-mapa-en-un-minuto';

-- tutorial_1_2_leer_un_indicador
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Leer un indicador', 'leer-un-indicador', 'Cómo interpretar las cifras de un indicador en Poblaciones, con un ejemplo: las necesidades básicas insatisfechas en Tucumán. Se suman al mapa las Necesidades Básicas Insatisfechas, se ordenan los departamentos con el ranking, se consulta en la ficha de un departamento la cantidad de hogares con NBI y el total de hogares, se pasa de la cantidad al total y al porcentaje en el panel, se miran los censos de 2001 y 2022, se los compara y se muestran los valores sobre el mapa.', 'D', '2026-12-23', 0, 250, 1920, 1080, 'Cómo interpretar las cifras de un indicador en Poblaciones, con un ejemplo: las necesidades básicas insatisfechas en Tucumán. Se suman al mapa las Necesidades Básicas Insatisfechas, se ordenan los departamentos con el ranking, se consulta en la ficha de un departamento la cantidad de hogares con NBI y el total de hogares, se pasa de la cantidad al total y al porcentaje en el panel, se miran los censos de 2001 y 2022, se los compara y se muestran los valores sobre el mapa.

Datos: Censos Nacionales de Población, Hogares y Viviendas 2001, 2010 y 2022. Fichas técnicas: https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=3601 · https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=3701 · https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=257701

Definiciones: INDEC, https://redatam.indec.gob.ar/redarg/CENSOS/CPV2022/Docs/Redatam_Definiciones_de_la_base_de_datos.pdf', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'tutorials/tutoriales_leer_un_indicador.mp4', '1c4351b9', 24220852, 'tutorials/tutoriales_leer_un_indicador.jpg', '2f3975c5', 'tutorial_1_2_leer_un_indicador_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'leer-un-indicador');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'leer-un-indicador';

-- tutorial_1_3_caracterizar_una_zona
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Caracterizar una zona', 'caracterizar-una-zona', 'Cómo usar Poblaciones para describir una zona, con un ejemplo: un equipo municipal que necesita información para abrir un espacio de apoyo escolar en Comodoro Rivadavia, en Chubut. Se acota el mapa a la ciudad a través del buscador, se consulta dónde hay chicos de 6 a 12 años y dónde hay hogares con hacinamiento, se suman escuelas primarias, bibliotecas populares y barrios populares, se dibuja una zona circular y se mira el terreno con el relieve, StreetView y la medición de distancias.', 'D', '2026-12-23', 0, 268, 1920, 1080, 'Cómo usar Poblaciones para describir una zona, con un ejemplo: un equipo municipal que necesita información para abrir un espacio de apoyo escolar en Comodoro Rivadavia, en Chubut. Se acota el mapa a la ciudad a través del buscador, se consulta dónde hay chicos de 6 a 12 años y dónde hay hogares con hacinamiento, se suman escuelas primarias, bibliotecas populares y barrios populares, se dibuja una zona circular y se mira el terreno con el relieve, StreetView y la medición de distancias.

Datos: Censo Nacional de Población, Hogares y Viviendas 2022; Infraestructura, agentes y actividades culturales (SINCA - CONABIP), 2022; Establecimientos educativos 2024; Registro Nacional de Barrios Populares 2023. Fichas técnicas: https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=257701 · https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=145401 · https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=225201 · https://mapa.poblaciones.org/services/metadata/GetWorkMetadataPdf?w=191801', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Carátula. Foto: nestor galina, CC BY 2.0, Flickr: https://www.flickr.com/photos/11755553@N08/2517572586
Apertura. Foto: Gastón Cuello, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Edificio_Municipalidad_de_Trelew.JPG
Apertura. Foto: Bart Everson, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Classroom_142604.jpg
Apertura. Foto: Gonce, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Comodoro_Rivadavia_-_Plaza_Soberan%C3%ADa.jpg', 'tutorials/tutoriales_caracterizar_una_zona.mp4', '2cbd55a1', 25818732, 'tutorials/tutoriales_caracterizar_una_zona.jpg', 'a9cc1e1c', 'tutorial_1_3_caracterizar_una_zona_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'caracterizar-una-zona');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'habitat' WHERE cvi_slug = 'caracterizar-una-zona';

-- tutorial_1_4_llevar_resultados_a_un_informe
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Llevar los resultados a un informe', 'llevar-los-resultados-a-un-informe', 'Cómo llevar a un informe lo que ofrece Poblaciones. Se redacta un informe completo sobre la atención de la salud en Santa Rosa, en La Pampa, y cada sección toma los datos de una manera distinta: datos clave consultados en el resumen de la zona, un listado descargado en una planilla, una tabla que se convierte en gráfico, mapas guardados como imagen y recortados, y una sección de fuentes con el enlace a los metadatos.', 'D', '2026-12-23', 0, 274, 1920, 1080, 'Cómo llevar a un informe lo que ofrece Poblaciones. Se redacta un informe completo sobre la atención de la salud en Santa Rosa, en La Pampa, y cada sección toma los datos de una manera distinta: datos clave consultados en el resumen de la zona, un listado descargado en una planilla, una tabla que se convierte en gráfico, mapas guardados como imagen y recortados, y una sección de fuentes con el enlace a los metadatos.

Datos: Evolución de población, hogares y viviendas (1991-2022); Establecimientos de salud, 2018 y 2022; Indicadores del Censo Nacional de Población, Hogares y Viviendas, 2010 y 2022.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Carátula. Foto: rintakumpu, CC BY 2.0, Flickr: https://www.flickr.com/photos/8875143@N04/2594685837
Apertura. Foto: Unknown, CC BY 2.5 ar, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Hospital_durand_gcba_entrada.jpg
Apertura. Foto: Vlasta x, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Banco_Hipotecario_Nacional,_Santa_Rosa,_La_Pampa,_Argentina,_2026.jpg', 'tutorials/tutoriales_llevar_los_resultados_a_un_informe.mp4', '58af7a52', 26294239, 'tutorials/tutoriales_llevar_los_resultados_a_un_informe.jpg', '312d5dc1', 'tutorial_1_4_llevar_resultados_a_un_informe_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'llevar-los-resultados-a-un-informe';

-- tutorial_2_1_la_primera_cartografia_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'La primera cartografía', 'la-primera-cartografia', 'Se crea la cartografía y un dataset, se importa una planilla con latitud y longitud, se georreferencia y se publica el mapa, eligiendo quién puede verlo. El ejemplo es el relevamiento de espacios comunitarios de una organización.', 'D', '2026-12-15', 1, 40, 720, 1280, 'Se crea la cartografía y un dataset, se importa una planilla con latitud y longitud, se georreferencia y se publica el mapa, eligiendo quién puede verlo. El ejemplo es el relevamiento de espacios comunitarios de una organización.

Poblaciones: https://poblaciones.org
Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Tutorial #Cartografia', 'Música: Beachfront Celebration, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Foto: USDAgov, CC BY 2.0, Flickr: https://www.flickr.com/photos/41284017@N08/8636608915', 'reels/tutoriales_la_primera_cartografia_reel.mp4', '99a522f1', 2142259, 'reels/tutoriales_la_primera_cartografia_reel.jpg', '0308a898', 'tutorial_2_1_la_primera_cartografia_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'la-primera-cartografia');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'la-primera-cartografia';

-- tutorial_creando_un_ranking_de_municipios
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), '¿Dónde hay más gente por centro de salud?', 'donde-hay-mas-gente-por-centro-de-salud', 'Cómo armar un ránking de municipios: se descarga la delimitación, se la carga en una cartografía como polígonos, se cuentan los establecimientos de salud y los habitantes de cada uno, se calcula la razón, se agrupa en cuartiles y se ordena en el mapa publicado.', 'D', '2026-12-23', 0, 264, 1920, 1080, 'Cómo armar un ránking de municipios: se descarga la delimitación, se la carga en una cartografía como polígonos, se cuentan los establecimientos de salud y los habitantes de cada uno, se calcula la razón, se agrupa en cuartiles y se ordena en el mapa publicado.

Fuentes: Municipios y otras formas de gobiernos locales, 2022; Establecimientos de salud, 2022; Censo Nacional de Población, Hogares y Viviendas 2022, por radio. Filmado en una instalación de prueba de Poblaciones.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Hnspaez, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:CAPS_DE_LA_COLINA.jpg
Apertura. Foto: Bart Everson, CC BY 2.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Classroom_142604.jpg
Apertura. Foto: Horacio Cambeiro, CC BY 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Parada_de_colectivos_sobre_Ruta_Provincial_7_en_intersecci%C3%B3n_con_Ruta_Provincial_223_(Ruiz_de_Montoya).jpg', 'tutorials/tutoriales_donde_hay_mas_gente_por_centro_de_salud.mp4', '3fca3508', 25571884, 'tutorials/tutoriales_donde_hay_mas_gente_por_centro_de_salud.jpg', '4dd67b76', 'tutorial_creando_un_ranking_de_municipios_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud';

-- tutorial_creando_un_ranking_de_municipios_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), '¿Dónde hay más gente por centro de salud?', 'donde-hay-mas-gente-por-centro-de-salud-en-un-minuto', 'Cómo armar en Poblaciones un ránking de municipios: se cuentan los establecimientos de salud con internación y los habitantes de cada uno, se calcula la razón y se ordena en el mapa publicado.', 'D', '2026-12-24', 1, 62, 720, 1280, 'Cómo armar en Poblaciones un ránking de municipios: se cuentan los establecimientos de salud con internación y los habitantes de cada uno, se calcula la razón y se ordena en el mapa publicado.

Datos: municipios, establecimientos de salud y censo 2022, en Poblaciones.

Tutorial completo: <COMPLETAR>

#Poblaciones #SantaFe #Municipios', 'Música: Water Droplets on the River, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_donde_hay_mas_gente_por_centro_de_salud_reel.mp4', '03ddb14e', 3359135, 'reels/tutoriales_donde_hay_mas_gente_por_centro_de_salud_reel.jpg', '2c2871ac', 'tutorial_creando_un_ranking_de_municipios_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'salud' WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud-en-un-minuto';

-- tutorial_mapa_de_lugares
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Un mapa de lugares, paso a paso', 'un-mapa-de-lugares-paso-a-paso', 'Cómo hacer en Poblaciones un mapa de lugares con datos propios, desde la planilla hasta el mapa publicado.', 'D', '2026-12-23', 0, 525, 1920, 1080, 'Cómo hacer en Poblaciones un mapa de lugares con datos propios, desde la planilla hasta el mapa publicado.

Ejemplo: oferta de nivel inicial, primario y secundario del departamento de Chilecito, La Rioja (Establecimientos educativos, 2024).', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Wenceslao87, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Parte_de_la_biblioteca_perteneciente_a_la_Escuela_Primaria_N%C2%B0_19.jpg
Apertura. Foto: Shenbe, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Chilecito,_La_Rioja.JPG', 'tutorials/tutoriales_un_mapa_de_lugares_paso_a_paso.mp4', 'e77e0fae', 50603489, 'tutorials/tutoriales_un_mapa_de_lugares_paso_a_paso.jpg', 'c8c9cc25', 'tutorial_mapa_de_lugares_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso';

-- tutorial_mapa_de_lugares_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Un mapa de lugares, paso a paso', 'un-mapa-de-lugares-paso-a-paso-en-un-minuto', 'Cómo hacer en Poblaciones un mapa de lugares con tu información, desde la planilla hasta el mapa publicado. El ejemplo muestra las escuelas de Chilecito, en La Rioja, por nivel.', 'D', '2026-12-24', 1, 44, 720, 1280, 'Cómo hacer en Poblaciones un mapa de lugares con tu información, desde la planilla hasta el mapa publicado. El ejemplo muestra las escuelas de Chilecito, en La Rioja, por nivel.

Información del ejemplo: Establecimientos educativos, 2024, en Poblaciones.

Mapa: <COMPLETAR>
Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Tutorial #Escuelas', 'Música: Back on Track, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_un_mapa_de_lugares_paso_a_paso_reel.mp4', '8d255289', 2372570, 'reels/tutoriales_un_mapa_de_lugares_paso_a_paso_reel.jpg', 'f1a84247', 'tutorial_mapa_de_lugares_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso-en-un-minuto';

-- tutorial_mapa_departamentos
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Un mapa por departamento, paso a paso', 'un-mapa-por-departamento-paso-a-paso', 'Cómo hacer en Poblaciones un mapa con información para cada departamento, desde la planilla hasta el mapa publicado.', 'D', '2026-12-23', 0, 438, 1920, 1080, 'Cómo hacer en Poblaciones un mapa con información para cada departamento, desde la planilla hasta el mapa publicado.

Ejemplo: empleo industrial y nivel de remuneración media por departamento, marzo de 2026 (Observatorio de Empleo y Dinámica Empresarial, Secretaría de Trabajo).', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'tutorials/tutoriales_un_mapa_por_departamento_paso_a_paso.mp4', '5de239ac', 42256002, 'tutorials/tutoriales_un_mapa_por_departamento_paso_a_paso.jpg', 'fd6ede10', 'tutorial_mapa_departamentos_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso';

-- tutorial_mapa_departamentos_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Un mapa por departamento, paso a paso', 'un-mapa-por-departamento-paso-a-paso-en-un-minuto', 'Cómo hacer en Poblaciones un mapa por departamento con tu información, desde la planilla hasta el mapa publicado. El ejemplo reúne puestos de empleo industrial y nivel de remuneración.', 'D', '2026-12-24', 1, 53, 720, 1280, 'Cómo hacer en Poblaciones un mapa por departamento con tu información, desde la planilla hasta el mapa publicado. El ejemplo reúne puestos de empleo industrial y nivel de remuneración.

Información del ejemplo: Observatorio de Empleo y Dinámica Empresarial, Secretaría de Trabajo, marzo de 2026.

Mapa: <COMPLETAR>
Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Tutorial #Departamentos', 'Música: Disco con Tutti, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_un_mapa_por_departamento_paso_a_paso_reel.mp4', 'fdc46ab6', 2868200, 'reels/tutoriales_un_mapa_por_departamento_paso_a_paso_reel.jpg', 'a1926dab', 'tutorial_mapa_departamentos_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso-en-un-minuto';

-- tutorial_mejorando_mapa_departamentos
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Mejorando el mapa departamental', 'mejorando-el-mapa-departamental', 'Cómo mejorar en Poblaciones un mapa de información departamental: indicadores complementarios, nivel provincial con «Sumarizar dataset», metadatos completos, una serie de dos ediciones y un indicador externo.', 'D', '2026-12-23', 0, 355, 1920, 1080, 'Cómo mejorar en Poblaciones un mapa de información departamental: indicadores complementarios, nivel provincial con «Sumarizar dataset», metadatos completos, una serie de dos ediciones y un indicador externo.

Ejemplo: empleo industrial por departamento y provincia, marzo de 2023 y marzo de 2026 (Observatorio de Empleo y Dinámica Empresarial, Secretaría de Trabajo).', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Rodelar, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Interior_industria_maderera.jpg', 'tutorials/tutoriales_mejorando_el_mapa_departamental.mp4', '18c2d5d5', 34260323, 'tutorials/tutoriales_mejorando_el_mapa_departamental.jpg', '0d954234', 'tutorial_mejorando_mapa_departamentos_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'mejorando-el-mapa-departamental';

-- tutorial_mejorando_mapa_departamentos_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Mejorando el mapa departamental', 'mejorando-el-mapa-departamental-en-un-minuto', 'Cómo ampliar un mapa de información departamental con indicadores complementarios, un nivel provincial, metadatos más completos y una segunda edición. El ejemplo parte de un mapa de puestos de empleo industrial.', 'D', '2026-12-24', 1, 63, 720, 1280, 'Cómo ampliar un mapa de información departamental con indicadores complementarios, un nivel provincial, metadatos más completos y una segunda edición. El ejemplo parte de un mapa de puestos de empleo industrial.

Información del ejemplo: Observatorio de Empleo y Dinámica Empresarial, Secretaría de Trabajo, marzo de 2023 y marzo de 2026.

Mapa: <COMPLETAR>
Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Tutorial #Departamentos', 'Música: Comin Round the Mountain, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_mejorando_el_mapa_departamental_reel.mp4', 'a37b50aa', 3389991, 'reels/tutoriales_mejorando_el_mapa_departamental_reel.jpg', 'c267de69', 'tutorial_mejorando_mapa_departamentos_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'mejorando-el-mapa-departamental-en-un-minuto';

-- tutorial_niveles_de_visibilidad
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Niveles de visibilidad', 'niveles-de-visibilidad', 'Los cuatro niveles de visibilidad de una cartografía en Poblaciones: privada, con enlace, pública e indexada.', 'D', '2026-12-26', 0, 237, 1920, 1080, 'Los cuatro niveles de visibilidad de una cartografía en Poblaciones: privada, con enlace, pública e indexada.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'tutorials/tutoriales_niveles_de_visibilidad.mp4', '8b72e277', 22910898, 'tutorials/tutoriales_niveles_de_visibilidad.jpg', 'a60aa5f8', 'tutorial_niveles_de_visibilidad_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'niveles-de-visibilidad';

-- tutorial_segmentos_para_mostrar_flujos
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Flujos en el mapa', 'flujos-en-el-mapa', 'Cómo dibujar flujos como segmentos: una planilla con las coordenadas de origen y de destino en cada fila se georreferencia con la opción «Georreferenciar segmentos», se colorea por categorías y se publica. Sirve para mostrar turismo, migración, intercambios o desplazamientos registrados en un relevamiento.', 'D', '2026-12-23', 0, 189, 1920, 1080, 'Cómo dibujar flujos como segmentos: una planilla con las coordenadas de origen y de destino en cada fila se georreferencia con la opción «Georreferenciar segmentos», se colorea por categorías y se publica. Sirve para mostrar turismo, migración, intercambios o desplazamientos registrados en un relevamiento.

El ejemplo usa cifras inventadas sobre ciudades de origen de visitantes a Villa Carlos Paz (Córdoba). Filmado en una instalación de prueba de Poblaciones.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Reina Himelfarb, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Reloj_Cuc%C3%BA.jpg
Apertura. Foto: Alakasam, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Terminal_de_%C3%B3mnibus_C%C3%B3rdoba_(Argentina)_2010-07-12.jpg
Apertura. Foto: Achim Lammerts (Syntaxys), CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:2025-08-31_D300-7711_Achim-Lammerts_Mannheim-Rheinhafen.jpg', 'tutorials/tutoriales_flujos_en_el_mapa.mp4', '646c9ae2', 18458015, 'tutorials/tutoriales_flujos_en_el_mapa.jpg', '04cf9dd8', 'tutorial_segmentos_para_mostrar_flujos_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'cultura' WHERE cvi_slug = 'flujos-en-el-mapa';

-- tutorial_segmentos_para_mostrar_flujos_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), 'Flujos en el mapa', 'flujos-en-el-mapa-en-un-minuto', 'Cómo mostrar en Poblaciones líneas entre orígenes y destinos a partir de una planilla. Sirve para turismo, migración o intercambios. El ejemplo usa cifras inventadas sobre visitantes a Villa Carlos Paz.', 'D', '2026-12-27', 1, 56, 720, 1280, 'Cómo mostrar en Poblaciones líneas entre orígenes y destinos a partir de una planilla. Sirve para turismo, migración o intercambios. El ejemplo usa cifras inventadas sobre visitantes a Villa Carlos Paz.

Tutorial completo: <COMPLETAR>

#Poblaciones #Mapas #Turismo', 'Música: Happy Bee, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_flujos_en_el_mapa_reel.mp4', '844c34b1', 3034729, 'reels/tutoriales_flujos_en_el_mapa_reel.jpg', '00d7282b', 'tutorial_segmentos_para_mostrar_flujos_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'cultura' WHERE cvi_slug = 'flujos-en-el-mapa-en-un-minuto';

-- tutorial_vinculando_escuelas_y_bibliotecas
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), '¿A qué distancia está la biblioteca?', 'a-que-distancia-esta-la-biblioteca', 'Cómo medir distancias y cobertura: se descargan las escuelas desde el visor, se cargan en una cartografía, se rastrea la biblioteca más cercana a cada una, se definen tramos de distancia, se dibujan los trayectos como segmentos y se publica el mapa.', 'D', '2026-12-23', 0, 257, 1920, 1080, 'Cómo medir distancias y cobertura: se descargan las escuelas desde el visor, se cargan en una cartografía, se rastrea la biblioteca más cercana a cada una, se definen tramos de distancia, se dibujan los trayectos como segmentos y se publica el mapa.

Fuentes: Establecimientos educativos, 2024; Infraestructura, agentes y actividades culturales (SINCA - CONABIP, 2022). Las distancias son en línea recta. Filmado en una instalación de prueba de Poblaciones.', 'Música: Inspired, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.
Apertura. Foto: Glossyqueen, CC BY-SA 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Books_on_shelves_(121).jpg
Apertura. Foto: Hnspaez, CC BY-SA 3.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:CAPS_DE_LA_COLINA.jpg
Apertura. Foto: Horacio Cambeiro, CC BY 4.0, Wikimedia Commons: https://commons.wikimedia.org/wiki/File:Parada_de_colectivos_sobre_Ruta_Provincial_7_en_intersecci%C3%B3n_con_Ruta_Provincial_223_(Ruiz_de_Montoya).jpg', 'tutorials/tutoriales_a_que_distancia_esta_la_biblioteca.mp4', '02d86def', 24821543, 'tutorials/tutoriales_a_que_distancia_esta_la_biblioteca.jpg', '6b2fae0e', 'tutorial_vinculando_escuelas_y_bibliotecas_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca';

-- tutorial_vinculando_escuelas_y_bibliotecas_reel
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'tutoriales'), '¿A qué distancia está la biblioteca?', 'a-que-distancia-esta-la-biblioteca-en-un-minuto', 'Cómo medir en Poblaciones la distancia desde cada escuela primaria de Catamarca hasta la biblioteca popular más cercana, agruparla en tramos y dibujar los trayectos.', 'D', '2026-12-24', 1, 48, 720, 1280, 'Cómo medir en Poblaciones la distancia desde cada escuela primaria de Catamarca hasta la biblioteca popular más cercana, agruparla en tramos y dibujar los trayectos.

Datos: establecimientos educativos (2024) y SINCA, CONABIP (2022). Distancias en línea recta.

Tutorial completo: <COMPLETAR>

#Poblaciones #Catamarca #Bibliotecas', 'Música: Brightly Fancy, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/tutoriales_a_que_distancia_esta_la_biblioteca_reel.mp4', '0b6b8966', 2625061, 'reels/tutoriales_a_que_distancia_esta_la_biblioteca_reel.jpg', '538f2187', 'tutorial_vinculando_escuelas_y_bibliotecas_reel_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca-en-un-minuto');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'educacion' WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca-en-un-minuto';

-- viven_solos
INSERT INTO content_video (cvi_video_type_id, cvi_caption, cvi_slug, cvi_summary, cvi_status, cvi_date, cvi_is_vertical, cvi_duration_seconds, cvi_width, cvi_height, cvi_description, cvi_credits, cvi_file, cvi_file_version, cvi_file_bytes, cvi_cover, cvi_cover_version, cvi_source, cvi_update) SELECT (SELECT cvt_id FROM content_video_type WHERE cvt_slug = 'datos'), 'Viven solos', 'viven-solos', '¿Cuántos hogares son de una sola persona? Pasaron del 15,0 % en 2001 (1.511.123 de 10.073.625) al 24,6 % en 2022 (3.921.516 de 15.932.302).', 'D', '2026-12-14', 1, 36, 720, 1280, '¿Cuántos hogares son de una sola persona? Pasaron del 15,0 % en 2001 (1.511.123 de 10.073.625) al 24,6 % en 2022 (3.921.516 de 15.932.302).

️ Ciudad de Buenos Aires, 2022: 39,3 % (553.088 de 1.406.735)
️ Recoleta (Comuna 2): 49,2 % (41.251 de 83.818)
️ Perfiles según la edad: Elizabeth Jelin (2017), con base en Torrado (2003)

Fuente: INDEC, censos 2001, 2010 y 2022, en Poblaciones.

Mapa: https://mapa.poblaciones.org/map/257701/#/l=494601!v3!a1!l1

#Poblaciones #Censo2022 #Hogares #Argentina', 'Música: Electrodoodle, Kevin MacLeod (incompetech.com), CC BY 4.0
Licencia: https://creativecommons.org/licenses/by/4.0/ Se recortó y se ajustó su volumen.', 'reels/datos_viven_solos_reel.mp4', '6f3d4ea4', 1979532, 'reels/datos_viven_solos_reel.jpg', 'f4dd97fa', 'viven_solos_gem.mp4', NOW() FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_video WHERE cvi_slug = 'viven-solos');
INSERT IGNORE INTO content_video_topic (cvp_video_id, cvp_metric_group_id, cvp_order) SELECT cvi_id, lgr_id, 0 FROM content_video JOIN metric_group ON lgr_slug = 'poblacion' WHERE cvi_slug = 'viven-solos';

-- Capítulos
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Presentación' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 49, 'Elegir una zona' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 49);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 65, 'Ver cantidad y total' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 65);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 95, 'Ubicar en el mapa' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 95);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 116, 'Comparar ediciones' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 116);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 141, 'Desagregar un departamento' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 141);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 194, 'Filtrar lo rural' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 194);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 223, 'Descargar los datos' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 223);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 236, 'Cierre' FROM content_video WHERE cvi_slug = 'interpretar-el-panel-de-estadisticas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 236);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'El encargo' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 46, 'Mortalidad infantil' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 46);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 97, 'Comparar dos años' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 97);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 130, 'El departamento' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 130);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 168, 'Cobertura y centros' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 168);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 222, 'El afiche' FROM content_video WHERE cvi_slug = 'salud-en-san-juan' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 222);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'La consigna' FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 56, 'El mapa de 1869' FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 56);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 114, 'El mapa de 2022' FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 114);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 152, 'La comparación' FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 152);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 191, 'El afiche' FROM content_video WHERE cvi_slug = 'cordoba-en-1869-y-en-2022' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 191);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Ubicar un lugar' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 80, 'Sumar capas de uso y población' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 80);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 152, 'Consultar el acceso' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 152);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 185, 'Relevar con Street View' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 185);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 249, 'Armar la planilla' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 249);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 291, 'Cargar la cartografía' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 291);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 360, 'Publicar y compartir' FROM content_video WHERE cvi_slug = 'mapeo-colaborativo-del-transporte' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 360);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'La nota' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 59, 'La provincia' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 59);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 127, 'Comparar 1991 y 2022' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 127);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 193, 'Las localidades' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 193);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 266, 'La capital por radios' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 266);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 320, 'Natalidad y jubilaciones' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 320);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 379, 'Verificación y publicación' FROM content_video WHERE cvi_slug = 'una-provincia-que-envejece' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 379);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Qué son las estadísticas educativas' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 33, 'Lo que cuentan' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 33);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 78, '¿Qué es un alumno?' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 78);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 151, 'Libros, planillas y censos' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 151);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 278, 'De la escuela al total' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 278);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 337, 'Las mismas palabras' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 337);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 408, 'Pasar, repetir, dejar' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 408);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 473, 'La vuelta al nombre' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 473);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 569, 'Lo que permiten conocer' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-educativas' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 569);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Qué son las estadísticas vitales' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 36, 'Dos registros por cada hecho' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 36);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 90, 'De la parroquia al Estado' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 90);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 204, 'El registro en la Argentina' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 204);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 311, 'El recorrido del dato' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 311);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 404, 'Lugar y causa' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 404);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 465, 'Lo que puede faltar' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 465);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 550, 'Lo que permiten ver' FROM content_video WHERE cvi_slug = 'que-son-las-estadisticas-vitales' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 550);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Qué son los barrios populares' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 38, 'Tres condiciones' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 38);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 109, 'Un nombre, un tamaño, un borde' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 109);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 189, 'Contar para trasladar' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 189);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 303, 'Un país sin padrón' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 303);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 367, 'El registro nacional' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 367);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 468, 'Casa por casa' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 468);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 530, 'Lo que muestra el mapa' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 530);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 611, 'Cómo leer las cifras' FROM content_video WHERE cvi_slug = 'que-son-los-barrios-populares' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 611);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Qué son los censos de población' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 35, 'Contar a cada persona' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 35);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 104, 'Del padrón al censo' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 104);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 173, 'El libreto de 1869' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 173);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 290, 'Preguntas que cambian' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 290);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 365, 'Casa por casa' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 365);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 477, 'Quiénes quedan sin contar' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 477);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 532, 'Lo que permiten conocer' FROM content_video WHERE cvi_slug = 'que-son-los-censos-de-poblacion' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 532);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Ubicar un lugar' FROM content_video WHERE cvi_slug = 'conocer-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 60, 'Sumar un indicador' FROM content_video WHERE cvi_slug = 'conocer-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 60);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 106, 'Acercarse a una ciudad' FROM content_video WHERE cvi_slug = 'conocer-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 106);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 134, 'Ver un radio' FROM content_video WHERE cvi_slug = 'conocer-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 134);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Sumar un indicador' FROM content_video WHERE cvi_slug = 'leer-un-indicador' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 83, 'Ordenar con el ranking' FROM content_video WHERE cvi_slug = 'leer-un-indicador' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 83);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 132, 'Cantidad, total y porcentaje' FROM content_video WHERE cvi_slug = 'leer-un-indicador' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 132);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 151, 'Comparar series' FROM content_video WHERE cvi_slug = 'leer-un-indicador' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 151);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Acotar a un área' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 59, 'Sumar un indicador' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 59);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 92, 'Combinar indicadores' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 92);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 117, 'Ver instituciones' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 117);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 139, 'Ver otras capas' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 139);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 159, 'Dibujar una zona' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 159);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 200, 'Mapa base y herramientas' FROM content_video WHERE cvi_slug = 'caracterizar-una-zona' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 200);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Datos clave de una zona' FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 93, 'Listado y mapa' FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 93);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 146, 'Totales por categoría' FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 146);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 170, 'Tabla y gráfico' FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 170);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 213, 'Fuentes y enlaces' FROM content_video WHERE cvi_slug = 'llevar-los-resultados-a-un-informe' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 213);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Traer los municipios' FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 79, 'Contar por municipio' FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 79);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 118, 'Comparar con una razón' FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 118);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 177, 'Publicar y ordenar' FROM content_video WHERE cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 177);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Presentación' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 55, 'Armar la planilla' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 55);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 146, 'Subir los datos' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 146);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 202, 'Ubicar en el mapa' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 202);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 229, 'Categorías y marcadores' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 229);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 328, 'Sumar alumnos' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 328);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 365, 'Metadatos y publicación' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 365);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 403, 'Compartir y consultar' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 403);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 501, 'Cierre' FROM content_video WHERE cvi_slug = 'un-mapa-de-lugares-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 501);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Presentación' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 24, 'Lo que vamos a lograr' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 24);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 44, 'La planilla' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 44);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 127, 'Subir la información' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 127);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 164, 'Ubicar por códigos' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 164);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 240, 'Qué mide el mapa' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 240);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 269, 'Intervalos y colores' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 269);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 314, 'Metadatos y publicación' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 314);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 351, 'Qué se ve al abrir y cómo se comparte' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 351);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 374, 'Así se consulta' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 374);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 405, 'Cierre' FROM content_video WHERE cvi_slug = 'un-mapa-por-departamento-paso-a-paso' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 405);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Presentación' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 51, 'Punto de partida' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 51);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 63, 'Ampliar la planilla' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 63);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 85, 'Indicadores complementarios' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 85);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 111, 'El nivel provincial' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 111);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 154, 'Metadatos' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 154);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 195, 'Una serie de dos ediciones' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 195);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 271, 'Así queda el mapa' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 271);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 295, 'Indicador externo' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 295);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 319, 'Cierre' FROM content_video WHERE cvi_slug = 'mejorando-el-mapa-departamental' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 319);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Presentación' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 37, 'Privado' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 37);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 81, 'Con enlace' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 81);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 117, 'Público' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 117);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 153, 'Indexado' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 153);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 219, 'Cierre' FROM content_video WHERE cvi_slug = 'niveles-de-visibilidad' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 219);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'La planilla' FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 51, 'Cargar los datos' FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 51);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 71, 'Georreferenciar segmentos' FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 71);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 109, 'Identificar y colorear' FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 109);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 129, 'Publicar y leer' FROM content_video WHERE cvi_slug = 'flujos-en-el-mapa' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 129);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 0, 'Los dos conjuntos' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 0);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 45, 'Llevar las escuelas al panel' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 45);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 81, 'Rastrear la más cercana' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 81);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 128, 'Definir los tramos' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 128);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 156, 'Dibujar los trayectos' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 156);
INSERT INTO content_video_chapter (cvc_video_id, cvc_second, cvc_caption) SELECT cvi_id, 181, 'Publicar y leer' FROM content_video WHERE cvi_slug = 'a-que-distancia-esta-la-biblioteca' AND NOT EXISTS (SELECT 1 FROM content_video_chapter WHERE cvc_video_id = cvi_id AND cvc_second = 181);

-- Video largo de cada corto
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'salud-en-san-juan' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'salud-en-san-juan-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'cordoba-en-1869-y-en-2022' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'cordoba-en-1869-y-en-2022-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'mapeo-colaborativo-del-transporte' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'mapeo-colaborativo-del-transporte-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'una-provincia-que-envejece' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'una-provincia-que-envejece-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'poblaciones-en-tu-asistente' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'poblaciones-en-tu-asistente-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'conocer-el-mapa' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'conocer-el-mapa-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'donde-hay-mas-gente-por-centro-de-salud-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'un-mapa-de-lugares-paso-a-paso' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'un-mapa-de-lugares-paso-a-paso-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'un-mapa-por-departamento-paso-a-paso' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'un-mapa-por-departamento-paso-a-paso-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'mejorando-el-mapa-departamental' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'mejorando-el-mapa-departamental-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'flujos-en-el-mapa' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'flujos-en-el-mapa-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;
UPDATE content_video AS short_video JOIN content_video AS long_video ON long_video.cvi_slug = 'a-que-distancia-esta-la-biblioteca' SET short_video.cvi_long_video_id = long_video.cvi_id WHERE short_video.cvi_slug = 'a-que-distancia-esta-la-biblioteca-en-un-minuto' AND short_video.cvi_long_video_id IS NULL;

UPDATE version SET ver_value = ver_value + 1 WHERE ver_name = 'CONTENT_EDIT';

UPDATE version SET ver_value = '163' WHERE ver_name = 'DB';

-- ============ 164 - content_etapa3.sql
-- Etapa 3 (láminas y lo visto). Se ejecuta una vez, después de content_etapa2.sql.
SET NAMES utf8mb4;

ALTER TABLE content_slide_day
	ADD COLUMN csd_round int(11) NOT NULL DEFAULT 1 COMMENT 'Vuelta del sorteo: todas las cartografías salen una vez antes de repetir' AFTER csd_is_fixed,
	ADD KEY csd_round_idx (csd_round);
UPDATE version SET ver_value = '164' WHERE ver_name = 'DB';

-- ============ 165 - content_etapa4_tablas.sql
-- Etapa 4 (videografías): tablas de definiciones y guiones. Se ejecuta una vez, después de content_etapa3.sql.
SET NAMES utf8mb4;

-- Definiciones de las videografías: hoy, los JSON de sintesis_audiovisuales/definiciones. Requiere 02_content.sql.
-- Las claves (vXX_key) son las de esos archivos: el compositor las usa y no cambian al editar los textos.

CREATE TABLE content_videography_topic (
	vto_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del tema de videografía',
	vto_key varchar(40) NOT NULL COMMENT 'Clave: poblacion, hogares, vivienda, retrato. Es parte de la dirección',
	vto_caption varchar(60) NOT NULL COMMENT 'Nombre que se muestra',
	vto_icon varchar(40) NOT NULL COMMENT 'Ícono',
	vto_metric_group_id int(11) NULL COMMENT 'Tema del sitio (temática del catálogo). Nulo en la presentación (retrato)',
	vto_is_presentation tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: es la presentación del lugar; 0: es un tema',
	vto_order int(11) NOT NULL COMMENT 'Orden en que se ofrecen',
	vto_is_enabled tinyint(1) NOT NULL DEFAULT 1 COMMENT '1: habilitado; 0: deshabilitado',
	PRIMARY KEY (vto_id),
	UNIQUE KEY vto_key_unique (vto_key),
	CONSTRAINT fk_content_videography_topic_topic FOREIGN KEY (vto_metric_group_id) REFERENCES metric_group (lgr_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cómo se nombra cada nivel de lugar en los textos y con quién se compara (delimitaciones.json).
CREATE TABLE content_place_level_videography (
	vpl_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la forma de nombrar',
	vpl_key varchar(40) NOT NULL COMMENT 'Clave con que la refieren las definiciones',
	vpl_place_level_id int(11) NOT NULL COMMENT 'Nivel de lugar',
	vpl_exception_clipping_region_item_id int(11) NULL COMMENT 'Lugar que contiene a los exceptuados (partidos, comunas). Nulo: regla general del nivel',
	vpl_gender char(1) NOT NULL COMMENT 'Género gramatical del nombre. f: femenino; m: masculino',
	vpl_label varchar(60) NOT NULL COMMENT 'Rótulo en pantalla: Municipio',
	vpl_voice_place varchar(60) NOT NULL COMMENT 'Cómo se nombra en la voz: el municipio',
	vpl_voice_of_place varchar(60) NOT NULL COMMENT 'Con la preposición «de»: del municipio',
	vpl_voice_in_place varchar(60) NOT NULL COMMENT 'Con la preposición «en»: en el municipio',
	vpl_voice_peers varchar(60) NOT NULL COMMENT 'Nombre de sus pares: municipios',
	vpl_peers_place_level_id int(11) NULL COMMENT 'Nivel dentro del cual se compara con sus pares. Nulo: todo el país',
	vpl_references varchar(255) NOT NULL COMMENT 'JSON: claves de los niveles de referencia, en orden',
	vpl_parts_place_level_id int(11) NULL COMMENT 'Nivel en que se desagrega',
	PRIMARY KEY (vpl_id),
	UNIQUE KEY vpl_level_exception_unique (vpl_place_level_id, vpl_exception_clipping_region_item_id),
	CONSTRAINT fk_content_place_level_videography_level FOREIGN KEY (vpl_place_level_id) REFERENCES content_place_level (cpl_id),
	CONSTRAINT fk_content_place_level_videography_peers FOREIGN KEY (vpl_peers_place_level_id) REFERENCES content_place_level (cpl_id),
	CONSTRAINT fk_content_place_level_videography_parts FOREIGN KEY (vpl_parts_place_level_id) REFERENCES content_place_level (cpl_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_place_level_videography_topic (
	vpt_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la relación',
	vpt_place_level_videography_id int(11) NOT NULL COMMENT 'Nivel de lugar, con su forma de nombrar',
	vpt_videography_topic_id int(11) NOT NULL COMMENT 'Tema de videografía que se ofrece en ese nivel',
	vpt_order int(11) NOT NULL COMMENT 'Orden de los temas del nivel',
	PRIMARY KEY (vpt_id),
	UNIQUE KEY vpt_place_level_topic_unique (vpt_place_level_videography_id, vpt_videography_topic_id),
	CONSTRAINT fk_content_place_level_videography_topic_level FOREIGN KEY (vpt_place_level_videography_id) REFERENCES content_place_level_videography (vpl_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_place_level_videography_topic_topic FOREIGN KEY (vpt_videography_topic_id) REFERENCES content_videography_topic (vto_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Cómo se dice y se dibuja un indicador. De dónde sale su valor lo define content_measure: acá no se repite.
CREATE TABLE content_videography_indicator (
	vin_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del indicador de videografía',
	vin_key varchar(40) NOT NULL COMMENT 'Clave con que lo refieren las definiciones',
	vin_measure_category_id int(11) NOT NULL COMMENT 'Categoría de medida de la que sale el valor',
	vin_videography_topic_id int(11) NULL COMMENT 'Tema de videografía',
	vin_caption varchar(120) NOT NULL COMMENT 'Nombre que se muestra',
	vin_short_caption varchar(60) NULL COMMENT 'Nombre breve',
	vin_unit varchar(60) NOT NULL COMMENT 'Unidad que se escribe',
	vin_icon varchar(40) NOT NULL COMMENT 'Ícono',
	vin_figure varchar(20) NULL COMMENT 'Silueta que se repite en los gráficos. persona; casa',
	vin_minimum_change decimal(6,2) NULL COMMENT 'Puntos por debajo de los cuales no se presenta como cambio',
	vin_highlight varchar(10) NULL COMMENT 'Extremo que se puede nombrar. altos: los valores altos; bajos: los bajos',
	vin_is_sensitive tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: no se ubica en posiciones entre lugares; 0: se puede ubicar',
	vin_voice_unit varchar(60) NULL COMMENT 'Unidad tal como se dice',
	vin_voice_singular varchar(160) NULL COMMENT 'Frase en singular',
	vin_voice_plural varchar(160) NULL COMMENT 'Frase en plural',
	vin_voice_subject varchar(200) NULL COMMENT 'Sujeto de la frase',
	PRIMARY KEY (vin_id),
	UNIQUE KEY vin_key_unique (vin_key),
	CONSTRAINT fk_content_videography_indicator_category FOREIGN KEY (vin_measure_category_id) REFERENCES content_measure_category (cmc_id),
	CONSTRAINT fk_content_videography_indicator_topic FOREIGN KEY (vin_videography_topic_id) REFERENCES content_videography_topic (vto_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Una estrategia es código (Estrategias.php): se listan y se editan sus frases, no se dan de alta desde «studio».
CREATE TABLE content_videography_strategy (
	vst_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la estrategia',
	vst_key varchar(40) NOT NULL COMMENT 'Clave con que la refiere el código',
	vst_description varchar(500) NOT NULL COMMENT 'Qué hace la estrategia',
	vst_need varchar(40) NOT NULL COMMENT 'Necesidad que resuelve un recurso visual',
	PRIMARY KEY (vst_id),
	UNIQUE KEY vst_key_unique (vst_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Ficha: una estrategia aplicada a un indicador (fichas.json).
CREATE TABLE content_videography_strategy_card (
	vca_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la ficha',
	vca_key varchar(60) NOT NULL COMMENT 'Clave con que la refieren las plantillas',
	vca_videography_strategy_id int(11) NOT NULL COMMENT 'Estrategia que aplica',
	vca_videography_indicator_id int(11) NULL COMMENT 'Indicador al que se aplica',
	vca_options text NULL COMMENT 'JSON: los demás campos de la ficha, que lee su estrategia',
	PRIMARY KEY (vca_id),
	UNIQUE KEY vca_key_unique (vca_key),
	CONSTRAINT fk_content_videography_strategy_card_strategy FOREIGN KEY (vca_videography_strategy_id) REFERENCES content_videography_strategy (vst_id),
	CONSTRAINT fk_content_videography_strategy_card_indicator FOREIGN KEY (vca_videography_indicator_id) REFERENCES content_videography_indicator (vin_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_videography_topic_template (
	vte_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la plantilla',
	vte_key varchar(60) NOT NULL COMMENT 'Clave de la plantilla',
	vte_videography_topic_id int(11) NOT NULL COMMENT 'Tema de videografía',
	vte_caption varchar(120) NOT NULL COMMENT 'Nombre de la plantilla',
	vte_icons varchar(255) NOT NULL COMMENT 'JSON: íconos de la portada',
	vte_requires text NULL COMMENT 'JSON: fichas o datos sin los que no se ofrece',
	vte_is_enabled tinyint(1) NOT NULL DEFAULT 1 COMMENT '1: habilitada; 0: deshabilitada',
	PRIMARY KEY (vte_id),
	UNIQUE KEY vte_key_unique (vte_key),
	CONSTRAINT fk_content_videography_topic_template_topic FOREIGN KEY (vte_videography_topic_id) REFERENCES content_videography_topic (vto_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_videography_topic_template_step (
	vts_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del paso',
	vts_videography_topic_template_id int(11) NOT NULL COMMENT 'Plantilla',
	vts_order int(11) NOT NULL COMMENT 'Orden del paso',
	vts_cards varchar(500) NOT NULL COMMENT 'JSON: clave de una ficha, o varias alternativas entre las que se elige',
	PRIMARY KEY (vts_id),
	UNIQUE KEY vts_template_order_unique (vts_videography_topic_template_id, vts_order),
	CONSTRAINT fk_content_videography_topic_template_step_template FOREIGN KEY (vts_videography_topic_template_id) REFERENCES content_videography_topic_template (vte_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Todas las redacciones, en un solo lugar, para poder leerlas y corregirlas juntas.
-- El dueño es uno solo: la estrategia (con su caso), la ficha, la plantilla o, si los tres son nulos, el cierre general.
CREATE TABLE content_videography_text (
	vtx_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del texto',
	vtx_videography_strategy_id int(11) NULL COMMENT 'Estrategia dueña del texto. El dueño es uno solo',
	vtx_videography_strategy_card_id int(11) NULL COMMENT 'Ficha dueña del texto',
	vtx_videography_topic_template_id int(11) NULL COMMENT 'Plantilla dueña del texto. Sin estrategia, ficha ni plantilla: cierre general',
	vtx_purpose varchar(20) NOT NULL COMMENT 'Para qué se usa. frase; titulo; volanta; apertura; cierre',
	vtx_case varchar(40) NULL COMMENT 'Caso de la estrategia: duplico, sube, estable',
	vtx_text varchar(500) NOT NULL COMMENT 'Texto, con llaves para lo que sale de los datos: {sujeto}, {desde}',
	vtx_order int(11) NOT NULL DEFAULT 0 COMMENT 'Orden entre alternativas',
	vtx_status char(1) NOT NULL DEFAULT 'A' COMMENT 'Revisión. A: aprobado, el único que se usa; P: propuesto',
	PRIMARY KEY (vtx_id),
	KEY vtx_strategy_idx (vtx_videography_strategy_id, vtx_case),
	KEY vtx_card_idx (vtx_videography_strategy_card_id),
	KEY vtx_template_idx (vtx_videography_topic_template_id),
	CONSTRAINT fk_content_videography_text_strategy FOREIGN KEY (vtx_videography_strategy_id) REFERENCES content_videography_strategy (vst_id),
	CONSTRAINT fk_content_videography_text_card FOREIGN KEY (vtx_videography_strategy_card_id) REFERENCES content_videography_strategy_card (vca_id) ON DELETE CASCADE,
	CONSTRAINT fk_content_videography_text_template FOREIGN KEY (vtx_videography_topic_template_id) REFERENCES content_videography_topic_template (vte_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

CREATE TABLE content_videography_resource (
	vre_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del recurso visual',
	vre_need varchar(40) NOT NULL COMMENT 'Necesidad que resuelve',
	vre_key varchar(40) NOT NULL COMMENT 'Clave del recurso',
	vre_block varchar(40) NOT NULL COMMENT 'Bloque del reproductor que lo dibuja',
	vre_weight int(11) NOT NULL DEFAULT 1 COMMENT 'Peso en el sorteo. 0: no se elige en videografías nuevas',
	vre_requires text NULL COMMENT 'JSON: datos sin los que no se ofrece',
	vre_description varchar(255) NOT NULL COMMENT 'Descripción',
	PRIMARY KEY (vre_id),
	UNIQUE KEY vre_need_key_unique (vre_need, vre_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Opciones de estilo que se sortean: color de fondo, trazo de los títulos, paleta, portada y música.
CREATE TABLE content_videography_style (
	vsl_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la opción de estilo',
	vsl_kind varchar(20) NOT NULL COMMENT 'Qué se sortea. color: color de fondo; titulos: trazo de los títulos; paleta: paleta; portada: portada; musica: música',
	vsl_key varchar(60) NOT NULL COMMENT 'Clave de la opción',
	vsl_file varchar(100) NULL COMMENT 'Archivo de música, relativo a MediaPath',
	vsl_credit varchar(255) NULL COMMENT 'Crédito. Obligatorio si la licencia lo exige',
	vsl_is_enabled tinyint(1) NOT NULL DEFAULT 1 COMMENT '1: participa del sorteo; 0: deshabilitada',
	PRIMARY KEY (vsl_id),
	UNIQUE KEY vsl_kind_key_unique (vsl_kind, vsl_key)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- El guion guardado conserva las elecciones de cada videografía: es un dato, no una caché. Se respalda.
CREATE TABLE content_place_videography (
	vsc_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la videografía guardada',
	vsc_place_id int(11) NOT NULL COMMENT 'Lugar',
	vsc_videography_topic_id int(11) NOT NULL COMMENT 'Tema de videografía',
	vsc_script mediumblob NOT NULL COMMENT 'Guion en JSON, comprimido con gzip',
	vsc_cover text NOT NULL COMMENT 'JSON con lo necesario para dibujar la portada sin leer el guion',
	vsc_choices text NOT NULL COMMENT 'JSON de las elecciones: plantilla, escenas, frases, gráficos, estilo',
	vsc_hash char(40) NOT NULL COMMENT 'Huella del guion, sin el campo definiciones. Va en la dirección que pide el navegador',
	vsc_data_date date NOT NULL COMMENT 'Fecha de los datos usados',
	vsc_update datetime NOT NULL COMMENT 'Fecha y hora de la última composición',
	PRIMARY KEY (vsc_id),
	UNIQUE KEY vsc_place_topic_unique (vsc_place_id, vsc_videography_topic_id),
	CONSTRAINT fk_content_place_videography_place FOREIGN KEY (vsc_place_id) REFERENCES content_place (cpc_id),
	CONSTRAINT fk_content_place_videography_topic FOREIGN KEY (vsc_videography_topic_id) REFERENCES content_videography_topic (vto_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

UPDATE version SET ver_value = '165' WHERE ver_name = 'DB';

-- ============ 166 - content_etapa4.sql
-- Etapa 4: videografías. Requiere content_etapa4_tablas.sql.
-- Después se ejecuta content_etapa4_medidas.sql.

ALTER TABLE content_measure_category_source
	ADD cms_value_label_id int(11) NULL COMMENT 'Conteos: solo los elementos con este valor de la variable. Nulo: todos';

ALTER TABLE content_place_level_videography
	ADD vpl_title_format varchar(120) NULL COMMENT 'Cómo se nombra en el título, con {nombre}. Nulo: el nombre solo',
	ADD vpl_uses_article tinyint(1) NOT NULL DEFAULT 0 COMMENT '1: el nombre pide artículo dentro de una oración',
	ADD vpl_parts_voice varchar(255) NULL COMMENT 'JSON: plural y género con que se nombran las partes';

ALTER TABLE content_videography_indicator
	ADD vin_options text NULL COMMENT 'JSON: título alternativo, base mínima, series excluidas y uso auxiliar';

-- Lo que las videografías dibujan de un lugar y no figura en su ficha: contornos, vecinos, puntos, clima y edades.
CREATE TABLE content_place_videography_data (
	cvd_id int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del registro',
	cvd_place_id int(11) NOT NULL COMMENT 'Lugar',
	cvd_data mediumblob NOT NULL COMMENT 'JSON comprimido con gzip',
	PRIMARY KEY (cvd_id),
	UNIQUE KEY cvd_place_unique (cvd_place_id),
	CONSTRAINT fk_content_place_videography_data_place FOREIGN KEY (cvd_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- Un indicador sin fuente publicada (por ejemplo, por sexo) se conserva en las definiciones y sus fichas no se usan.
ALTER TABLE content_videography_indicator MODIFY vin_measure_category_id int(11) NULL COMMENT 'Categoría de medida de la que sale el valor. Nulo: sin fuente';

-- Al quitar un lugar se quitan sus videografías guardadas.
ALTER TABLE content_place_videography DROP FOREIGN KEY fk_content_place_videography_place;
ALTER TABLE content_place_videography ADD CONSTRAINT fk_content_place_videography_place
	FOREIGN KEY (vsc_place_id) REFERENCES content_place (cpc_id) ON DELETE CASCADE;
UPDATE version SET ver_value = '166' WHERE ver_name = 'DB';

-- ============ 167 - content_etapa4_medidas.sql
-- Medidas que usan las videografías. Se ejecuta después de content_datos_iniciales.sql; puede repetirse.
-- Generado por herramientas/armar_medidas_videografias.py.
SET NAMES utf8mb4;

-- Población de 55 años y más
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 12301, 'mayores_55', 'Población de 55 años y más', 'personas', 'P', lgr_id, NULL, 20 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'mayores_55' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 13201, 21901, 45001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 45001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 11101, 19601, 39301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 11001, 19501, 38101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 38101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 563901, 596801, 1000801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 13201, 21901, 45101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13201 AND mvl_id = 21901 AND mvv_id = 45101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 11101, 19601, 39401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11101 AND mvl_id = 19601 AND mvv_id = 39401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 11001, 19501, 38301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 11001 AND mvl_id = 19501 AND mvv_id = 38301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 563901, 596801, 1000901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_55' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1000901);

-- Población de 65 años y más
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 12301, 'mayores_65', 'Población de 65 años y más', 'personas', 'P', lgr_id, NULL, 21 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'mayores_65' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 563901, 596801, 1076501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'mayores_65' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563901 AND mvl_id = 596801 AND mvv_id = 1076501);

-- Hogares de parejas con hijos
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494601, 'parejas_con_hijos', 'Hogares de parejas con hijos', 'hogares', 'P', lgr_id, NULL, 22 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'parejas_con_hijos' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1086701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_con_hijos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1086001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_con_hijos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_con_hijos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_con_hijos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078501);

-- Hogares de parejas solas
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494601, 'parejas_solas', 'Hogares de parejas solas', 'hogares', 'P', lgr_id, NULL, 23 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'parejas_solas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1086601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1085901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1085901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'parejas_solas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078401);

-- Hogares monoparentales
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494601, 'monoparentales', 'Hogares monoparentales', 'hogares', 'P', lgr_id, NULL, 24 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'monoparentales' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1086801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'monoparentales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1086101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'monoparentales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'monoparentales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'monoparentales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078601);

-- Otros tipos de hogar
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494601, 'otros_hogares', 'Otros tipos de hogar', 'hogares', 'P', lgr_id, NULL, 25 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'otros_hogares' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1086901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1086201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1087001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1086301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582401, 620501, 1087101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582301, 620401, 1086401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582201, 620301, 1085701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582001, 619701, 1078901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'otros_hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078901);

-- Hogares con jefatura femenina
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6501, 'jefatura_femenina', 'Hogares con jefatura femenina', 'hogares', 'P', lgr_id, NULL, 26 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'jefatura_femenina' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 12301, 20801, 41001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jefatura_femenina' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12301 AND mvl_id = 20801 AND mvv_id = 41001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 10101, 18501, 34301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jefatura_femenina' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10101 AND mvl_id = 18501 AND mvv_id = 34301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3601, 11901, 23701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jefatura_femenina' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3601 AND mvl_id = 11901 AND mvv_id = 23701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 561201, 595701, 996201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jefatura_femenina' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561201 AND mvl_id = 595701 AND mvv_id = 996201);

-- Hogares de cinco o más personas
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 494701, 'cinco_o_mas', 'Hogares de cinco o más personas', 'hogares', 'P', lgr_id, NULL, 27 FROM metric_group WHERE lgr_slug = 'poblacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'cinco_o_mas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582701, 620801, 1088801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cinco_o_mas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582701 AND mvl_id = 620801 AND mvv_id = 1088801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582601, 620701, 1088301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cinco_o_mas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582601 AND mvl_id = 620701 AND mvv_id = 1088301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582501, 620601, 1087801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cinco_o_mas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582501 AND mvl_id = 620601 AND mvv_id = 1087801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 582101, 619801, 1079501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cinco_o_mas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582101 AND mvl_id = 619801 AND mvv_id = 1079501);

-- Hogares con gas de red
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6201, 'gas', 'Hogares con gas de red', 'hogares', 'P', lgr_id, NULL, 28 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'gas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 9401, 17801, 33001, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'gas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 9401 AND mvl_id = 17801 AND mvv_id = 33001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3301, 11601, 23101, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'gas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3301 AND mvl_id = 11601 AND mvv_id = 23101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 560601, 595401, 995501, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'gas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 560601 AND mvl_id = 595401 AND mvv_id = 995501);

-- Hogares con hacinamiento
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6801, 'hacinamiento', 'Hogares con hacinamiento', 'hogares', 'P', lgr_id, NULL, 29 FROM metric_group WHERE lgr_slug = 'habitat';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'hacinamiento' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 12201, 20701, 1096201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hacinamiento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12201 AND mvl_id = 20701 AND mvv_id = 1096201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 12101, 20601, 1083601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hacinamiento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12101 AND mvl_id = 20601 AND mvv_id = 1083601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3901, 12201, 1083501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hacinamiento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3901 AND mvl_id = 12201 AND mvv_id = 1083501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 560701, 596001, 1077801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hacinamiento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 560701 AND mvl_id = 596001 AND mvv_id = 1077801);

-- Hogares con computadora
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6601, 'computadora', 'Hogares con computadora', 'hogares', 'P', lgr_id, NULL, 30 FROM metric_group WHERE lgr_slug = 'habitat';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'computadora' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 9701, 18101, 33501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'computadora' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 9701 AND mvl_id = 18101 AND mvv_id = 33501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3701, 12001, 24101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'computadora' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3701 AND mvl_id = 12001 AND mvv_id = 24101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 561001, 595801, 996601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'computadora' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 561001 AND mvl_id = 595801 AND mvv_id = 996601);

-- Hogares con alumbrado público
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137101, 'alumbrado', 'Hogares con alumbrado público', 'hogares', 'P', lgr_id, NULL, 31 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'alumbrado' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 153401, 188701, 287201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'alumbrado' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 153401 AND mvl_id = 188701 AND mvv_id = 287201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 150901, 184701, 274801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'alumbrado' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 150901 AND mvl_id = 184701 AND mvv_id = 274801);

-- Hogares con cuadra pavimentada
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137401, 'pavimento', 'Hogares con cuadra pavimentada', 'hogares', 'P', lgr_id, NULL, 32 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'pavimento' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 153701, 189001, 287501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'pavimento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 153701 AND mvl_id = 189001 AND mvv_id = 287501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151201, 185001, 275201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'pavimento' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151201 AND mvl_id = 185001 AND mvv_id = 275201);

-- Hogares con transporte público cercano
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137201, 'transporte', 'Hogares con transporte público cercano', 'hogares', 'P', lgr_id, NULL, 33 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'transporte' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 153501, 188801, 287301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'transporte' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 153501 AND mvl_id = 188801 AND mvv_id = 287301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151001, 184801, 275001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'transporte' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151001 AND mvl_id = 184801 AND mvv_id = 275001);

-- Hogares con recolección de residuos
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137301, 'residuos', 'Hogares con recolección de residuos', 'hogares', 'P', lgr_id, NULL, 34 FROM metric_group WHERE lgr_slug = 'servicios';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'residuos' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 153601, 188901, 287401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'residuos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 153601 AND mvl_id = 188901 AND mvv_id = 287401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151101, 184901, 275101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'residuos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151101 AND mvl_id = 184901 AND mvv_id = 275101);

-- Población de 18 años y más con universitario completo
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 8701, 'universitaria', 'Población de 18 años y más con universitario completo', 'personas', 'P', lgr_id, NULL, 35 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'universitaria' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 13101, 21801, 44601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'universitaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 13101 AND mvl_id = 21801 AND mvv_id = 44601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 10701, 19201, 36501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'universitaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10701 AND mvl_id = 19201 AND mvv_id = 36501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 5801, 14101, 27401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'universitaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 5801 AND mvl_id = 14101 AND mvv_id = 27401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 563801, 596501, 998701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'universitaria' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 563801 AND mvl_id = 596501 AND mvv_id = 998701);

-- Asistencia escolar de 4 y 5 años
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 8601, 'asistencia_inicial', 'Asistencia escolar de 4 y 5 años', 'personas', 'P', lgr_id, NULL, 36 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'asistencia_inicial' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 12801, 21501, 1082201, 1, 0, 1, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'asistencia_inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12801 AND mvl_id = 21501 AND mvv_id = 1082201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 10401, 18901, 1082101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'asistencia_inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10401 AND mvl_id = 18901 AND mvv_id = 1082101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 5701, 14001, 1082001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'asistencia_inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 5701 AND mvl_id = 14001 AND mvv_id = 1082001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 559801, 596401, 1077001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'asistencia_inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 559801 AND mvl_id = 596401 AND mvv_id = 1077001);

-- Asistencia escolar de 13 a 17 años
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 8601, 'adolescentes', 'Asistencia escolar de 13 a 17 años', 'personas', 'P', lgr_id, NULL, 37 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'adolescentes' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 12801, 21501, 42901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'adolescentes' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 12801 AND mvl_id = 21501 AND mvv_id = 42901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 10401, 18901, 35401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'adolescentes' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 10401 AND mvl_id = 18901 AND mvv_id = 35401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 5701, 14001, 26801, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'adolescentes' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 5701 AND mvl_id = 14001 AND mvv_id = 26801);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 559801, 596401, 998201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'adolescentes' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 559801 AND mvl_id = 596401 AND mvv_id = 998201);

-- Población ocupada
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328801, 'empleo', 'Población ocupada', 'personas', 'P', lgr_id, NULL, 38 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'empleo' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 573901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'empleo' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 573901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'empleo' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1074901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'empleo' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1074901);

-- Población económicamente activa
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328601, 'actividad', 'Población económicamente activa', 'personas', 'P', lgr_id, NULL, 39 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'actividad' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 366901, 395201, 575301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'actividad' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 366901 AND mvl_id = 395201 AND mvv_id = 575301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367601, 395701, 577601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'actividad' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367601 AND mvl_id = 395701 AND mvv_id = 577601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 568801, 619101, 1074201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'actividad' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 568801 AND mvl_id = 619101 AND mvv_id = 1074201);

-- Desocupación
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328701, 'desocupacion', 'Desocupación', 'personas activas', 'P', lgr_id, NULL, 40 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'desocupacion' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367001, 395101, 574601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367001 AND mvl_id = 395101 AND mvv_id = 574601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367501, 395601, 576901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367501 AND mvl_id = 395601 AND mvv_id = 576901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 568901, 619301, 1075501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 568901 AND mvl_id = 619301 AND mvv_id = 1075501);

-- Población desocupada
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328601, 'desocupados', 'Población desocupada', 'personas', 'P', lgr_id, NULL, 41 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'desocupados' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 366901, 395201, 575301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 366901 AND mvl_id = 395201 AND mvv_id = 575301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367601, 395701, 577601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367601 AND mvl_id = 395701 AND mvv_id = 577601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 568801, 619101, 1074201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 568801 AND mvl_id = 619101 AND mvv_id = 1074201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 573901, -1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 573901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576201, -1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1074901, -1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'desocupados' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1074901);

-- Población inactiva
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328601, 'inactivos', 'Población inactiva', 'personas', 'P', lgr_id, NULL, 42 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'inactivos' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 366901, 395201, 575301, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inactivos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 366901 AND mvl_id = 395201 AND mvv_id = 575301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367601, 395701, 577601, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inactivos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367601 AND mvl_id = 395701 AND mvv_id = 577601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 568801, 619101, 1074201, 1, 1, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inactivos' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 568801 AND mvl_id = 619101 AND mvv_id = 1074201);

-- Ocupados por edad
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 328801, 'ocupados_por_edad', 'Ocupados por edad', 'personas ocupadas', 'P', lgr_id, NULL, 43 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '18 a 29', 0, NULL, NULL FROM content_measure WHERE cme_key = 'ocupados_por_edad' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '18 a 29');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '30 a 49', 1, NULL, NULL FROM content_measure WHERE cme_key = 'ocupados_por_edad' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '30 a 49');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '50 a 64', 2, NULL, NULL FROM content_measure WHERE cme_key = 'ocupados_por_edad' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '50 a 64');
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '65 y más', 3, NULL, NULL FROM content_measure WHERE cme_key = 'ocupados_por_edad' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '65 y más');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 574101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 574101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1075101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '18 a 29' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1075101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 574201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '30 a 49' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 574201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '30 a 49' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1075201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '30 a 49' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1075201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 574301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '50 a 64' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 574301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '50 a 64' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1075301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '50 a 64' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1075301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367101, 395001, 574401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '65 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367101 AND mvl_id = 395001 AND mvv_id = 574401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 367401, 395501, 576701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '65 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 367401 AND mvl_id = 395501 AND mvv_id = 576701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 569301, 619201, 1075401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'ocupados_por_edad' AND cmc_caption = '65 y más' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 569301 AND mvl_id = 619201 AND mvv_id = 1075401);

-- Personas de 65 años y más con jubilación o pensión
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137601, 'jubilacion', 'Personas de 65 años y más con jubilación o pensión', 'personas', 'P', lgr_id, NULL, 44 FROM metric_group WHERE lgr_slug = 'trabajo';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'jubilacion' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151401, 185201, 275601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jubilacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151401 AND mvl_id = 185201 AND mvv_id = 275601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 579901, 617601, 1072601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'jubilacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 579901 AND mvl_id = 617601 AND mvv_id = 1072601);

-- Población con cobertura pública exclusiva
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137701, 'solo_publica', 'Población con cobertura pública exclusiva', 'personas', 'P', lgr_id, NULL, 45 FROM metric_group WHERE lgr_slug = 'salud';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'solo_publica' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151501, 185301, 276201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solo_publica' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151501 AND mvl_id = 185301 AND mvv_id = 276201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 579801, 617301, 1071501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'solo_publica' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 579801 AND mvl_id = 617301 AND mvv_id = 1071501);

-- Población con programas estatales de salud
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 137701, 'planes_estatales', 'Población con programas estatales de salud', 'personas', 'P', lgr_id, NULL, 46 FROM metric_group WHERE lgr_slug = 'salud';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'planes_estatales' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 151501, 185301, 276101, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'planes_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 151501 AND mvl_id = 185301 AND mvv_id = 276101);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 579801, 617301, 1071401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'planes_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 579801 AND mvl_id = 617301 AND mvv_id = 1071401);

-- Escuelas secundarias
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 5501, 'secundarias', 'Escuelas secundarias', 'escuelas', 'C', lgr_id, NULL, 47 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'secundarias' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 2601, 10901, 21501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 2601 AND mvl_id = 10901 AND mvv_id = 21501);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 144701, 178501, 268401, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 144701 AND mvl_id = 178501 AND mvv_id = 268401);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 551201, 585801, 969601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 551201 AND mvl_id = 585801 AND mvv_id = 969601);

-- Establecimientos de nivel inicial
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 5001, 'inicial', 'Establecimientos de nivel inicial', 'establecimientos', 'C', lgr_id, NULL, 48 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'inicial' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 2101, 10401, 20001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 2101 AND mvl_id = 10401 AND mvv_id = 20001);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 145001, 178801, 269301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 145001 AND mvl_id = 178801 AND mvv_id = 269301);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 551301, 586101, 970201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'inicial' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 551301 AND mvl_id = 586101 AND mvv_id = 970201);

-- Establecimientos de nivel superior
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 5101, 'superior', 'Establecimientos de nivel superior', 'establecimientos', 'C', lgr_id, NULL, 49 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'superior' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 145101, 178901, 269601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'superior' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 145101 AND mvl_id = 178901 AND mvv_id = 269601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 550901, 587201, 971701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'superior' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 550901 AND mvl_id = 587201 AND mvv_id = 971701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 2201, 10501, 20601, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'superior' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 2201 AND mvl_id = 10501 AND mvv_id = 20601);

-- Escuelas primarias estatales
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 3801, 'primarias_estatales', 'Escuelas primarias estatales', 'escuelas', 'C', lgr_id, NULL, 50 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'primarias_estatales' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 1101, 9401, 17901, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 17901 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 1101 AND mvl_id = 9401 AND mvv_id = 17901) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 17901 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 144301, 178101, 267201, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 267201 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 144301 AND mvl_id = 178101 AND mvv_id = 267201) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 267201 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 550401, 585301, 968601, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 968601 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'primarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 550401 AND mvl_id = 585301 AND mvv_id = 968601) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 968601 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;

-- Escuelas secundarias estatales
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 5501, 'secundarias_estatales', 'Escuelas secundarias estatales', 'escuelas', 'C', lgr_id, NULL, 51 FROM metric_group WHERE lgr_slug = 'educacion';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'secundarias_estatales' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 2601, 10901, 21501, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 21501 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 2601 AND mvl_id = 10901 AND mvv_id = 21501) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 21501 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 144701, 178501, 268401, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 268401 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 144701 AND mvl_id = 178501 AND mvv_id = 268401) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 268401 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 551201, 585801, 969601, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 969601 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'secundarias_estatales' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 551201 AND mvl_id = 585801 AND mvv_id = 969601) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 969601 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;

-- Establecimientos de salud con internación
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6001, 'salud_internacion', 'Establecimientos de salud con internación', 'establecimientos', 'C', lgr_id, NULL, 52 FROM metric_group WHERE lgr_slug = 'salud';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'salud_internacion' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3101, 11401, 22701, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_internacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3101 AND mvl_id = 11401 AND mvv_id = 22701);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 361401, 387301, 547901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_internacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 361401 AND mvl_id = 387301 AND mvv_id = 547901);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 823501, 736701, 1280001, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_internacion' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 823501 AND mvl_id = 736701 AND mvv_id = 1280001);

-- Centros de salud públicos
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 6101, 'salud_publica', 'Centros de salud públicos', 'centros', 'C', lgr_id, NULL, 53 FROM metric_group WHERE lgr_slug = 'salud';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'salud_publica' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 3201, 11501, 22801, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 22801 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_publica' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 3201 AND mvl_id = 11501 AND mvv_id = 22801) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 22801 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 361501, 387401, 548301, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 548301 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_publica' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 361501 AND mvl_id = 387401 AND mvv_id = 548301) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 548301 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 823301, 736801, 1280401, 1, 0, 0, 'C', (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 1280401 AND vvl_caption IN ('Estatal', 'Público')) FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'salud_publica' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 823301 AND mvl_id = 736801 AND mvv_id = 1280401) AND (SELECT MIN(vvl_id) FROM variable_value_label WHERE vvl_variable_id = 1280401 AND vvl_caption IN ('Estatal', 'Público')) IS NOT NULL;

-- Farmacias
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 5801, 'farmacias', 'Farmacias', 'farmacias', 'C', lgr_id, NULL, 54 FROM metric_group WHERE lgr_slug = 'salud';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'farmacias' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 2901, 11201, 22201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'farmacias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 2901 AND mvl_id = 11201 AND mvv_id = 22201);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 361601, 386801, 547301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'farmacias' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 361601 AND mvl_id = 386801 AND mvv_id = 547301);

-- Bibliotecas
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 7201, 'bibliotecas', 'Bibliotecas', 'bibliotecas', 'C', lgr_id, NULL, 55 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'bibliotecas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 365101, 393501, 563201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'bibliotecas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 365101 AND mvl_id = 393501 AND mvv_id = 563201);

-- Salas de teatro
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 7501, 'teatros', 'Salas de teatro', 'salas', 'C', lgr_id, NULL, 56 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'teatros' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 365001, 393401, 562901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'teatros' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 365001 AND mvl_id = 393401 AND mvv_id = 562901);

-- Salas de cine
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 7301, 'cines', 'Salas de cine', 'salas', 'C', lgr_id, NULL, 57 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'cines' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 362501, 377501, 534201, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'cines' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 362501 AND mvl_id = 377501 AND mvv_id = 534201);

-- Organizaciones sociales culturales
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 7701, 'organizaciones', 'Organizaciones sociales culturales', 'organizaciones', 'C', lgr_id, NULL, 58 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'organizaciones' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 364801, 393301, 563301, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'organizaciones' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 364801 AND mvl_id = 393301 AND mvv_id = 563301);

-- Fiestas populares y festivales
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 8001, 'fiestas', 'Fiestas populares y festivales', 'fiestas', 'C', lgr_id, NULL, 59 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'fiestas' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 362101, 378301, 534901, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'fiestas' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 362101 AND mvl_id = 378301 AND mvv_id = 534901);

-- Establecimientos deportivos
INSERT IGNORE INTO content_measure (cme_metric_id, cme_key, cme_caption, cme_unit, cme_kind, cme_metric_group_id, cme_chart, cme_order) SELECT 372801, 'deportes', 'Establecimientos deportivos', 'establecimientos', 'C', lgr_id, NULL, 60 FROM metric_group WHERE lgr_slug = 'cultura';
INSERT INTO content_measure_category (cmc_measure_id, cmc_caption, cmc_order, cmc_table_caption, cmc_search_caption) SELECT cme_id, '', 0, NULL, NULL FROM content_measure WHERE cme_key = 'deportes' AND NOT EXISTS (SELECT 1 FROM content_measure_category WHERE cmc_measure_id = cme_id AND cmc_caption = '');
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status, cms_value_label_id) SELECT cmc_id, 420901, 452001, 727501, 1, 0, 0, 'C', NULL FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'deportes' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 420901 AND mvl_id = 452001 AND mvv_id = 727501);
UPDATE version SET ver_value = '167' WHERE ver_name = 'DB';

-- ============ 170 - content_etapa4_imagenes.sql
-- Miniaturas de las cartografías. La completa «content_novedades_wp.sql», que genera «migrar_wordpress.py».
-- Se ejecuta una sola vez, antes de publicar el código que la consulta.

CREATE TABLE content_work_image (
	cwi_work_id int(11) NOT NULL COMMENT 'Cartografía publicada',
	cwi_path varchar(255) NOT NULL COMMENT 'Archivo en la carpeta de medios: works/...',
	PRIMARY KEY (cwi_work_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
UPDATE version SET ver_value = '170' WHERE ver_name = 'DB';

-- ============ 171 - content_novedades_wp.sql
SET NAMES utf8mb4;
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('T', 'Privacidad', 'privacidad', NULL, '<p>Las presentes declaraciones están destinadas a informar a los usuarios acerca del tratamiento de datos personales llevado adelante por Poblaciones, con el objeto de que libre y voluntariamente determinen la entrega o no de sus datos personales cuando les sean requeridos o, que se puedan obtener a partir de la utilización de alguno de los servicios disponibles en Poblaciones.</p>
<p>Poblaciones considera que cualquier tipo de información relativa a un usuario es información de carácter personal, y por consiguiente vela en todo momento por la privacidad y confidencialidad de la misma. La confidencialidad de la información relativa a los usuarios implicará su mantenimiento en archivos y/o bancos o bases de datos seguros, de modo tal que el acceso por parte de terceros que no se encuentren autorizados a tal efecto, se encuentre restringido.</p>
<p>Para preguntas sobre esta Política o cualquier circunstancia relativa al tratamiento de información de carácter personal, los usuarios podrán contactarse a través de correo electrónico a: contacto@poblaciones.org.</p>
<h3>1. Voluntariedad en la entrega de datos</h3>
<p> La presente Política está destinada a informar a los usuarios acerca del tratamiento de datos personales llevado adelante por Poblaciones, con el objeto de que libre y voluntariamente determinen la entrega o no de sus datos personales cuando les sean requeridos o que se puedan obtener a partir de la utilización de alguno de los servicios disponibles en “https://www.poblaciones.org”.</p>
<p>Por regla general, cuando para utilizar un servicio o acceder a cierto contenido se solicite algún dato personal, la entrega del mismo no es obligatoria, con excepción de aquellos casos donde específicamente se indicara que es un dato requerido para la prestación del servicio o el acceso al contenido.</p>
<h3>2. Autorización de uso de la información personal</h3>
<p>El usuario que facilitara sus datos personales, autoriza expresamente a Poblaciones para el uso de los datos aportados con los fines aquí expuestos. Implica ello además la aceptación de todos los términos contenidos en esta Política, y en los Términos y Condiciones Generales.</p>
<h3>3. Recolección y uso de Información</h3>
<p>La finalidad de la recolección y tratamiento de datos de carácter personal es la prestación, gestión, administración, personalización, actualización y mejora de los de los servicios y contenidos puestos a disposición de los usuarios por parte de Poblaciones.</p>
<h3>4. Intransferibilidad de los datos</h3>
<p>Todos los datos personales recolectados de los usuarios, son de uso exclusivamente interno. Toda vez que se recabe información personal como parte de la relación directa con un usuario, en respeto a la privacidad y confidencialidad de los usuarios, Poblaciones no cederá ni transferirá esa información personal a ningún tercero que no sea parte de Poblaciones.</p>
<p>Únicamente se compartirá con terceros la información personal de los usuarios, en los siguientes casos:</p>
<p>• Cuando exista obligación legal de hacerlo.</p>
<p>•    Cuando exista una orden emanada de un Tribunal de Justicia competente.</p>
<h3>5. Comunicaciones del Sitio</h3>
<p>Ocasionalmente los datos podrán ser utilizados para el envío de comunicaciones a los usuarios, en lo referente a los productos y servicios brindados por Poblaciones.</p>
<h3>6. Acceso a la información por parte de las personas vinculadas a los datos registrados</h3>
<p>El usuario podrá ejercitar los derechos de acceso, rectificación o cancelación de datos y oposición, que más adelante se mencionarán.</p>
<p>El ejercicio de dichos derechos podrá ser efectivizado por cada usuario mediante comunicación dirigida a Poblaciones, según la información de contacto aquí brindada.</p>
<p>Efectuado el ingreso de los datos por los usuarios, Poblaciones, procederá a la rectificación, supresión o actualización de los datos personales del afectado, cuando ello fuere procedente.</p>
<p>La supresión de algún/nos datos no procederá cuando pudiese causar perjuicios a derechos o intereses legítimos de terceros, o cuando existiera una obligación legal de conservar los datos.</p>
<p><strong>El derecho a exigir la rectificación de los datos:</strong></p>
<p>En principio, el derecho a exigir la rectificación puede ser ejercido ante la falsedad, inexactitud, imprecisión o carácter erróneo que tengan los datos. Su reconocimiento implica el de la preservación de la veracidad de la información, condición que hace a la calidad de la misma.</p>
<p><strong>El derecho a requerir la actualización de los datos:</strong></p>
<p>La actualización estriba en preservar la vigencia del dato, esto es, la correspondencia de la fracción de información que representa con el ámbito temporal en que es proporcionado</p>
<p><strong>Los derechos a la adición y disociación:</strong></p>
<p>Los usuarios podrán requerir que se adicionen informaciones a los datos registrados, cuando se consideren incompletos de modo tal que no reflejen las realidades que representan.</p>
<p>En similar sentido, también podrán exigir la disociación de datos cuyas calidades o características sólo permitan su tratamiento sin posibilidad de establecer asociaciones o vinculaciones con los titulares de los datos.</p>
<p><strong>Los derechos a la supresión y sometimiento a la confidencialidad:</strong></p>
<p>La "supresión" de un dato implica su eliminación definitiva del archivo o registro, esto es su completa desaparición, sin que puedan quedar constancias de su anterior registración.</p>
<h3>7. Métodos de seguridad apropiados</h3>
<p>Poblaciones adopta todas las medidas de seguridad lógica y física exigidas por las reglamentaciones, y las que resultan de la adecuada prudencia y diligencia en la protección de los usuarios que han depositado su confianza en Poblaciones, para proteger la información personal reunida contra el acceso no autorizado, alteración o destrucción. Poblaciones evalúa y mejora sus sistemas de seguridad toda vez que sea necesario.</p>
<h3>8. Cambios a esta Política</h3>
<p>En caso de modificación de esta Política, se publicarán los cambios en esta sección. Poblaciones se reserva el derecho a modificar esta Política en cualquier momento, a cuyo efecto los usuarios deberán tomar conocimiento de la misma en forma regular.</p>
<h3>9. Cierre de una cuenta</h3>
<p>En el caso que un usuario que decida cerrar su cuenta de Poblaciones, nuestra Política de Privacidad continuará vigente respecto ese usuario. Toda su información personal será eliminada de los sistemas de Poblaciones.</p>
<p>Última actualización: marzo de 2019.</p>', NULL, 'P', '2019-01-29', NULL, '2019-01-29 18:34:25');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('T', 'Guías de uso', 'guias-de-uso', NULL, '<p>
Para conocer mejor Poblaciones, puede consultar las siguentes guías de uso en formato PDF:</p>
<h4>Guía para la consulta de información</h4>
<p><a href="https://poblaciones.org/guias/guia-para-la-consulta-de-informacion.pdf">Descargar</a></p>
<h4>Guía para la creación de mapas</h4>
<p><a href="https://poblaciones.org/guias/guia-para-la-creacion-de-mapas.pdf">Descargar</a></p>
<p>Nuestros tutoriales, videos explicativos y webinars están disponibles en el canal de Youtube:</p>
<p><a href="https://youtube.com/c/poblaciones/playlists">https://youtube.com/c/poblaciones</a></p>
<h3>Tutoriales sobre publicar información</h3>
<ul>
<li><strong>Cómo crear una cartografía</strong></li>
</ul>
<ul>
<li><strong>Cómo cargar datos georreferenciados</strong></li>
</ul>
<ul>
<li><strong>Cómo definir indicadores</strong></li>
</ul>', 'pages/wp_2e1c81a05f4b.jpg', 'P', '2017-08-02', NULL, '2017-08-02 11:37:36');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('T', 'Términos y condiciones', 'terminos', NULL, '<p>En forma previa a la utilización de cualquier servicio o contenido ofrecido en Poblaciones, debe leerse completa y atentamente este documento.</p>
<p>Los presentes Términos de uso (en adelante Términos) constituyen las normas y reglas dispuestas por Poblaciones, relativas a todos los servicios existentes actualmente o que resulten incluidos en el futuro dentro del sitio poblaciones.org (el Sitio). Dichos servicios si bien pueden ser gratuitos, no son de libre utilización, sino que están sujetos a un conjunto de pautas que regulan su uso.</p>
<p>El aprovechamiento que un individuo haga de los servicios incluidos en el Sitio, sólo se considerará lícito y autorizado cuando lo sea en cumplimiento de las obligaciones impuestas, con los límites y alcances aquí delineados, así como los que surjan de las diferentes normativas legales de orden nacional e internacional cuya aplicación corresponda.</p>
<p>Poblaciones, a través de los servicios brindados en el Sitio, procurará, en la medida de lo posible, establecer un trato cordial y razonable con sus usuarios, notificando, siempre que esté a su alcance, de las decisiones que sean adoptadas y de los fundamentos de los mismas. El presente documento tiene por objeto fijar los límites con que pueden encontrarse dichos esfuerzos, y en consecuencia las expectativas mínimas que los usuarios deben hacerse al aceptar el uso del Sitio.</p>
<p>Asimismo, la normal administración del Sitio requiere del seguimiento de sus contenidos y de la actualización de su plataforma, procesos que conllevan de por sí la necesidad periódica de la introducción de cambios. Estos cambios pueden afectar: los Términos de uso, la estética y diagramación del sitio, la presentación de sus contenidos o comprometer incluso la oferta de algunos de los servicios provistos.</p>
<p>En consecuencia, Poblaciones podrá en cualquier momento y sin necesidad de previo aviso introducir cambios, tanto en sus contenidos como en los Términos de uso. Tales modificaciones serán operativas a partir de su publicación en el Sitio. Los usuarios deberán mantenerse actualizados en cuanto a los términos aquí incluidos ingresando en forma periódica al apartado de términos y condiciones del Sitio.
<h3>1. La aceptación por parte de los Usuarios</h3></p>
<p>Cuando un usuario acceda al Sitio y utilice cualquiera de los servicios disponibles hará presumir el conocimiento del presente texto y que ha manifestado su plena aceptación con respecto a todas y cada una de las disposiciones que lo integran.</p>
<p>El usuario que no acepte, se halle en desacuerdo, o incurriere en incumplimiento de las disposiciones fijadas por Poblaciones en estos Términos, no contará con autorización para el uso de los servicios y contenidos que existen en el Sitio.
<h3>2. Capacidad legal de los usuarios</h3></p>
<p>Solo podrán acceder y utilizar los servicios y/o contenidos de Poblaciones quienes a tenor de la legislación vigente en su lugar de residencia puedan válidamente emitir su consentimiento para la celebración de contratos. Quienes no posean tal capacidad para acceder u obligarse válidamente a los términos y condiciones aquí establecidos, deberán obtener autorización previa de sus representantes legales, quienes serán considerados responsables de todos los actos realizados por las personas a su cargo.</p>
<p>Cuando se trate de falta de capacidad por minoría de edad, la responsabilidad en la determinación de los servicios y contenidos a los que acceden los menores de edad corresponde a los mayores a cuyo cargo se encuentren.
<h3>3. Registración de los Usuarios</h3></p>
<p>Para valerse de los servicios prestados en Poblaciones, basta la sola aceptación de estos Términos. Sin embargo, para la utilización de algunos servicios o el acceso a ciertos contenidos, podrá establecerse como requisito, el previo registro del usuario. Dicho registro tendrá por finalidad establecer la identidad e información de contacto del usuario.</p>
<p>Toda vez que para la registración de un usuario le sea requerida información, la misma deberá ser fidedigna, y poseerá el carácter de declaración jurada. Cuando la información suministrada no atienda a las circunstancias reales de quien la brinda, se considerará tal usuario habrá incumplido estos Términos, siendo responsable por todos los perjuicios que derivaren para Poblaciones o terceros como consecuencia de tal falta de veracidad o exactitud.</p>
<p>El usuario dispondrá, una vez registrado, de una cuenta personal dentro del Sitio. La identificación del usuario para lograr el acceso a dicha cuenta podrá asegurarse por medio de una contraseña y/o asociando la misma con proveedores externos de autenticación. El uso de proveedores externos puede suponer condiciones de uso específicas de estos proveedores, los cuales los usuarios deberán conocer y consentir.</p>
<p>Los servicios sujetos a registración han sido concebidos para el uso personal del usuario requirente, por tanto la cuenta concedida a un usuario por Poblaciones sólo podrá ser usada por éste, estando prohibida su utilización por otra persona.</p>
<p>El usuario registrado asumirá la obligación de guarda y custodia de sus datos de acceso, debiendo informar inmediatamente a Poblaciones cuando los mismos hubieren perdido su estado de confidencialidad, y/o cuando sean objeto de uso por un tercero.</p>
<p>Será también responsabilidad de cada usuario mantener actualizada su información personal asentada en el registro conforme resulte necesario, debiendo comunicar a Poblaciones toda vez que se produzcan cambios en relación a la misma.</p>
<p>Poblaciones podrá rechazar cualquier solicitud de registración o, cancelar una registración previamente aceptada, sin que tal decisión deba ser justificada, y sin que ello genere derecho alguno en beneficio del Usuario.</p>
<p>Poblaciones utilizará la información suministrada por el usuario en las funciones explicitadas en el Sitio y en estos Términos; y en todo momento velará por el razonable resguardo a la intimidad y confidencialidad de las comunicaciones del usuario, pero atento que Poblaciones hace uso de sistemas tecnológicos que bajo ciertas condiciones pueden resultar falibles, se pone en conocimiento de los usuarios que Poblaciones no garantiza la inviolabilidad de sus sistemas, motivo por el cual los usuarios deberán tomar en consideración esta circunstancia al momento de decidir su registración.
<h3>4. Notificaciones y comunicaciones</h3></p>
<p>A los fines que los usuarios puedan tomar contacto con Poblaciones, se considerarán válidas las comunicaciones dirigidas a: contacto@poblaciones.org.</p>
<p>Las notificaciones y comunicaciones cursadas por Poblaciones a la casilla de correo electrónico que surja como dirección de correo del usuario o remitente se considerarán eficaces y plenamente válidas. Asimismo, se considerarán eficaces las comunicaciones que consistan en avisos y mensajes insertos en el sitio, o que se envíen durante la prestación de un servicio, que tengan por finalidad informar a los usuarios sobre determinada circunstancia.
<h3>5. Libre acceso a los Servicios</h3></p>
<p>Más allá de la obligación de cumplimiento de todas y cada una de estos Términos, todos los servicios y contenidos ofrecidos en el Sitio son libremente accesibles por parte de los usuarios. La libre accesibilidad incluye la gratuidad de los servicios, que no estarán sujetos al pago de ningún arancel o retribución hacia Poblaciones.</p>
<p>Tal gratuidad no es de aplicación sobre los servicios de terceros brindados a través del sitio que podrán no ser gratuitos, y en igual sentido aquellos servicios y/o contenidos, actuales o futuros sobre los que Poblaciones decida establecer un canon para su utilización por parte de los usuarios.
<h3>6. De los servicios y contenidos en particular</h3></p>
<p>Poblaciones es un sitio de Internet que permite a investigadores compartir su producción académica. El objetivo de Poblaciones es facilitar la colaboración académica, permitiendo el libre acceso, basado en las iniciativas del acceso abierto, a resultados y avances de investigación académica.
<h4>6.1. Del Contenido</h4></p>
<p>El principal servicio que Poblaciones pone a disposición de los usuarios es la posibilidad de acceder y poner a disposición información social georreferencida de la Argentina por medio del Sitio en forma de archivos, textos o enlaces. Conforme lo establecido en el punto 3 de estos Términos, para obtener acceso a la visualización y lectura de los materiales sólo basta la aceptación de los mismos; sin embargo la creación y exhibición en el Sitio de información, al igual que el acceso a ciertas funcionalidades, solo estará reservada a los usuarios registrados.</p>
<p>Quienes se registren en Poblaciones podrán publicar sus materiales libremente, para ello Poblaciones pone a disposición de los usuarios registrados una herramienta para caga y georreferenciación de sus contenidos, junto con los medios necesarios para su almacenamiento y exhibición dentro del Sitio.</p>
<p>La creación y administración de Contenido por parte de los usuarios registrados podrá darse en forma de Cartografías. Cada usuario podrá crear y administrar una o varias Cartografías (Contenidos), cuyas principales características se describen a continuación.</p>
<p>Una Cartografía se compone de uno o varios <i>datasets</i> y de metadatos (un título, las fuentes utilizadas, los autores, el tipo de licencia de publicación) que describen dicha información. Cada <i>dataset </i>consiste en un conjunto de datos que representa a un listado de lugares o zonas geográficas con atributos (ej. listados de escuelas, departamentos administrativos, radios censales). </p>
<p>De la creación y mantenimiento de los Contenidos de usuario pueden ocuparse uno o varios usuarios registrados del Sitio por medio de sus respectivas cuentas personales, siendo el usuario que crea el Contenido el responsable de esta delegación de facultades.
<h4>6.2. Disposiciones comunes</h4></p>
<p>Conforme se detalla en el punto 7; todo usuario será exclusivo responsable por los contenidos, textos y trabajos que suministre al Sitio.</p>
<p>Los servicios detallados en 6.1 es al solo efecto enunciativo y no taxativo. Poblaciones podrá agregar, modificar, suprimir total o parcialmente los servicios y contenidos, sin que para ello se requiera conformidad o notificación previa de ningún tipo. Salvo estipulación en contrario, todo nuevo contenido o ampliación de los existentes se regirá por estos Términos.
<h3>7. Responsabilidades, dirección y control sobre los servicios</h3></p>
<h4>7.1. Facultades reservadas</h4>
<p>Poblaciones se reserva todas las facultades de control y dirección del Sitio, en particular de los servicios, contenidos y comunicaciones habidos dentro del mismo. Podrá, en consecuencia, introducir todos los cambios y modificaciones que estime convenientes a su solo criterio, podrá agregar, alterar, sustituir o suprimir cualquiera de los servicios o contenidos en todo momento.</p>
<p>Estas modificaciones podrán realizarse por una variedad de causas, siendo una de las principales la adecuación de contenidos para su exhibición en listados ad-hoc realizados por el Sitio (resultados de búsquedas, ránkings o sugerencias) y la adaptación de la visualización a la variedad de soportes tecnológicos que Poblaciones considere conveniente realizar (ej. dispositivos móviles).</p>
<p>En especial Poblaciones se reserva la facultad de controlar, editar, o suprimir, cualquier Contenido creado por un usuario. Dicha facultad reposa en las facultades de dirección que posee Poblaciones en cuanto titular del Sitio, y su ejercicio no estará supeditado a justificación o causa alguna, quedando en todos los casos dicho ejercicio reservado a la discreción y voluntad de Poblaciones.</p>
<p>Sin perjuicio de ello y al solo efecto de servir de guía orientativa para los usuarios, Poblaciones podrá establecer una serie de recomendaciones sobre los contenidos aceptados y aquellos que no lo fueren en relación a los perfiles, eventos e instituciones del Sitio. Esta guía está desplegada en el punto 8 y siguientes de estos Términos.
<h4>7.2. Responsabilidades en relación a los servicios prestados</h4></p>
<p>Cada usuario será exclusivo responsable por las manifestaciones que vierta o las acciones que lleve adelante dentro del marco del sitio. Sin embargo cuando Poblaciones reciba a través de su mecanismo de recepción de denuncias, la manifestación de una persona, que hubiere sufrido en forma injustificada un menoscabo en cualquiera de sus derechos, tomará las medidas necesarias para evitar la continuación de la situación perjudicial, y podrá poner en conocimiento de las autoridades competentes los acontecimientos del caso.</p>
<p>Sin perjuicio de estas facultades reservadas, Poblaciones en respeto de la privacidad y confidencialidad de las comunicaciones de los usuarios, no ejercerá un control de legalidad directo sobre las manifestaciones y/o acciones llevadas adelante por los usuarios. Consecuentemente no será responsable por el uso contrario a derecho que, de los contenidos y servicios, hagan los usuarios, ni garantiza que los datos proporcionados por estos, relativos a su identidad sean veraces y fidedignos.</p>
<p>Poblaciones es una plataforma concebida para facilitar la difusión de resultados y avances de investigación y la colaboración científica. La utilización del Sitio realizada por un usuario, que implique un desmedro o la lisa y llana violación de derechos de terceros, por ejemplo, los relativos a la propiedad intelectual, hará plenamente responsable a ese usuario por los daños que tal conducta causare a los terceros y/o a Poblaciones.</p>
<p>Poblaciones o sus integrantes, no serán responsables en modo alguno por el contenido de las manifestaciones, opiniones, comentarios, e información volcada en sus contenidos en cualquier forma.</p>
<p>Poblaciones no puede garantizar que los Contenidos de libre acceso de los usuarios no sean indexados y/o mostrados por buscadores u otras aplicaciones de relevamiento de contenidos. Aun cuando el usuario seleccione la opción de no estar indexado en buscadores, puede que estos no respeten los resguardos puestos por el Sitio para que esto ocurra y lo hagan de cualquier modo.
<h3>8. Utilización de los servicios y contenidos brindados</h3></p>
<p>Los usuarios deberán utilizar los servicios, y acceder a los contenidos del sitio de conformidad con las disposiciones establecidas en estos Términos; con el ordenamiento jurídico al que se encuentren sometidos en razón del lugar, de las personas, o de la materia de la cual se trate, considerado en su conjunto; y según las pautas de conducta impuestas por la moral, las buenas costumbres y el debido respeto a los derechos de terceros.
<h4>8.1. Uso prohibido de los servicios o contenidos</h4></p>
<p>Cualquier uso de los servicios que tenga por objeto, lesionar los derechos de terceros, contravenir el orden jurídico o constituya una práctica ofensiva al pudor público, se reputará como uso prohibido de los servicios o contenidos, en tanto transgrede los fines para los que fue puesto a disposición de los usuarios.</p>
<p>Se considerará como uso prohibido, entre otros, la exhibición de Contenidos, trabajos o textos, así como la indicación de vínculos a páginas web, que:</p>
<p>1. Resulten ofensivos para los derechos personalísimos de los individuos, con especial referencia al derecho al honor, a la dignidad, a la intimidad, a no ser objeto de tratos discriminatorios, a la salud, a la imagen, y a la libre expresión de las ideas; con absoluta independencia del cuerpo legal donde tales derechos adquieran reconocimiento.</p>
<p>2. Infrinjan los derechos autor o de propiedad intelectual de terceros.</p>
<p>3. Posea contenido inapropiado para el área de incumbencia del Sitio, es decir, de la actividad académica y de investigación y de la difusión abierta de sus resultados.</p>
<p>4. Tenga por objeto vulnerar la seguridad, y/o normal funcionamiento de los sistemas informáticos de Poblaciones o de terceros.</p>
<p>5. Induzca, instigue o promueva acciones delictivas, ilícitas, disfuncionales o moralmente reprochables.</p>
<p>6. Incorporen alguna forma de publicidad o fin comercial sin previa autorización de Poblaciones.</p>
<p>7. Tenga por objeto recolectar información de terceros con el objeto de remitirles publicidad o propaganda de cualquier tipo o especie, sin que esta fuera expresamente solicitada.</p>
<p>8. Contenido que fomente o promulgue el odio o la discriminación en función de la raza, el origen étnico, la nacionalidad, la religión, el sexo, la orientación sexual o de cualquier otro tipo.
<h4>8.2. Medidas de control</h4></p>
<p>Sin perjuicio de las acciones legales que puedan Poblaciones o terceros iniciar, cuando el uso de los servicios llevado adelante por parte de un usuario pueda ser reputado por Poblaciones como uso prohibido, Poblaciones tomará las medidas que considere convenientes según su exclusivo criterio, pudiendo suspender o impedir el acceso a los servicios o contenidos a aquellos usuarios incursos en el uso prohibido de los mismos, y sin que para ello deba mediar comunicación previa alguna.
<h3>9. Aspectos relacionados con la Propiedad Intelectual</h3></p>
<h4>9.1. Contenido de terceros</h4>
<p>En uso de los servicios ofrecidos en el Sitio, el usuario puede tener acceso a contenidos provistos por otros usuarios o terceros. Poblaciones realiza sus mejores esfuerzos para controlar el material que le es suministrado, sin embargo, el usuario acepta que eventualmente podrá ser expuesto a contenido de terceros que sea falso, ofensivo, indecente o de otra manera inaceptable. Bajo ninguna circunstancia podrá responsabilizar a Poblaciones por tal circunstancia.
<h4>9.2. Material titularidad de Poblaciones</h4></p>
<p>Todo el material existente en el sitio, que no corresponda a un usuario u otro tercero, constituye propiedad exclusiva de Poblaciones. A título meramente enunciativo, se entenderán incluidos las imágenes, fotografías, diseños, gráficos, sonidos, videos, marcas, nombres, títulos, designaciones, signos distintivos, y todo otro material accesible a través del sitio.</p>
<p>Poblaciones se reserva todos los derechos sobre el mencionado material, no cede ni transfiere a favor del usuario ningún derecho sobre su propiedad intelectual o la de terceros. En consecuencia, su reproducción, distribución, y/o modificación deberá ser expresamente autorizada por parte de Poblaciones, so pena de considerarse una actividad ilícita violatoria de los derechos de propiedad intelectual de Poblaciones.</p>
<p>Los usuarios del sitio sólo contarán con autorización para la utilización del material propiedad de Poblaciones, cuando las finalidades de tal utilización sean aquellas específicamente previstas por Poblaciones.
<h3>10. Operatividad del sitio</h3></p>
<p>Correspondientemente con el carácter gratuito de los servicios brindados, Poblaciones no garantiza la plena operatividad del sitio y el acceso a los servicios y contenidos del mismo. En ningún caso Poblaciones responderá por la operatividad, eficacia y seguridad de los servicios y contenidos puestos a disposición de los usuarios.</p>
<p>Si bien Poblaciones procura por medio de diversas estrategias (ej. realización de backups, monitoreo de rendimiento de su infraestructura, actualización de software, etc.) conservar la integridad e indemnidad de los trabajos, archivos, imágenes y/o textos suministrados por los usuarios, aun así pueden presentarse situaciones que no permitan que esto se lleve a cabo, no pudiéndose en consecuencia garantizar en todos los casos tal conservación e integridad.
<h3>11. Finalización del Servicio</h3></p>
<p>Poblaciones podrá a su sola discreción suspender temporalmente o desactivar definitivamente la cuenta de un usuario, procediéndose en tal caso a la eliminación de toda la información relacionada con la cuenta. Poblaciones intentará, dentro de sus posibilidades, notificar e informar los motivos de tales decisiones, si bien la notificación previa no será un requisito para la ejecución de tales acciones.</p>
<p>Última actualización: marzo de 2019.</p>', NULL, 'P', '2017-08-07', NULL, '2017-08-07 05:12:28');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('T', 'Institucional', 'institucional', NULL, '<h3>Presentación</h3>
<p><strong>Poblaciones</strong><strong> </strong>es una plataforma abierta de datos espaciales de la Argentina desarrollada por el Observatorio de la Deuda Social Argentina (ODSA) de la Universidad Católica Argentina (UCA) y el Consejo Nacional de Investigaciones Científicas y Técnicas (CONICET). Este desarrollo se lleva a cabo a través de la labor creativa de los equipos de investigación de ambas instituciones y de la colaboración de investigadores externos.</p>
<h3>Actualidad</h3>
<p>Desde febrero de 2019, Poblaciones es objeto de un Convenio Específico de Investigación y Desarrollo CONICET-UCA (RESOL-2019-794-APN-DIR#CONICET y DI-2021-149-APN-GVT#CONICET), por medio del cual ambas instituciones han tomado el compromiso de avanzar en la tarea de construir, dar difusión y dotar de contenido a esta plataforma de datos espaciales de población.</p>
<p>Buscamos seguir creciendo con la colaboración de múltiples actores y múltiples perspectivas. Creemos que la evaluación crítica y la diversidad de miradas son necesarias para la construcción de conocimiento útil y transformador. En consecuencia, invitamos a las instituciones académicas que lo crean pertinente y a usuarios de la información interesados a tomar contacto con el equipo de trabajo para establecer formas de trabajo, colaboración y articulación para la producción y mejora de la plataforma.</p>
<p>
<h3>Responsables de proyecto</h3>
<ul>
<li>Pablo De Grande (IGEHCS-UNCPBA, CONICET)</li>
<li>Agustín Salvia (UBA-CONICET)</li>
<li>Juan Ignacio Bonfiglio (ODSA, UCA)</li>
<li>Gimena del Rio Riande (IIBICRIT/HD LAB, CONICET-USAL)</li>
</ul>
<h3>Integrantes</h3>
<ul>
<li>Andrea Gutiérrez (UBA-IIGEO/PTT, CONICET)</li>
<li>Gonzalo Rodríguez (CEUR, CONICET)</li>
<li>Josefina Pedicino (IGEHCS-UNCPBA, CONICET)</li>
<li>Cecilia Tinoboras (ODSA, UCA)</li>
</ul>
<h3>Colaboradores</h3>
<ul>
<li>Miranda Correa (ODSA, UCA)</li>
</ul>
<h3>Consejo académico</h3>
<ul>
<li>Laura Calvelo (UBA-DNP)</li>
<li>Eduardo Chávez Molina (IIGG, UBA)</li>
<li>Mercedes Di Virgilio (IIGG, UBA)</li>
<li>Leandro M. González (UNC-CONICET)</li>
<li>Fernando Longhi (ISES, CONICET-UNT)</li>
<li>Hernán Manzelli (CENEP, CONICET)</li>
</ul>
<h4>Licencia</h4>
<p>
<img src="/media/pages/wp_feef95b70a3c.png" alt="">
El código fuente está disponible en <a href="https://github.com/poblaciones">https://github.com/poblaciones</a> bajo licencia <a href="https://www.gnu.org/licenses/gpl-3.0.html">GNU General Public License v3.0</a>.
</p>
<p>
<img src="/media/pages/wp_bcc7996655d5.png" alt="">
Los datos disponibles en el sitio se exponen bajo una licencia Creative Commos. Para ver una copia de esta licencia, visite <a href="https://creativecommons.org/licenses/by/4.0/deed.es">https://creativecommons.org/licenses/by/4.0/deed.es</a>.
</p>', 'pages/wp_b3909f7d4dda.jpg', 'P', '2017-08-07', NULL, '2017-08-07 07:24:37');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('T', 'Objetivos', 'objetivos', NULL, '<h3>Poblaciones</h3>
<p><b>Poblaciones </b>es una plataforma abierta de datos espaciales de la Argentina, que posibilita la consulta, visualización y carga de información georreferenciada.</p>
<p>Se trata de una iniciativa conjunta del Observatorio de la Deuda Social Argentina (ODSA) de la Universidad Católica Argentina (UCA) y el Consejo Nacional de Investigaciones Científicas y Técnicas (CONICET) con el objetivo de facilitar la publicación y la libre circulación de información pública y de resultados de investigación social de carácter espacial.  </p>
<p>Para este fin, pone a disposición de equipos de investigación, dependencias estatales y personas individuales la plataforma para publicar, consultar y descargar información georreferenciada.</p>
<h3>Objetivos</h3>
<p><b>Poblaciones </b>tiene como objetivos:</p>
<ul>
<li>Hacer accesible información pública para mejorar compresión de las temáticas sociales en la Argentina.</li>
<li>Fomentar la ciencia abierta, proveyendo una plataforma donde volcar la producción cartográfica de los diversos grupos de investigadores que trabajan en el país en temáticas sociales georreferenciales.</li>
<li>Facilitar la colaboración entre investigadores, dando mayor visibilidad a la producción existente y fomentando la reutilización de fuentes primarias ya disponibles.</li>
<li>Mediar entre las prácticas y productos de los organismos estatales de producción de información estadística y cartográfica y los usuarios de dicha información, generando conocimiento acerca de los requerimientos, demandas y dificultades que estos últimos manifiesten a partir de su interacción con la información disponible.</li>
<li>Constituir una fuente confiable y documentada de información social, dando un tratamiento apropiado a las referencias institucionales, de autoría, metodología y licencias de uso de cada obra puesta a disposición.</li>
<li>Permitir a investigadores y agentes de gobierno (nacional, provincial, municipal) acceder de manera segmentada y ágil a información crítica para la toma de decisiones en política pública y aspectos relevante de la administración.</li>
</ul>', 'pages/wp_1956c705277d.jpg', 'P', '2017-08-07', NULL, '2017-08-07 12:02:00');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Censo Nacional de Población, Hogares y Viviendas (2010)', 'censo-2010', NULL, '<p>Se presentan los datos publicados por INDEC del Censo Nacional de Población, Hogares y Viviendas del año 2010.</p>
<p>Los mismos están accesibles a nivel de radios, departamento y provincia, organizados como indicadores de hogares y de población del Censo de población del año 2010 de la Argentina.  </p>
<p>La información puede segmentarse por criterios político/administrativos -Municipio, Departamento, Ciudad, Barrio- y descargarse en diversos formatos para su análisis (CSV, SAV).</p>
<p><a href="https://mapa.poblaciones.org/map/3701">VER MAPA</a></p>', 'pages/wp_85d4c878a974.jpg', 'P', '2019-01-29', 3701, '2019-01-29 18:34:25');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/01/29/censo-2010', '/content/novedades/censo-2010');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mapa Educativo (2018)', 'mapa-educativo-2018', NULL, '<p>La cartografía publica el listado de establecimientos educativos de nivel inicial, primario, secundario y superior de la Argentina. </p>
<p>Se basa para ello en la información publicada por el Ministerio de Educación, Cultura, Ciencia y Tecnología en el Mapa Nacional Educativo.</p>
<p><a href="https://mapa.poblaciones.org/map/3801">VER MAPA</a></p>', 'pages/wp_fa840b063f90.png', 'P', '2019-06-10', 3801, '2019-06-10 11:22:21');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/10/mapa-educativo-2018', '/content/novedades/mapa-educativo-2018');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Resultados de elecciones presidenciales 2015', 'elecciones-presidenciales-2015', NULL, '<p>Resultados de las elecciones para presidente y vicepresidente del año 2015 en la Argentina. La información se presenta por departamento y radio censal para la totalidad del país.</p>
<p>El cálculo para cada radio se realizó combinando los resultados electorales por circuito electoral con la cartografía oficial de circuitos electorales.</p>
<p>De este modo, la información fue proyectada a nivel de radio censal por medio de una estimación de votos a partir del peso poblacional de cada radio en sus correspondientes circuitos. </p>
<p>Para las zonas donde no se encontró disponible cartografía oficial de circuitos, se utilizó la georreferenciación de centros de votación para determinar la pertenencia de los radios a cada circuitos.</p>
<p>La cartografía exhibe resultados indicado los niveles de adhesión para cada candidato en la primera y segunda vuelta.</p>
<p><a href="https://mapa.poblaciones.org/map/6701">VER MAPA</a> </p>', 'pages/wp_2bcbb26df840.png', 'P', '2019-06-10', 6701, '2019-06-10 12:17:42');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/10/elecciones-presidenciales-2015', '/content/novedades/elecciones-presidenciales-2015');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Asentamientos informales, 2018', 'asentamientos-informales-2018', NULL, '<p>La cartografía publica el listado de Barrios Populares en Argentina, donde se incluyen asentamientos y villas de todo el país.</p>
<p>Estos datos han sido relevados por la<a href="https://www.argentina.gob.ar/jefatura"> Jefatura de Gabinete de Ministros de la Presidencia de la Nación</a>, desde el año 2016 en coordinación con organizaciones sociales nucleadas en <a href="http://ctepargentina.org/">CTEP</a>, CCC y <a href="http://www.barriosdepie.com.ar/">Barrios de Pie</a>, con las <a href="https://www.techo.org/">Organizaciones TECHO</a> y <a href="https://www.caritas.org.ar/">Cáritas Argentina</a>.</p>
<p><a href="https://mapa.poblaciones.org/map/3401">VER MAPA</a></p>', 'pages/wp_e10f897e8a33.jpg', 'P', '2019-06-27', 3401, '2019-06-27 14:40:13');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/27/asentamientos-informales-2018', '/content/novedades/asentamientos-informales-2018');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Censo Nacional de Población y Vivienda (1991)', 'censo-nacional-de-poblacion-y-vivienda-1991', NULL, '<p>Presentamos los datos publicados por el Censo Nacional de Población y Vivienda realizado en Noviembre de 1991 por el INDEC en la República Argentina bajo la presidencia del Dr. Carlos Menem.</p>
<p>Se podrá acceder a diferentes niveles territoriales como localidades, partidos y provincias con la información correspondiente a los resultados para el país, desagregados según criterios políticos-administrativos por departamento, partido, comuna, o distrito escolar, y con posibilidad de descarga en varios formatos. </p>
<figure><img src="/media/pages/wp_cce644b4d3c0.jpg" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/3501">VER MAPA</a></p>', 'pages/wp_fa2f5ddbb359.jpg', 'P', '2019-06-27', 3501, '2019-06-27 16:07:22');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/27/censo-nacional-de-poblacion-y-vivienda-1991', '/content/novedades/censo-nacional-de-poblacion-y-vivienda-1991');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Censo Nacional de Población, Hogares y Viviendas (2001)', 'censo-nacional-de-poblacion-hogares-y-viviendas-2001', NULL, '<p>Se presentan los datos publicados por INDEC del Censo Nacional de Población, Hogares y Viviendas realizado los días 17 y 18 de noviembre del año 2001 en toda la República Argentina durante la presidencia del Dr.  Fernando de la Rúa.</p>
<p>Los mismos están accesibles a nivel de radios, departamento y provincia con los indicadores de hogares y población del Censo poblacional.</p>
<p>La información puede segmentarse por criterios político/administrativos -Municipio, Departamento, Ciudad, Barrio- y descargarse en diversos formatos para su análisis (CSV, SAV).</p>
<figure><img src="/media/pages/wp_62d6ea1ff7e1.jpg" alt=""><figcaption>Imagen obtenida de <a href="https://commons.wikimedia.org/w/index.php?curid=12527614">https://commons.wikimedia.org/w/index.php?curid=12527614</a></figcaption></figure>
<p><a href="https://mapa.poblaciones.org/map/3601">VER MAPA</a></p>', 'pages/wp_fa3988dafa36.jpg', 'P', '2019-06-27', 3601, '2019-06-27 16:24:27');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/27/censo-nacional-de-poblacion-hogares-y-viviendas-2001', '/content/novedades/censo-nacional-de-poblacion-hogares-y-viviendas-2001');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Centros clandestinos de detención', 'centros-clandestinos-de-detencion', NULL, '<p>En cartografías puedes encontrar los Centros Clandestinos de Detención y otros lugares de reclusión ilegal del terrorismo de Estado en Argentina, perpetuado desde fines de 1974 pero especialmente, a partir de la aplicación plena del plan sistemático de exterminio ejecutado por la última dictadura cívico-militar en todo el territorio nacional, entre el 24 de marzo de 1976 y el 10 de diciembre de 1983. </p>
<p>En el mapeo figuran centros de salud públicos y/o militares donde las personas secuestradas fueron alojadas transitoriamente para recibir atención médica, donde también se produjeron partos clandestinos, así como aquellas unidades penales en las que se mantuvo detenidas a personas sin causa ni proceso. </p>
<p>El listado ha sido confeccionado por la Red Federal de Sitios de la Memoria de la Secretaría de Derechos Humanos de la Nación.</p>
<p><a href="https://mapa.poblaciones.org/map/3901"><strong>VER MAPA</strong></a></p>', 'pages/wp_9f5c2a29aad8.jpg', 'P', '2019-06-28', 3901, '2019-06-28 11:51:35');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/centros-clandestinos-de-detencion', '/content/novedades/centros-clandestinos-de-detencion');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Establecimientos de salud', 'establecimientos-de-salud', NULL, '<p>La cartografía presenta un mapeado de instituciones de salud a nivel nacional.</p>
<p>El listado de establecimientos que hemos utilizado ha sido tomado del Mapa Sanitario confeccionado por el Ministerio de Salud de la Nación. </p>
<p>Se podrán encontrar hospitales y centros de salud con y sin internación, del ámbito privado y público. Incluyendo además, farmacias y centros de tratamiento y diagnóstico.</p>
<p><a href="https://mapa.poblaciones.org/map/4001">VER MAPA</a></p>', 'pages/wp_8189bd80a753.jpg', 'P', '2019-06-28', 4001, '2019-06-28 11:39:18');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/establecimientos-de-salud', '/content/novedades/establecimientos-de-salud');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Infraestructura, agentes y actividades culturales', 'infraestructura-agentes-y-actividades-culturales', NULL, '<p>En este set de datos se georreferencia información referida a infraestructura, agentes, actividades culturales y datos socio-demográficos en todo el país. </p>
<p>Los relevamientos provienen de entidades públicas y privadas, como también del aporte colaborativo de los usuarios. El mapa muestra cómo se distribuye el entramado cultural, dónde se concentra, cuáles son los problemas de acceso, etcétera. </p>
<p>Se pueden encontrar bibliotecas, salas de cine y teatro, monumentos y lugares históricos, organizaciones sociales culturales, museos, entre otros.</p>
<p><a href="https://mapa.poblaciones.org/map/4601">VER MAPA</a></p>', 'pages/wp_600fab719dd5.jpg', 'P', '2019-06-28', 4601, '2019-06-28 12:51:35');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/infraestructura-agentes-y-actividades-culturales', '/content/novedades/infraestructura-agentes-y-actividades-culturales');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Relevamiento de asentamientos informales (TECHO, 2013-2016)', 'relevamiento-de-asentamientos-informales-techo-2013-2016', NULL, '<p>Se ha incorporado a la cartografía la información de asentamientos informales, como ser villas, asentamientos y barrios populares informales relevados por la organización <a href="https://www.techo.org/argentina">TECHO</a> para los años 2013 y 2016.</p>
<p><a href="https://mapa.poblaciones.org/map/6001">VER MAPA</a></p>', 'pages/wp_34a0d833d84a.jpg', 'P', '2019-06-28', 6001, '2019-06-28 13:41:55');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/relevamiento-de-asentamientos-informales-techo-2013-2016', '/content/novedades/relevamiento-de-asentamientos-informales-techo-2013-2016');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Puntos de OpenStreetMap', 'puntos-de-openstreetmap', NULL, '<p>A continuación se presenta información de puntos obtenidos de OpenStreetMap, donde se pueden buscar desde oficias de correo, dependencias policiales, prisiones, sucursales bancarias hasta lugares de culto (iglesias, templos, entre otros).</p>
<p><a href="https://mapa.poblaciones.org/map/6301">VER MAPA</a></p>', 'pages/wp_8eada799a891.jpg', 'P', '2019-06-28', 6301, '2019-06-28 14:08:19');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/puntos-de-openstreetmap', '/content/novedades/puntos-de-openstreetmap');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Urbanizaciones cerradas', 'urbanizaciones-cerradas', NULL, '<p>En este mapa se podrán observar los datos publicados por la <a href="https://www.argentina.gob.ar/energia">Secretaría de Energía</a> a partir de datos de <a href="https://wikimapia.org/">Wikimapia</a> en 2018, sobre urbanizaciones cerradas. </p>
<p>Una urbanización cerrada (barrio cerrado o privado, country) es una forma especial de barrio residencial, cuyo ordenamiento y vialidad es de orden privado, cuenta con un perímetro delimitado por muros o rejas y entradas controladas por servicios de seguridad privada, encargados de comprobar la identidad de los visitantes y anunciarlos.</p>
<p><a href="https://mapa.poblaciones.org/map/7001">VER MAPA</a></p>', 'pages/wp_2d9d3c2841fb.jpg', 'P', '2019-06-28', 7001, '2019-06-28 14:23:03');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/06/28/urbanizaciones-cerradas', '/content/novedades/urbanizaciones-cerradas');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estratificación y desigualdad social', 'estratificacion-y-desigualdad-social', NULL, '<p>El resultado que presenta este trabajo es la estratificación de los radios censales de los principales 32 aglomerados urbanos del país según un criterio socioeconómico. El procedimiento de identificación de los segmentos socioeconómicos se realizó a partir de información del Censo Nacional de Población, Hogares y Vivienda 2010.</p>
<figure><a href="https://mapa.poblaciones.org/map/7101/#/@-34.664695,-58.549487,10z,rn/l=11901!v0!w0"><img src="/media/pages/wp_16a86f95646c.jpg" alt=""></a></figure>
<p><a href="http://mapa.poblaciones.org/map/7101">VER MAPA</a></p>', 'pages/wp_0bea86a21cfd.jpg', 'P', '2019-07-18', 7101, '2019-07-18 10:54:37');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/07/18/estratificacion-y-desigualdad-social', '/content/novedades/estratificacion-y-desigualdad-social');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Riesgo de inseguridad alimentaria', 'riesgo-de-inseguridad-alimentaria', NULL, '<p>Se presenta una cartografía del territorio nacional que representa la probabilidad del riesgo de los hogares con niños menores de cuatro años de padecer inseguridad alimentaria a nivel de los radios censales.</p>
<p><a href="http://mapa.poblaciones.org/map/7201">VER MAPA</a></p>', 'pages/wp_2ee487e3bee2.jpg', 'P', '2019-07-18', 7201, '2019-07-18 10:57:36');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/07/18/riesgo-de-inseguridad-alimentaria', '/content/novedades/riesgo-de-inseguridad-alimentaria');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Riesgo de exclusión social', 'riesgo-de-exclusion-social', NULL, '<p>Este estudio realiza una estimación del riesgo de exclusión socioeconómica de la totalidad de hogares de Argentina a partir de un diseño de investigación que combina datos de dos fuentes diferentes: la Encuesta de la Deuda Social Argentina (EDSA-UCA) y el Censo Nacional de Personas, Hogares y Viviendas.</p>
<figure><a href="https://mapa.poblaciones.org/map/8401/#/@-31.022027,-69.37751,6z&amp;r7314/l=13001!v0!w0;13101!v0!w0"><img src="/media/pages/wp_3c1103ca77a5.jpg" alt=""></a></figure>
<p><strong><a href="http://mapa.poblaciones.org/map/8401">VER MAPA</a></strong></p>', 'pages/wp_c8a81d4545ac.jpg', 'P', '2019-07-18', 8401, '2019-07-18 10:59:05');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/07/18/riesgo-de-exclusion-social', '/content/novedades/riesgo-de-exclusion-social');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Informalidad urbana', 'informalidad-urbana', NULL, '<p>Se presentan los resultados de la elaboración de un índice realizado para identificar espacios territoriales con alta concentración de privaciones habitacionales. El procedimiento de identificación de barrios vulnerables ha sido realizado a partir de información del Censo Nacional de Población, Hogares y Vivienda 2010 para el conjunto de aglomerados relevados por EPH que comprenden a las capitales de provincia y a los aglomerados cuya población excede los 100.000 habitantes, los cuales representan al 70% de la población urbana del país.</p>
<p><a href="http://mapa.poblaciones.org/map/8501">VER MAPA</a></p>', 'pages/wp_bf7d37590c58.jpg', 'P', '2019-07-18', 8501, '2019-07-18 11:09:14');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2019/07/18/informalidad-urbana', '/content/novedades/informalidad-urbana');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Más barrios en Poblaciones', 'mas-barrios-en-poblaciones', NULL, '<p>Se incorporan 952 definiciones de barrios en más de 70 aglomerados urbanos del país, incluyendo Rosario, Córdoba, San Salvador de Jujuy, San Fernando del Valle de Catamarca, Neuquén, Santa Fe, San Carlos de Bariloche, Santa Rosa, Tandil y Bahía Blanca, entre otros.</p>
<p>Esto permite ver las etiquetas correspondientes a la ubicación de estos barrios en el mapa. Indicando el nombre del barrio en el buscador o haciendo click sobre su nombre en el mapa, es posible también segmentar la información disponible según estos barrios.</p>
<p> <strong><a href="http://mapa.poblaciones.org">VER MAPA</a></strong> </p>', 'pages/wp_388c0ba96dfa.png', 'P', '2020-02-01', NULL, '2020-02-01 14:41:05');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/02/01/mas-barrios-en-poblaciones', '/content/novedades/mas-barrios-en-poblaciones');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Déficit habitacional', 'deficit-habitacional', NULL, '<p>La cartografía, realizada por Di Virgilio, Serrati y Santiago (2019), presenta los resultados de la elaboración de indicadores de déficit habitacional para las localidades del país. </p>
<p>Estos cómputos se realizaron en base a datos del Censo Nacional de Población, Hogares y Viviendas 2010 y se ofrecen a nivel departamental y de radios censales. </p>
<p><strong><a href="https://mapa.poblaciones.org/map/9801">VER MAPA</a></strong></p>', 'pages/wp_ed3f047ef7eb.png', 'P', '2020-04-07', 9801, '2020-04-07 02:11:33');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/04/07/deficit-habitacional', '/content/novedades/deficit-habitacional');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Taller de datos espaciales de Argentina: Georreferenciación y publicación', 'taller-de-datos-espaciales-de-argentina-georreferenciacion-y-publicacion', NULL, '<p>El martes 12 de mayo se realizó el "Taller de datos espaciales de Argentina: Georreferenciación y publicación". En él, pudimos compartir con más de 400 asistentes las principales funciones de Poblaciones para la puesta online de datos espaciales de información social.  </p>
<p>Agradecemos a quienes pudieron asistir por su presencia, y ponemos a disposición las respuestas facilitadas por el orador a las preguntas realizadas a lo largo del evento.</p>
<p>El contenido del taller puede ser ser consultado en: <a href="https://youtu.be/35v5ftcGZVY">https://youtu.be/35v5ftcGZVY</a>.</p>
<p><strong>Preguntas y respuestas del "Taller de datos espaciales de Argentina: Georreferenciación y publicación"</strong></p>
<ol><li><strong>¿Puedo superponer capas de información? ¿Hay algún número límite de capas?</strong><br>Se pueden consultar superpuestas varias capas de información. No hay límite de capas, ni para consultar ni para publicar.</li><li><strong>¿Permite incorporación de trabajo colaborativo de terceros para que quede en la plataforma?</strong><br>Sí, alentamos desde la plataforma a que terceros incorporen por sí mismo, o con nuestro acompañamiento, información a la plataforma. De igual modo, alentamos a involucrarse en ampliar y mejorar el código fuente (software) de la plataforma.</li><li><strong>¿Está previsto incorporar la información del Censo Nacional Agropecuario 2018?</strong><br>Si disponen de los microdatos de dicho Censo, les sugerimos que se pongan en contacto para evaluar su incorporación.</li><li><strong>¿Se pueden cargar datos descargados de otros ministerios o solo los generados desde esa página?</strong><br>La página permite a cualquier usuario cargar información para visualizarla especialmente. Esta información puede ser producida por los usuarios, descargada de Poblaciones o de cualquier otra fuente de información, tal como ministerios u otros.</li><li><strong>¿Cómo se cita la información espacial?</strong><br>En cada cartografía, el sitio sugiere un modo de citado, el cual guarda conformidad con el estilo APA de citado de este tipo de recursos. Ej:<ul><li>Di Virgilio, María Mercedes y Serrati, Pablo Santiago (2019). <em>Déficit habitacional, 2010</em>. Recuperado el 15 de mayo, 2020, de https://mapa.poblaciones.org/map/9801</li></ul></li><li><strong>En la plataforma ¿están integrados los datos de relevamientos territoriales de comunidades indígenas? ¿Se encuentra información sobre los censos rurales? ¿Tienen información sobre servicios de transporte?</strong><br>No. Los invitamos a ponerse en contacto si disponen de esta información y creen que es importante su incorporación a la plataforma.</li><li><strong>Actualmente ¿están gestionando nuevas fuentes?</strong><br>Sí, en forma continua incorporamos nuevas fuentes de información. Sin embargo, alentamos especialmente a la comunidad de usuarios a acercar y publicar información que ellos consideren de interés.</li><li><strong>¿Se puede hacer algún tipo de cálculo o análisis?</strong><br>No hay actualmente facilidades de cálculo en la herramienta, si bien el calculo espacial de indicadores está dentro de la funcionalidad que tenemos intención de incorporar antes de fin del corriente año.</li><li><strong>¿Tienen pensando incorporar las Encuestas Nacionales de Nutrición y Salud?</strong><br>El sitio prioriza la incorporación de fuentes desagregadas espacialmente. En el caso de las encuestas, es muy frecuente que no permitan desagregarse a un nivel menor que aglomerado (ciudad). Sin embargo, existen investigaciones que generalizan a partir de datos de encuesta algunos parámetros hacia la población general, como se ha hecho para este mapa: <a href="https://mapa.poblaciones.org/map/7201">https://mapa.poblaciones.org/map/7201</a>. Si bien no tenemos una fecha estimada de finalización, estamos trabajando en incorporar indicadores de salud.</li><li><strong>¿Hay alguna lista inicial de capas a buscar? ¿Otra manera que no sea con el buscador de lupa?</strong><br>Sí, en la parte inferior izquierda hay un botón circular (+), que permite agregar indicadores, ofrecidos por áreas temáticas (salud, educación, etc).</li><li><strong>¿La georreferenciacion ya estaba en la tabla? ¿O georreferenciaron con las direcciones?</strong><br>Actualmente el sitio no permite georreferenciar por dirección (calle y nro). Cuando se incorpora un dataset (archivo SPSS, Excel o CSV) debe tener información para poder georreferenciar por alguno de los siguientes tres criterios:<ul><li>Latitud y longitud.</li><li>Código de provincia, departamento o radio censal (2010, 2001 o 1991).</li><li>Polígono en formato WKT o GeoJSON.</li></ul></li><li><strong>¿Se puede subir información en dos idiomas al mismo tiempo? Por ejemplo, para que la información esté disponible como soporte externo a publicaciones en revistas internacionales.</strong><br>No, en caso de querer publicar una información en dos idiomas deberán crearse dos cartografías, una para cada lengua.</li><li><strong>Los datos que se suben desde un archivo de Excel, ¿deben responder a algún esquema para que los reconozca?</strong><br>Debe presentar los nombres de variable en la primera fila, y luego los datos hacia abajo sin notas a pie de tabla u otras celdas aparte de la matriz de datos a importar.</li><li><strong>¿Es posible agregar geodatos a datasets ya existentes y publicados por otros usuarios?</strong><br>Los datos publicados pueden ser descargados. Luego de descargarse, cualquier usuario puede agregar a ellos información de su interés y luego subirse en una nueva cartografía para lograr su visualización.</li><li><strong>¿Se puede configurar la segmentación?<br></strong>La segmentación se realiza a través de alguno de los criterios disponibles en el mapa (región, distrito, provincia, comuna, departamento, municipio, aglomerado, localidad, barrio) o por un círculo (buffer) trazado arbitrariamente sobre el mapa.</li><li><strong>¿Se puede acceder a través de servicios WMS o WFS?<br></strong>No, no es posible actualmente interoperar por medio de WMS o WFS.</li><li><strong>¿Cuál es la herramienta usada para el desarrollo y qué ventajas tiene sobre una IDE?<br></strong>La plataforma es un desarrollo de código abierto disponible íntegramente en <a href="https://github.com/poblaciones">https://github.com/poblaciones</a>. Se diferencia de la mayor parte de las IDEs disponibles entre otras cosas en que ofrece un modelo de usuarios abierto y colaborativo, permite segmentar la información por criterios múltiples, permite carga y descarga de datos en formatos para análisis estadístico (Excel, SPSS), ofrece resúmenes cuantitativos correspondientes a cada indicador presentado en el mapa y permite georreferenciar datos a partir de códigos de cartografías conocidas.</li><li><strong>¿Se pueden subir datos en formato raster?<br></strong>No, no permitimos actualmente la subida de información en formato raster.</li><li><strong>¿Se han armonizado los límites de los radios censales provenientes de los distintos censos, de modo de crear paneles?<br></strong>Tal como da cuenta la información de “Fuente” de la misma en el sitio, el mapa utiliza la cartografía producida por Gonzalo Rodriguez, quien ha reconstruido los radios censales de 2001 y 1991 armonizando los límites de radios en los códigos y polígonos de los últimos 3 censos nacionales (<a href="http://www.ceur-conicet.gov.ar/novedad.php?novedad_id=77">http://www.ceur-conicet.gov.ar/novedad.php?novedad_id=77</a>)</li><li><strong>Si tengo una encuesta realizada, donde además de relevar los datos específicos de las familias las georreferencié, por ende tengo cada familia con dato de latitud y longitud ¿Lo georreferencia?<br></strong>Sí, uno de los tres modos de georreferenciar información es por latitud y longitud. Creando un dataset con el listado de puntos (familias) bastará con indicarle al sitio qué columna contiene la longitud y cuál la latitud para obtener así un mapa de los puntos.</li><li><strong>Mi equipo de investigación realizó un censo en un asentamiento de la periferia de la ciudad de Córdoba. Esa información, si la cargo, ¿se va a superponer a la información anterior que haya sobre ese territorio?<br></strong>Sí, al crear un mapa con información, el sitio permite a quien la consulta agregar en el mismo la información ya disponible en la plataforma (ej. cobertura de cloacas, asistencia escolar, resultados electorales, etc.)</li><li><strong>Me interesa procesar datos de resultados electorales, ¿tenés conocimiento de que fuentes consultar para elaborar mapas?<br></strong>El sitio posee una cartografía de resultados electorales del año 2015 donde se han relacionado circuitos electorales con radios, produciendo un mapa nacional electoral de las elecciones presidenciales. En el detalle de su metodología hay información sobre las fuentes utilizadas, las cuales sugerimos tener en cuenta al hacer mapas electorales (<a href="https://mapa.poblaciones.org/map/6701">https://mapa.poblaciones.org/map/6701</a>).</li><li><strong>¿Puedo hacer un mapa con datos recogidos en campo?<br></strong>Sí, debe registrar para eso las coordenadas (latitud, longitud) para elaborar las ubicaciones o polígonos de interés.</li><li><strong>¿Se pueden representar vectores (por ejemplo, cantidad de viajes entre dos lugares)? ¿Existe la posibilidad de representar flujos de población?<br></strong>Para indicar flujos, uniendo por ejemplo localidades, sería necesario construir polígonos que designen los flujos y luego importarlos en la herramienta. Les sugerimos ponerse en contacto con nosotros si disponen de resultados de investigación que querrían publicar con este tipo de información.</li><li><strong>Lo que se vaya cargando, ¿queda de modo visible para todos o no hasta que se ponga "publicar"?<br></strong>Mientras no se elige la opción “Publicar”, los datos se encuentran en modo borrador y no pueden ser consultados desde el mapa. Una vez publicados, la visibilidad de los mismos depende del nivel de exposición elegido, los cuales pueden ser Público (cualquiera puede verlo), Privado (solo usuarios designados) y Acceso por link (solo usuarios con un link de acceso).</li></ol>', 'pages/wp_c16b9d194a4e.jpg', 'P', '2020-05-15', 9801, '2020-05-15 06:25:03');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/05/15/taller-de-datos-espaciales-de-argentina-georreferenciacion-y-publicacion', '/content/novedades/taller-de-datos-espaciales-de-argentina-georreferenciacion-y-publicacion');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Taller: Cómo empezar un proyecto con datos espaciales', 'taller-como-empezar-un-proyecto-con-datos-espaciales', NULL, '<p>El jueves 2 de julio se realizó el taller "Cómo empezar un proyecto con datos espaciales". El encuentro permitió hacer un repaso sobre herramientas y recursos para llevar adelante un proyecto con datos espaciales, y hacer un mapeo utilizando Poblaciones.  </p>
<p>Agradecemos a quienes pudieron asistir por su presencia, y ponemos a disposición las respuestas facilitadas por el orador a las preguntas realizadas en el evento.</p>
<p>El contenido del taller puede ser consultado en: <a href="https://youtu.be/ToxcKwII2xg">https://youtu.be/ToxcKwII2xg</a>.</p>
<p><strong>Preguntas y respuestas del "Taller: Cómo empezar un proyecto con datos espaciales"</strong></p>
<ol><li><strong>¿El archivo de excel tiene algún tope de kb para subir a la página?</strong><br>No, no hay límites en la subida de datos.</li><li><strong>¿Cuando decis planilla de Google, te referís a la de Google Maps?</strong><br>En el taller utilizamos una planilla online de Google (Google Sheets) para recolectar los datos. Luego descargamos eso en formato Excel y lo subimos a Poblaciones.</li><li><strong>¿Es posible importar archivos de libre office? ¿.ods por ejemplo?</strong><br>No. Desde LibreOffice debe exportarse la información a formato .XLSX o CSV. para poder incorporarla a la página.</li><li><strong>La proximidad o cruces entre variables, por ejemplo, ¿es posible generar "buffers" o indicar rango de distancia?</strong><br>Sí, es posible seleccionar una zona a partir de un buffer circular. En la barra de herramientas del visor de mapas podrás encontrar esta herramienta.</li><li><strong>Para publicar datos, ¿hay una unidad mínima de análisis?</strong><br>No, los datos pueden estar al nivel que precise publicar quien los pone a disposición. En el caso de la georreferenciación por código administrativo, los tipos de código disponibles actualmente son Radio, Departamento y Provincia. Si se cargan como polígonos, líneas o puntos, estos pueden representar cualquier tipo de unidad.</li><li><strong>¿Qué posibilidades o potencialidades extra tiene esta plataforma en relación con Google Maps?</strong><br>Para la consulta, Poblaciones ofrece, superpuesto al mapa de base, información social de diferentes fuentes, de la cual dispone de totalizaciones en su panel derecho (cantidad de personas, hogares, etc). <br>Este tipo de información estadística no se encuentra disponible en la plataforma de Google Maps. Al mismo tiempo, a información puesta a disposición puede ser segmentada por quien la consulta dinámicamente por barrio, provincia, localidad, municipio, aglomerado, entre otros modos de segmentación.<br>Para la subida de información, Google ofrece el armado de mapas sencillos por medio de My Maps. Poblaciones permite el armado de indicadores con series de datos, múltiples datasets por cartografía y la puesta a disposición de metadatos y adjuntos para cada mapa. Por otra parte, mientras que My Maps permite a cada usuarios crear ‘su mapa’ con información, Poblaciones permite que diferentes usuarios sumen información que luego pueda ser vista en forma simultánea en una misma visualización.<br>Finalmente, Poblaciones es gratuito para subir información social espacial de la Argentina, sin límites en cantidad de capas o espacio de almacenamiento.</li><li><strong>¿Cómo se puede obtener datos de las TELCO''s con información on line para obtener un censo "on line" de una determinada zona urbana?</strong><br>Actualmente Poblaciones no tiene información obtenida a partir de registros telefónicos. Las gestiones de datos de terceros deben ser realizadas con cada organismo o empresa. </li><li><strong>Si quiero poder bajar una cartografía, ¿se puede visualizar en formatos PDF o JPG?</strong><br>El sitio permite exportar una visualización del mapa en formato PNG.</li><li><strong>¿La plataforma es un desarrollo propio? Si es así… hay posibilidades poder instalar la plataforma en otras unidades u organizaciones?</strong><br>Sí, la plataforma es un desarrollo propio, puesto a disposición como proyecto de código abierto. El mismo puede ser obtenido en https://github.com/poblaciones, donde hay instrucciones de instalación respecto a las licencias abiertas y gratuitas que utilizamos.</li><li><strong>¿Brinda geoservicios tipo wms , wfs, wcs?</strong><br>No, no ofrece esos servicios. Tenemos previsto ofrecer servicios de WFS en el futuro, si bien no tenemos una fecha estimada de implementación.</li><li><strong>¿Está limitado a Argentina? ¿Sabés de algo parecido en Uruguay?</strong><br>La plataforma es multi-país. La instalación disponible en https://poblaciones.org reune información de la Argentina, y alentamos la creación de repositorios que utilicen la herramienta para centralizar datos sociales de otros países.</li><li><strong>¿Se puede subir tabla de Word?</strong><br>No, las tablas de Word deben ser copiadas a una planilla Excel para poder ser cargadas en la plataforma.</li><li><strong>¿Se puede utilizar la plataforma generando un archivo de trabajo en modo de carga privada hasta decidir hacerlo público? ¿El acceso es en principio de quien lo está trabajando?</strong><br>Sí, es posible mantener los datos en forma privada. El sitio ofrece diferentes niveles de visibilidad para quienes publican la información. Estos niveles permiten dar acceso por link (solo pueden ver la información quienes reciban el link), acceso público (todos pueden verlo) o acceso privado (sólo usuario autorizados por dirección de correo electrónico pueden visualizar los datos). <br>Para la edición de los datos es posible asignar permisos de modo de permitir a varias personas trabajar a la vez sobre la misma cartografía.</li><li><strong>¿Cómo se puede colaborar con las bases de datos (actualizar info, ampliar la BD, etc.)?</strong><br>Para agregar información no disponible hasta el momento, cualquier persona o institución puede crear una cuenta y crear una cartografía con sus datos (en ‘Cómo se usa’ hay tutoriales que facilitan este proceso).<br>Para mejorar o ampliar información ya disponible, pueden contactar a los autores de cada cartografía, los cuales facilitan datos de contacto en los metadatos de la misma.<br>Si poseen información que creen que sería útil poner a disposición, pero no les resulta posible asumir la tarea de cargar los datos en la plataforma, pueden escribir a contacto@poblaciones.org para que podamos ayudar a buscar modos de viabilizar la puesta a disposición de la información.</li><li><strong>¿Hay forma de trazar trayectorias a través del tiempo? ¿​Hay acceso a capas de mapas históricos?</strong><br>La plataforma permite cargar series temporales de sus indicadores. En el caso de la información censal, es posible ver cómo las diferentes series están disponibles desde el panel de resumen. Este modo de carga (series temporales de indicadores) está disponible a todos los usuarios que crean cartografías.</li><li><strong>¿Tiene mapas de datos sobre el covit 19 actualmente en la plataforma?</strong><br>No, no tenemos datos de COVID-19 en la plataforma a la fecha.</li><li><strong>¿Los datos de covid por departamentos donde están? Porque en datos abiertos no están.</strong><br>Los datos de casos de COVID-19 por departamento para Argentina pueden obtenerse desde la página de Datos Abiertos del Ministerio de Salud (http://datos.salud.gob.ar/dataset/covid-19-casos-registrados-en-la-republica-argentina). Se trata de un archivo CSV (UTF-16) con los casos evaluados y tratados y es de actualización diaria.</li><li><strong>¿Comparten datos con CELADE?</strong><br>No tenemos conocimiento de datos específicos de Argentina que CELADE disponga, por fuera de los ofrecidos por INDEC (bases censales).</li><li><strong>¿Se puede dejar abierta la construcción colaborativa de un dataset? Por ejemplo si el relevamiento de "techo" fuera abierto y cualquier usuario puede proveer información sobre asentamientos que no están mapeados los pueda incorporar, quizás con alguna instancia de validación previa de la información que se agrega.</strong><br>Si bien sería deseable incorporar esa funcionalidad a la plataforma, en la actualidad no hay canales de contacto entre los visitantes de las cartografías y sus autores, que permitan la carga por formularios de información complementaria.</li></ol>', 'pages/wp_f1511bd504fb.png', 'P', '2020-07-13', NULL, '2020-07-13 00:49:18');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/07/13/taller-como-empezar-un-proyecto-con-datos-espaciales', '/content/novedades/taller-como-empezar-un-proyecto-con-datos-espaciales');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Entrevista a Patricio Sutton de la Fundación Red Comunidades Rurales', 'entrevista-a-patricio-sutton-red-comunidades-rurales', 'Red Comunidades Rurales es una', '<p>A principios de este mes, el equipo de Poblaciones conversó con <strong>Patricio Sutton</strong>, director ejecutivo de la <a href="https://www.comunidadesrurales.org/">Fundación Red Comunidades Rurales</a>, acerca de su trabajo y de la colaboración de la Red y Poblaciones. Los invitamos a leer la entrevista.</p>
<h4>¿Qué es la Red Comunidades Rurales?</h4>
<p>Patricio Sutton (PS): Somos una organización social constituida como fundación hace ya 14 años. Nuestra misión es ayudar a mejorar las condiciones de vida y oportunidades de desarrollo de los pobladores rurales que se encuentran en situación de mayor vulnerabilidad social y ambiental.</p>
<h4>¿Cómo empezó el proyecto que tienen ahora en curso con Poblaciones?</h4>
<p>La colaboración se inició gracias a que nuestra propuesta fue seleccionada por un programa de voluntariado internacional denominado <a href="https://impact.jpmorganchase.com/impact/people/mentoring-skilled-volunteerism/tech-for-social-good">Force for Good</a>. Quince ingenieros informáticos, ingenieros electrónicos y otros profesionales vienen dedicando varias horas semanales durante estos últimos ocho meses para ayudarnos a encontrar soluciones a desafíos que se nos presentaban para poder mejorar sensiblemente nuestra plataforma<a href="https://www.mapasderecursos.org.ar"> Mapas de recursos</a>. La plataforma fue una idea creada en la Red Comunidades Rurales y que fuimos codiseñando desde 2008. Brindó herramientas y soluciones muy valiosas durante varios años para actores y referentes de distintos ámbitos pero precisábamos darle nuevas funcionalidades que excedían nuestra experiencia y posibilidades de recursos. Uno de los ingenieros (Gerardo Kilmurray) conocía la plataforma Poblaciones y pensó que sería bueno ponernos en contacto con el Dr. Pablo De Grande. Fue así como coordinamos reuniones y vimos que entrelazar ambas plataformas y mejorar sus funcionalidades podría generar valiosos avances y resultados para todos. Paralelamente ya habíamos estado en contacto con el Dr. Agustín Salvia, director del <a href="http://uca.edu.ar/es/observatorio-de-la-deuda-social-argentina">Observatorio de la Deuda Social Argentina</a>. Nos interesaba el hecho de que diferentes indicadores sobre desarrollo humano, en contextos rurales, pudiesen ser relevados en encuestas y otros trabajos de investigación y estar accesibles, georreferenciados  y en mapas con cruces de variables que faciliten la visualización de esos datos. Los mapas de riesgo son un claro ejemplo de ello.</p>
<figure><ul><li><figure><img src="/media/pages/wp_b172dc3075a2.jpg" alt=""><figcaption>Imagen tomada por Patricio Sutton e intervenida por Denise Belluzo</figcaption></figure></li></ul></figure>
<h4>¿Por qué decidieron trabajar con la plataforma Poblaciones?</h4>
<p>La plataforma Poblaciones nos parece una herramienta de enorme importancia para el desarrollo humano en nuestro país y región. Los vínculos de la Red Comunidades Rurales con diversos actores en distintos sectores sociales permitirían no solo potenciar su uso sino también enriquecerlo con nuevos mapas y datos. Valga como ejemplo un valioso mapa de riesgo sobre enfermedades infecto-contagiosas elaborado por investigadores del CONICET que se desempeñan en la <a href="https://www.mundosano.org/">Fundación Mundo Sano</a>. Ya los hemos puesto en contacto con Pablo y veremos de sumar sus trabajos en la plataforma de Poblaciones.</p>
<h4>¿Quiénes participan de este proyecto?</h4>
<p>Lidera el proyecto un equipo de la Red Comunidades Rurales (integrado por cinco profesionales, tres de ellos voluntarios) y forman parte también los quince profesionales del programa “Force for Good” nombrado anteriormente. Sin sus aportes, dedicación y experiencia esto no hubiese sido posible. Es importante recalcar que en el marco de la Red participan muchas más personas pertenecientes a otras organizaciones sociales, instituciones gubernamentales (tenemos una fuerte alianza con el INTA), organismos internacionales (<a href="https://www.ar.undp.org/">PNUD Argentina</a>) y también universidades y empresas. Hay una gran expectativa sobre este trabajo. Hasta el Ministerio de Desarrollo Social de la Nación está interesado en lo que estamos haciendo en conjunto. La Red integra la Alianza Multisector COVID-19 y mantiene reuniones mensuales con un equipo liderado por el propio Ministro de Desarrollo Social y el Coordinador Residente de Naciones Unidas en Argentina.</p>
<h4>¿Qué novedades aportará el proyecto a la investigación que están realizando y cómo se verá desde Poblaciones?</h4>
<p>Esta será la primera vez en nuestro país que una plataforma de mapeo permitirá que sea factible acceder a una sistematización de indicadores estadísticos y actores vinculados a la realidad socioambiental de la ruralidad argentina. Esto implica enormes avances para identificar las áreas y poblaciones con situaciones de mayor vulnerabilidad haciendo visible y de acceso libre la compleja situación en la que se encuentran miles de comunidades rurales. </p>
<figure><ul><li><figure><img src="/media/pages/wp_d884bb0cd60b.jpg" alt=""><figcaption>El abrazo. Niños en Comunidad Wichí del norte argentino (Foto P. Sutton)</figcaption></figure></li><li><figure><img src="/media/pages/wp_23b7bda12199.jpg" alt=""><figcaption>Niños en una Comunidad Wichí formoseña. (Foto P. Sutton)</figcaption></figure></li></ul></figure>
<p>La posibilidad de visualizar relevamientos desagregados en temáticas como educación, salud, vivienda, infraestructura, entre otras, cambiará por completo nuestra capacidad de análisis de la ruralidad.  A través de la publicación de estos indicadores tendremos una mejor definición, control, monitoreo y evaluación de nuestros programas, no solo los emprendidos por la Red Comunidades Rurales sino también por muchas otras instituciones públicas y privadas que deseen compartir su información. De este modo habrá disponible información seria y de alta calidad. Estarán disponibles argumentos sólidos para poder incidir positivamente en otras organizaciones de la sociedad civil, agencias públicas, instituciones técnicas y empresas con programas de Responsabilidad Social Empresaria (RSE). </p>
<p>Los usuarios podrán acceder a esta información a través de la creación de nuevas funcionalidades en la plataforma. Mediante un ícono específico tendrán la capacidad de filtrar la información entre las categorías Urbano y Rural para poder conocer los datos de forma separada. Además, Red Comunidades Rurales contribuirá a engrosar la información disponible en Poblaciones poniendo a disposición nuevos datos y relevamientos propios, así como también, extendiendo la colaboración a otros actores públicos y privados con los que trabaja articuladamente.</p>
<h4>Y finalmente, ¿cuándo tienen previsto publicar los resultados?</h4>
<p>Como señalábamos, la Red Comunidades Rurales recibe el apoyo de “Force for Good”, una iniciativa internacional que tiene implementación en este programa específico desde noviembre de 2019, con fecha de cierre el 31 de julio de 2020. A través del mismo su  equipo de ingenieros y otros profesionales se han abocado ad-honorem a la tarea de adaptar la plataforma de Poblaciones.org a las necesidades planteadas por la Red. Esperamos mediante su acompañamiento y con la colaboración del staff de CONICET y el Observatorio de la Deuda Social de la UCA, tener los primeros resultados publicados a partir de agosto de este año.</p>
<p>Para conocer más sobre la Red Comunidades Rurales, consultar <a href="https://www.comunidadesrurales.org/w/">https://www.comunidadesrurales.org/</a> o <a href="https://www.facebook.com/watch/?v=482789945767186">https://www.facebook.com/watch/?v=482789945767186</a>.</p>', 'pages/wp_9e932d627a4c.jpg', 'P', '2020-06-29', NULL, '2020-06-29 11:49:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/06/29/entrevista-a-patricio-sutton-red-comunidades-rurales', '/content/novedades/entrevista-a-patricio-sutton-red-comunidades-rurales');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nueva funcionalidad en Poblaciones - v2.24', 'nueva-funcionalidad-en-poblaciones', NULL, '<p>Durante la primera mitad de 2020, Poblaciones incorporó nuevas herramientas y opciones que se integraron a la plataforma. A continuación puede verse un resumen de las principales nuevas funciones de este período:  </p>
<ul><li>Mejoras en el editor de datasets<ul><li>La grilla de datos permite editar sus celdas sin necesidad de volver a importar el conteido.</li><li>El editor de dataset permite modificar la definición de ancho de columnas de texto.</li><li>Se permite indicar una columna como ''imagen'', para obtener su vista previa al cliquear desde el mapa en el elemento.</li></ul></li><li>Mejoras en la personalización de las cartografías<ul><li>Posibilidad de agregar indicadores externos en una cartografía a la lista de indicadores del panel superior.</li><li>Se puede indicar qué indicadores aparecen activos en el mapa al ingresarse por las rutas de cartografía.</li><li>Opciones de inicio para la cartografía (dinámico, región o punto).</li></ul></li><li>Mejoras en la importación<ul><li>Se pueden importar datos en formato Excel (xls y xlsx).</li><li>Se mejoró el soporte a diferentes tipos de archivos CSV.</li></ul></li><li>Mejoras en la visualización de datos<ul><li>Ofrece ránkings para los elementos de los indicadores.</li><li>Ofrece información por punto o zona al acercar el mouse y ubica la información de elementos en un panel lateral.</li><li>Los links de los campos de texto se marcan como hipertexto, permitiendo vincular información complementaria.</li></ul></li><li>Más opciones para georreferenciar<ul><li>Permite mapear línea y líneas mútiples, en formato GeoJson y WKT.</li><li>Permite mapear en la Ciudad de Buenos Aires por Circunscripción Electoral o por Distrito Escolar en series previas a la subdivisión en comunas (2001).</li></ul></li></ul>
<p>La lista histórica de completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_5af771a14c21.png', 'P', '2020-08-10', NULL, '2020-08-10 01:27:28');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/08/10/nueva-funcionalidad-en-poblaciones', '/content/novedades/nueva-funcionalidad-en-poblaciones');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estimaciones de población', 'estimaciones-de-poblacion', NULL, '<p>Se presentan, en forma de mapas, las estimaciones de población realizadas por Instituto Nacional de Estadísticas y Censos (INDEC) para los años 2010, 2015, 2020 y 2025 en Argentina. </p>
<p>Las proyecciones están calculadas a nivel de departamento, tomando como referencia el 1 de julio de cada año calendario. La información de base a partir de la cual INDEC realizó la estimación es la población contabilizada en el Censo Nacional de Población, Hogares y Viviendas del año 2010. </p>
<p><a href="https://mapa.poblaciones.org/map/35301">VER MAPA</a></p>', 'pages/wp_eeade1c8b5f2.jpg', 'P', '2020-07-30', 35301, '2020-07-30 02:02:05');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/07/30/estimaciones-de-poblacion', '/content/novedades/estimaciones-de-poblacion');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mortalidad infantil (2018)', 'mortalidad-infantil', NULL, '<p>La cartografía ofrece, a partir de datos del Ministerio de Salud, información de mortalidad infantil por departamento y provincia, según domicilio declarado para los años 2005, 2010, 2015 y 2018.</p>
<p>Para la Ciudad de Buenos Aires, la información de los años 2005 y 2010 se encuentra desagregada por Circunscripción Electoral, mientras que la información correspondiente a los años 2015 y 2018 se presenta desagregada por Comuna.</p>
<p>Complementariamente a los valores de mortalidad infantil se incluye la cantidad de niños nacidos vivos en cada período. Las tablas ofrecen también información de mortalidad general y la cantidad de población estimada según proyecciones por departamento y provincia realizadas por INDEC.</p>
<p><a href="https://mapa.poblaciones.org/map/43301">VER MAPA</a></p>', 'pages/wp_3f7cb71dd414.png', 'P', '2020-08-31', 43301, '2020-08-31 23:12:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/08/31/mortalidad-infantil', '/content/novedades/mortalidad-infantil');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estadísticas vitales (2018)', 'estadisticas-vitales-2005-2018', NULL, '<p>La publicación presenta, a partir de datos del Ministerio de Salud, información de estadísticas vitales de la Argentina, según domicilio declarado. </p>
<p>Incluye totales de nacimientos y defunciones por grupo de edad, desagregados por departamento y provincia para los años 2005, 2010, 2015 y 2018. </p>
<p>Se incluyen también las estimaciones de población total por departamento y de cantidad de niños nacidos vivos en cada período.</p>
<p>Para la Ciudad de Buenos Aires, la información de los años 2005 y 2010 se encuentra desagregada por Circunscripción Electoral, mientras que la información correspondiente a los años 2015 y 2018 se presenta desagregada por Comuna.</p>
<p><a href="https://mapa.poblaciones.org/map/17901">VER MAPA</a></p>', 'pages/wp_4511293c1c00.png', 'P', '2020-08-27', 17901, '2020-08-27 23:00:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/08/27/estadisticas-vitales-2005-2018', '/content/novedades/estadisticas-vitales-2005-2018');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Vulnerabilidad sanitaria (2010-2018)', 'vulnerabilidad-sanitaria', NULL, '<p>La cartografia, resultado del trabajo de investigación que llevó adelante la Fundación Bunge y Born, y en el que participaron Germán Rosati,   Tomás Olego y Antonio Vazquez Brust, presenta un mapa de vulnerabilidad sanitaria a partir de indicadores censales y datos de prestadores y servicios de salud del país. </p>
<p>El mapa permite conocer la vulnerabilidad sanitaria para las diferentes regiones y localidades del país. El cálculo del indicador toma en consideración el nivel socioeconómico de la población en cada zona y la distancia para el acceso a diferentes tipos de recursos sanitarios.</p>
<p><strong><a href="https://mapa.poblaciones.org/map/19501">VER MAPA</a></strong></p>', 'pages/wp_a2173755effe.jpg', 'P', '2020-09-23', 19501, '2020-09-23 02:42:13');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/09/23/vulnerabilidad-sanitaria', '/content/novedades/vulnerabilidad-sanitaria');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Pobreza crónica (2010)', 'pobreza-cronica-2010', NULL, '<p>Dentro de la población argentina, hay un grupo de personas que tiene la menor probabilidad de salir de la pobreza. Esto es lo que se denomina “pobreza crónica”. El mapa permite observar la incidencia de la pobreza crónica en cada provincia, departamento y/o radio censal. Presenta así la prevalencia de la pobreza crónica respecto de la población del área geográfica seleccionada sobre la base de los datos del Censo de Población, Hogares y Viviendas de 2010.</p>
<figure><a href="https://mapa.poblaciones.org/map/42901/#/@-35.648795,-64.898663,6z/l=82301!v0!w0"><img src="/media/pages/wp_5afabc34238c.jpg" alt=""></a></figure>
<p><a href="https://mapa.poblaciones.org/map/42901/#/@-37.456797,-63.604001,4z/l=82301!v0!w0">VER MAPA</a></p>', 'pages/wp_1fc9b30327ec.jpg', 'P', '2020-09-30', 42901, '2020-09-30 14:46:32');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/09/30/pobreza-cronica-2010', '/content/novedades/pobreza-cronica-2010');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Taller: Mapas que cuentan historias. La aventura de un fotógrafo en La Plata', 'taller-mapas-que-cuentan-historias-la-aventura-de-un-fotografo-en-la-plata', NULL, '<p>El jueves 5 de noviembre realizamos el taller "Mapas que cuentan historias. La aventura de un fotógrafo en La Plata" (1985) de Adolfo Bioy Casares, como parte de la programación del <a href="#NoviembreHD">#NoviembreHD</a>.</p>
<p>Se trabajó en el relevamiento de dimensiones de la obra, utilizando Poblaciones. El objetivo fue trabajar paso a paso un mapeo cualitativo, en el que se viera reflejada la secuencia de desplazamientos de su protagonista, así como reconocer las principales locaciones y personajes de la trama.</p>
<p>Agradecemos a quienes participaron y dejamos disponible el link para acceder al video del evento y a la cartografía:</p>
<p>Link al evento: <a href="https://youtu.be/_LDgDsjda9s">https://youtu.be/_LDgDsjda9s</a></p>
<p>Link a la cartografía: <a href="https://mapa.poblaciones.org/map/56201">https://mapa.poblaciones.org/map/56201</a></p>
<figure><img src="/media/pages/wp_afefbb55930f.jpg" alt=""></figure>', 'pages/wp_373858637803.jpg', 'P', '2020-12-14', 56201, '2020-12-14 15:34:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/12/14/taller-mapas-que-cuentan-historias-la-aventura-de-un-fotografo-en-la-plata', '/content/novedades/taller-mapas-que-cuentan-historias-la-aventura-de-un-fotografo-en-la-plata');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nuevas funciones para mapeos de marcadores (puntos) - v2.33', '2020-12-mejoras-en-funciones-para-mapeos-de-marcadores-puntos', NULL, '<p>¡Novedades en Poblaciones! Incorporamos mejoras para mapas de ubicaciones. Desde la solapa de <strong>Identificación de los datasets de puntos,</strong> ahora es posible:  </p>
<ul><li>Seleccionar el tamaño de los íconos</li></ul>
<figure><img src="/media/pages/wp_3dd5b072a432.png" alt=""></figure>
<ul><li>Elegir la forma del marcador: cuadrados, círculos o pins.</li></ul>
<figure><img src="/media/pages/wp_24857bc7d894.png" alt=""></figure>
<ul><li>Indicar íconos personalizados (cargados por el usuario) en los marcadores en formato PNG, JPG y SVG.</li></ul>
<figure><img src="/media/pages/wp_50e0bf8564a5.png" alt=""></figure>
<ul><li>Poner texto (ej. una letra, un número) como contenido del marcador</li></ul>
<figure><img src="/media/pages/wp_b623f4968a41.png" alt=""></figure>
<ul><li>Basar el contenido de los marcadores (íconos o texto) en una columna del dataset</li></ul>
<figure><img src="/media/pages/wp_a880e7691a15.png" alt=""></figure>
<ul><li>Indicar dataset con una o varias secuencias, numeradas por una de sus columnas. Para esto, elegir la columna en "Opciones del indicador", y activar "Organizar los elementos como secuencia"</li></ul>
<figure><img src="/media/pages/wp_1ab240626d06.png" alt=""></figure>
<p>Varias de estas opciones pueden verse en la cartografía <a href="https://mapa.poblaciones.org/map/56201">La aventura de un fotógrafo en La Plata</a>, realizada en el <a href="https://youtu.be/_LDgDsjda9s">tercer taller del 2020</a>, celebrado en el marco del <a href="#NoviembreHD">#NoviembreHD</a></p>
<p>La lista histórica de completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_2c5cc4b91983.png', 'P', '2020-12-12', 56201, '2020-12-12 17:11:51');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2020/12/12/2020-12-mejoras-en-funciones-para-mapeos-de-marcadores-puntos', '/content/novedades/2020-12-mejoras-en-funciones-para-mapeos-de-marcadores-puntos');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estaciones Ecobici y red de ciclo vías (2010-2019)', 'estaciones-ecobici-y-red-de-ciclo-vias-2010-2019', NULL, '<p>El Programa Transporte y Territorio del Instituto de Geografía “Romualdo Ardissone” de la Facultad de Filosofía y Letras de la Universidad de Buenos Aires, publica un mapa con la evolución del sistema público de bicicletas de la Ciudad Autónoma de Buenos Aires, realizado por Noemí Mené durante su estadía de investigación en el año 2020.</p>
<p>La cartografía contiene información sobre la cantidad y localización de las estaciones en tres cortes temporales: el inicio del sistema en el año 2010, su crecimiento y consolidación hacia el año 2015, y su explosiva expansión en 2019.</p>
<p>Este mapa permite consultar y descargar los datos seleccionandolos por barrios o comunas, visualizando la información en forma desagregada. También permite conocer -para el año 2019- la capacidad de las estaciones así como la cantidad de km de ciclovías por tipo e incluyendo los tramos disponibles y los proyectados.</p>
<p><strong><a href="https://mapa.poblaciones.org/map/29101">VER MAPA</a></strong></p>', 'pages/wp_6e08f2d474f4.jpg', 'P', '2021-04-08', 29101, '2021-04-08 18:47:16');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/04/08/estaciones-ecobici-y-red-de-ciclo-vias-2010-2019', '/content/novedades/estaciones-ecobici-y-red-de-ciclo-vias-2010-2019');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Regiones y zonas sanitarias (2020)', 'regiones-y-zonas-sanitarias-2020', NULL, '<p>Se incorpora a la plataforma la delimitación de regiones sanitarias del país, elaborada partir de la información pública disponible por provincia.</p>
<p>Las regiones y zonas sanitarias pueden verse y descargarse a nivel nacional y provincial. También pueden utilizarse como criterio de delimitación para la consulta de indicadores disponibles en la plataforma (establecimientos educativos, indicadores censales, establecimientos de salud, etc.), así como también para visualizar segmentada por ese criterio la información subida por los usuarios.</p>
<figure><img src="/media/pages/wp_892e1ce4a089.png" alt=""></figure>
<p>Para agregar la delimitación al mapa, desde la opción de agregar información (+), debe elegirse ''Regiones y zonas sanitarias''.</p>
<figure><img src="/media/pages/wp_9c861f428298.png" alt=""></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/#/@-34.857296,-70.319854,5z&amp;r7314/l=6!tb!c0062B1">VER MAPA</a></strong></p>', 'pages/wp_e9de3fa9ce0b.png', 'P', '2021-04-19', NULL, '2021-04-19 09:00:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/04/19/regiones-y-zonas-sanitarias-2020', '/content/novedades/regiones-y-zonas-sanitarias-2020');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Precenso de Viviendas (2020)', 'precenso-de-viviendas-2020', NULL, '<p>Incorporamos a Poblaciones la información preliminar publicada por INDEC del Precenso de Viviendas (https://precensodeviviendas.indec.gob.ar/). </p>
<figure><img src="/media/pages/wp_8080d5d7afe3.png" alt=""></figure>
<p>Esta información permite visualizar y descargar, por barrio, localidad, municipio y otros criterios, la estimación más actual disponible de viviendas de centros urbanos del país de más de 2 mil habitantes.</p>
<p>La cartografía incluye indicadores de cantidad total de viviendas identificadas por radio y su densidad por km2. </p>
<p>Se ofrecen como series de comparación las estadísticas de viviendas de los Censos de Población de los años 2001 y 2010.</p>
<figure><img src="/media/pages/wp_f8830bb9b527.jpg" alt=""></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/67001">VER MAPA</a></strong></p>', 'pages/wp_80d3d0640921.png', 'P', '2021-04-30', 67001, '2021-04-30 09:04:42');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/04/30/precenso-de-viviendas-2020', '/content/novedades/precenso-de-viviendas-2020');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Territorios en Acción (2020)', 'territorios-en-accion-2020', NULL, '<p>Territorios en Acción (<a href="http://territoriosenacción.org">http://territoriosenacción.org</a>) es una iniciativa impulsada por el Observatorio del Conurbano de la Universidad Nacional General Sarmiento, el Programa de OSC de la FLACSO Argentina y el CEUR / CONICET que realiza un mapa colaborativo de organizaciones sociales de la sociedad civil que trabajaron en respuesta a la pandemia de covid-19. Es.</p>
<p>En la cartografía que se pone a disposición se encuentra la información producida durante el año 2020, pudiendo consultarse las organizaciones por campo de acción, provincia, munipio, ciudad y barrio.</p>
<figure><a href="https://mapa.poblaciones.org/map/63701/#/@-34.741755,-58.404566,12z,rn/l=113201!v0!w0,0"><img src="/media/pages/wp_825a03915d98.jpg" alt=""></a></figure>
<p>La organizaciones participantes del mapeo también pueden ser incorporadas a cualquier visualización en Poblaciones desde el botón inferior, en la opción Salud &gt; Organizaciones sociales.</p>
<figure><img src="/media/pages/wp_8c92b85a5297.png" alt=""></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/63701">VER MAPA</a></strong></p>', 'pages/wp_8c6d81be5bd5.png', 'P', '2021-05-10', 63701, '2021-05-10 17:08:40');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/05/10/territorios-en-accion-2020', '/content/novedades/territorios-en-accion-2020');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Índice de Calidad de Vida a escala departamental (1991-2001-2010)', 'indice-de-calidad-de-vida-a-escala-departamental-1991-2001-2010', NULL, '<p>Se incorpora a Poblaciones la cartografía del Índice de Calidad de Vida para el total de departamentos del país. El Índice de Calidad de Vida representa una síntesis de la evolución histórica de un conjunto de indicadores que  inciden en el bienestar de la población, y es producto del trabajo de investigación del equipo dirigido por el Dr. Guillermo Velázquez en el Instituto de Geografía, Historia y Ciencias Sociales de la Universidad del Centro de la Provincia de Buenos Aires (IGEHCS-CONICET).</p>
<p>Estos resultados pueden consultarse y descargarse para las diferentes provincias y regiones del país a nivel departamental, para los años 1991, 2001 y 2010. </p>
<figure><a href="https://mapa.poblaciones.org/map/69101/#/@-41.76554,-64.610337,5z/l=124601!v2!w0"><img src="/media/pages/wp_ae0bdd8a6de4.jpg" alt=""></a></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/69101">VER MAPA</a></strong></p>', 'pages/wp_4cf4812266db.png', 'P', '2021-07-23', 69101, '2021-07-23 14:48:48');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/07/23/indice-de-calidad-de-vida-a-escala-departamental-1991-2001-2010', '/content/novedades/indice-de-calidad-de-vida-a-escala-departamental-1991-2001-2010');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mejoras disponibles en Poblaciones - v2.37', '2021-06-nueva-funcionalidad-en-poblaciones', NULL, '<p>Durante la primera mitad de 2021, se agregaron a Poblaciones nuevas opciones de uso. A continuación puede verse un resumen de las principales mejoras de este período:  </p>
<ul>
<li>Botón renovado de agregar indicador. El menú de indicadores incorpora paneles desplegables que permiten examinar la información disponible sin salir del mapa.</li>
</ul>
<figure><img src="/media/pages/wp_a2c12d223648.png" alt=""></figure>
<ul>
<li>Íconos por categoría. En un dataset, es posible ahora especificar íconos diferenciados para cada categoría en un indicador.</li>
</ul>
<figure><img src="/media/pages/wp_f2aac267314c.png" alt=""></figure>
<ul>
<li>Filtros de datos. Los indicadores pueden basarse en una selección parcial de las filas de un dataset, por medio de los filtros en la fórmula de los indicadores:</li>
</ul>
<figure><img src="/media/pages/wp_296ec4b85879.png" alt=""></figure>
<ul>
<li>Mejoras en la búsqueda. El buscador interpreta pedidos con múltiples criterios y permite hacer búsquedas por códigos unidades geográficas (como provincia, departamento y radio).</li>
</ul>
<figure><img src="/media/pages/wp_f75d600fb517.png" alt=""></figure>
<ul>
<li>Delimitaciones: las áreas de selección (ej. barrios, muncipios, provincias) pueden activarse en el mapa. Esto muestra límites naturales, políticos y administrativos, permitiendo personalizar su color y descargarlos.</li>
</ul>
<figure><img src="/media/pages/wp_e222ab2a950b.jpg" alt=""></figure>
<ul>
<li>Mejoras en la velocidad de consulta
<ul>
<li>El visor reutiliza la información vectorial al cambiar la escala del zoom, reduciendo la cantidad de consultas.</li>
<li>Los mosaicos del mapa son más compactos (menor tamaño).</li>
<li>El mapa compone mas rápidamente las imágenes gracias a que obtiene la información proyectada en el servidor.</li>
</ul>
</li>
</ul>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_900b4b3d31c1.jpg', 'P', '2021-08-04', NULL, '2021-08-04 21:17:19');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/08/04/2021-06-nueva-funcionalidad-en-poblaciones', '/content/novedades/2021-06-nueva-funcionalidad-en-poblaciones');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Entorno urbano (2001-2010)', 'entorno-urbano-2001-2010', NULL, '<p>Se pone a disposición la cartografía de Entorno Urbano, la cual reúne cinco indicadores que describen el entorno de las viviendas, relevados en los censos 2001 y 2010.</p>
<p>Los indicadores son:</p>
<ul><li>Alumbrado público.</li><li>Pavimento.</li><li>Recolección de residuos.</li><li>Telefonía pública.</li><li>Transporte público.</li></ul>
<p>Estos resultados pueden consultarse y descargarse para las diferentes provincias y regiones del país a nivel provincial, departamental y de radio para los años 2001 y 2010. </p>
<figure><a href="https://mapa.poblaciones.org/map/83301"><img src="/media/pages/wp_002642f7beb2.jpg" alt=""></a></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/83301">VER MAPA</a></strong></p>', 'pages/wp_4dfb3aeb7693.jpg', 'P', '2021-10-27', 83301, '2021-10-27 17:37:11');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/10/27/entorno-urbano-2001-2010', '/content/novedades/entorno-urbano-2001-2010');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Talleres de Poblaciones del mes de octubre', 'talleres-del-mes-de-octubre', NULL, '<p>Durante el mes de octubre, Poblaciones ofreció seis talleres gratuitos sobre el uso de su plataforma a agentes municipales y efectores de gobiernos locales del país.</p>
<p>Los talleres tuvieron por objetivo presentar el uso de la plataforma de datos a los participantes y dar la oportunidad de plantear problemáticas ligadas a la gestión territorial local  y su abordaje mediante el análisis de datos espaciales con base en fuentes públicas de información.</p>
<p>La convocatoria recibió más de 250 inscriptos de diferentes regiones del país. Como siempre, el contenido de los talleres está a disposición para su consulta en el canal de YouTube de Poblaciones.</p>
<p>Taller municipios:<br><a href="https://youtu.be/s-5bzD82Uq4?list=PLtvp_X1kSw6DrPKNuSGe6ky3V1xeo3POj">https://youtu.be/s-5bzD82Uq4?list=PLtvp_X1kSw6DrPKNuSGe6ky3V1xeo3POj</a><br><br>Lista de casos tratados en los talleres:<br><a href="https://www.youtube.com/playlist?list=PLtvp_X1kSw6BFIEVcsUVxisJXEsRR6rgR">https://www.youtube.com/playlist?list=PLtvp_X1kSw6BFIEVcsUVxisJXEsRR6rgR</a></p>
<figure><ul><li><figure><img src="/media/pages/wp_cd86665834fd.png" alt=""></figure></li></ul></figure>', 'pages/wp_892e1ce4a089.png', 'P', '2021-11-17', NULL, '2021-11-17 18:47:19');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/11/17/talleres-del-mes-de-octubre', '/content/novedades/talleres-del-mes-de-octubre');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Beneplácito del Honorable Senado de la Nación Argentina', 'beneplacito-del-honorable-senado-de-la-nacion-argentina', NULL, '<p>Este 9 de diciembre de 2021 Poblaciones recibió el Beneplácito del Honorable Senado de la Nación Argentina (Expediente S-1967/21). Este Beneplácito es el resultado de la propuesta enviada por la Senadora Silvina García Larraburu en la que explicita que:</p>
<p>“La plataforma Poblaciones de datos espaciales de Argentina es una herramienta innovadora que permite al país dar un paso importante para conocer la realidad territorial y social de Argentina. Tener información humana, social, geo-referenciada permite dimensionar muchas problemáticas y situaciones en toda su extensión: entendiendo mejor algunos procesos actuales o históricos, y ayudando a saber en algunas cuestiones de política pública dónde es que conviene intervenir. Esta plataforma permite realizar un trabajo necesario y multidisciplinario sumamente relevante para abordar las problemáticas sociales con diversas miradas”.</p>
<p>Desde Poblaciones agradecemos este reconocimiento, que nos motiva a seguir trabajando para mejorar la plataforma y continuar fortaleciendo la investigación y el uso e intercambio de datos abiertos espaciales en nuestro país.</p>
<p>El texto completo del Beneplácito puede leerse <a href="https://www.senado.gob.ar/parlamentario/comisiones/verExp/1967.21/S/PD">aquí</a>.</p>', 'pages/wp_681753b2ec59.jpg', 'P', '2021-12-13', NULL, '2021-12-13 13:00:41');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2021/12/13/beneplacito-del-honorable-senado-de-la-nacion-argentina', '/content/novedades/beneplacito-del-honorable-senado-de-la-nacion-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mejoras disponibles en Poblaciones - v3.03', '2021-12-mejoras-disponibles-en-poblaciones', NULL, '<p>Durante la segunda mitad de 2021, se agregaron a Poblaciones nuevas opciones de uso. A continuación puede verse un resumen de las principales mejoras de este período:  </p>
<ul><li><strong>Mapear segmentos</strong>. Además de representar puntos (ubicaciones) y polígonos, Poblaciones permite ahora hacer mapas de segmentos, para representar espacialmente desplazamientos, migraciones, redes y relaciones. Para hacer esto, al georreferenciar un dataset, debe indicarse que se trata de segmentos, los que pueden definirse como pares de coordenadas o como pares de códigos (de provincia, departamento, radio censal o código postal): </li></ul>
<figure><img src="/media/pages/wp_23aea342499b.png" alt=""></figure>
<ul><li><strong>Importación de shapefiles</strong>. Al subir información de un dataset, es posible hacerlo a partir de archivos en format ESRI Shapefile.</li></ul>
<figure><img src="/media/pages/wp_7f7668f7a83e.jpeg" alt="CREAR NUEVO ARCHIVO SHAPEFILE EN ARCGIS – ZoneGIS"></figure>
<ul><li><strong>Georreferenciar coordenadas expresadas en grados, minutos y segundos</strong>. Al indicar las columnas de latitud y longitud, ahora se reconocen automáticamente coordenadas en grados minutos y segundos (ej. 40°45''36" N, 73°59''2" E).</li></ul>
<figure><img src="/media/pages/wp_f6bc295d1f8b.png" alt="Degrees, Minutes, Seconds to Decimal Calculator - Inch Calculator"></figure>
<ul><li><strong>Insertar (embeber / inscrutar) mapas en otros sitios</strong>. Por medio de la opción Compartir &gt; Insertar, se ofrecen opciones para poder insertar (con diferentes opciones) vistas estáticas y dinámicas de la información en Poblaciones. El código HTML ofrecido permite colocar en Wordpress u otros manejadores de contenido la vista del mapa activo.</li></ul>
<figure><img src="/media/pages/wp_99e59eba888e.png" alt=""></figure>
<figure><img src="/media/pages/wp_f09912092a33.png" alt=""></figure>
<ul><li><strong>Herramienta de rastreo</strong>. Al editar un dataset, es posible buscar elementos por cercanía. De esta forma, para cualquier dataset que se incorpora se pueden identificar y mapear las escuelas más cercanas, centros de salud, y cualquier otro elemento disponible en la plataforma o subido por el usuario. Pueden verse casos de uso de la herramienta de rastreo en https://youtu.be/kSqMWSX9UvU y en https://youtu.be/7-AV3-bKKBo.</li></ul>
<figure><img src="/media/pages/wp_29de4fd0dc3b.png" alt=""></figure>
<ul><li><strong>Herramienta de conteo</strong>. Es posible calcular indicadores por cercanía. Así, se puede contabilizar la cantidad de personas por rangos etarios, la cantidad de escuelas, la cantidad de barrios populares, y cualquier otro elemento disponible o subido por el usuario a la plataforma para las zonas representadas en un dataset (barrios, departamentos, etc.) así como para zonas en cercanía a puntos de un listado de ubicaciones. ¨Puede verse un caso de uso de conteo en https://youtu.be/7-AV3-bKKBo.</li></ul>
<figure><img src="/media/pages/wp_9ab8511dc2ea.png" alt=""></figure>
<ul><li><strong>Lo más consultado</strong>. Se ofrece para agregar desde el visor el ránking de los indicadores más vistos por los usuarios en los últimos 30 días.</li></ul>
<figure><img src="/media/pages/wp_835462f6fa78.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_11addb7e32b3.jpg', 'P', '2022-02-01', NULL, '2022-02-01 13:00:02');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/02/01/2021-12-mejoras-disponibles-en-poblaciones', '/content/novedades/2021-12-mejoras-disponibles-en-poblaciones');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mapa Educativo (2021)', 'mapa-educativo-2021', NULL, '<p>La cartografía actualiza el listado de establecimientos educativos de nivel inicial, primario, secundario y superior de la Argentina.  </p>
<p>A la información disponible de 2018, se agrega esta serie que incluye:</p>
<ul><li>nuevas descripciones para cada establecimiento, como si tiene bibiloteca, lenguas extranjeras, si es confesional, entre otros.</li><li>el listado de establecimientos que forman parte de la Educación Intercultural Bilingüe.</li><li>información por establecimiento de secciones (cantidad de cursos)</li></ul>
<p>Esta nueva actualización del mapa se basa en información publicada por el Ministerio de Educación en el Padrón de Establecimientos, en el Mapa Nacional Educativo y en listados obtenidos por medio de un reclamo de acceso a la información pública cursado al Ministerio de Educación (resolución Agencia de Acceso a la Información Pública <a href="https://www.argentina.gob.ar/sites/default/files/resol-2021-230-apn-dnpdpaaaip.pdf">RESOL-2021-230-APN-DNPDP#AAIP</a>).</p>
<p><strong><a href="https://mapa.poblaciones.org/map/77801">VER MAPA</a></strong></p>', 'pages/wp_fa840b063f90.png', 'P', '2022-03-04', 77801, '2022-03-04 03:29:52');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/03/04/mapa-educativo-2021', '/content/novedades/mapa-educativo-2021');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Cuestionario ampliado del Censo Nacional de Población, Hogares y Viviendas 2010', 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010', NULL, '<p>Se presentan indicadores relevados por INDEC por medio del cuestionario ampliado del Censo Nacional de Población, Hogares y Viviendas del año 2010. </p>
<p>El cuestionario ampliado se aplicó a 16,7 millones de personas (42% de la población), aplicándose un criterio muestral en ciudades medianas y grandes y cubriéndose la total de la población en zonas rurales y pequeños aglomerados. Se incluye información relativa a:</p>
<ul><li>pertenencia a pueblos originarios</li><li>afrodescendientes</li><li>discapacidad</li><li>cobertura de salud</li><li>percepción de jubilación y pensión</li></ul>
<p>Los mismos están accesibles a nivel de radios, departamento y provincia. La información puede segmentarse por criterios político/administrativos -Municipio, Departamento, Ciudad, Barrio- y descargarse en diversos formatos para su análisis (CSV, XLSX, SAV).</p>
<p><a href="https://mapa.poblaciones.org/map/83401">VER MAPA</a></p>', 'pages/wp_85d4c878a974.jpg', 'P', '2022-03-07', 83401, '2022-03-07 03:54:11');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/03/07/cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010', '/content/novedades/cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Malnutrición infantil en comedores comunitarios (2021)', 'malnutricion-infantil-en-comedores-comunitarios-2021', NULL, '<p>Se presentan resultados del Índice Barrial de Situación Nutricional, un relevamiento nacional en comedores y merenderos comunitarios georreferenciados, realizado por el Instituto de Investigación Social, Económica y política Ciudadana (ISEPCI).</p>
<p>Este relevamiento censal y descriptivo se realizó durante los meses de diciembre de 2020 y febrero de 2021 y convocó a más de 50.000 niños y niñas y más de mil comedores de 20 provincias del país.</p>
<p>La información se presenta a nivel provincial, y desagregada hasta el nivel de comedor, para consulta y descarga. </p>
<figure><img src="/media/pages/wp_43af993a650f.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/84601">VER MAPA</a></p>', 'pages/wp_110e6cf66be1.jpg', 'P', '2022-05-04', 84601, '2022-05-04 22:06:27');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/05/04/malnutricion-infantil-en-comedores-comunitarios-2021', '/content/novedades/malnutricion-infantil-en-comedores-comunitarios-2021');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Incorporación de la nueva revisión cartográfica CEUR-CONICET', 'incorporacion-de-la-nueva-revision-cartografica-ceur-conicet', NULL, '<p>Poblaciones comienza a utilizar la <strong>Nueva revisión de la cartografía censal del INDEC de Argentina, años 1991, 2001 y 2010</strong> realizada por Gonzalo Rodríguez en el Centro de Estudios Urbanos y Regionales (CEUR-CONICET).</p>
<p>Esta actualización representa la concreción de una nueva etapa en el trabajo de producción y ajuste integral de cartografía de radios censales del INDEC correspondiente a los censos nacionales de 1991, 2001 y 2010. El trabajo realizado se enmarca en el Convenio UCA-ODSA-CONICET para el desarrollo de la Plataforma Abierta de Datos Espaciales Poblaciones.org. Las tareas estuvieron a cargo de Gonzalo Rodríguez (investigador CEUR-CONICET) con la colaboración de Pablo De Grande (investigador IDICSO-USAL, CONICET)</p>
<p>Las nuevas bases cartográficas son una versión significativamente mejorada de la cartografía oficial publicada por INDEC, incluyendo:</p>
<ul><li><strong>Cobertura 1991, 2001 y 2010</strong>. Polígonos de radios georreferenciados para todo el territorio nacional para los censos de los años 1991, 2001 y 2010 (INDEC publica solamente cartografía censal por radio para el año 2010).</li><li><strong>Ajuste geográfico</strong>. Corrección espacial de los polígonos de radios urbanos y pequeñas localidades a sus respectivos ejes de calles y demás marcas que los delimitan en el terreno. Estas correcciones se realizaron sobre radios que aparecían fuera del territorio (en el mar o en países vecinos), así como también en radios de localidades que la cartografía oficial representa desplazados de su ubicación real. Las distancias corregidas involucran a todas las provincias, donde las diferencias van desde algunos metros, a varios kilómetros según el caso.</li><li><strong>Códigos de radio</strong>. Asignación de códigos de radio no disponibles en la versión previa de la cartografía CEUR-CONICET, a partir de la tabla de conversión de radios 2001-2010 publicada por INDEC en 2021, vinculando casi la totalidad de los polígonos de la cartografía con las frecuencias por radio censal de las bases de datos REDATAM.</li></ul>
<p>Para los usuarios de Poblaciones, estas mejoras se reflejan en los indicadores censales existentes en la plataforma, así como también en las cartografías que hayan creado (o creen en el futuro) georreferenciando información por “código de radios” para cualquiera de los censos alcanzados por la actualización.</p>
<p>A continuación, presentamos algunos ejemplos de los miles de radios producidos y corregidos, en comparación a sus versiones en la cartografía oficial de INDEC.</p>
<p><strong>Para más información, visitar la información de la revisión cartografía en CEUR-CONICET:</strong> <a href="http://www.ceur-conicet.gov.ar/novedad.php?novedad_id=168">http://www.ceur-conicet.gov.ar/novedad.php?novedad_id=168</a>.</p>
<figure><img src="/media/pages/wp_0304d222db4b.jpg" alt=""><figcaption><strong>Localidad de Chilecito, Provincia de la Rioja. Bordes del precenso 2020 corridos 403 metros respecto a los ejes de calle. En negro la cartografía INDEC precenso 2020, en azul la cartografía CEUR-CONICET corregida.</strong></figcaption></figure>
<figure><img src="/media/pages/wp_6a9e7900d964.jpg" alt=""><figcaption><strong>La cobertura de la localidad de Marayes, Radio 700350601, Provincia de San Juan, está corrida 4.5 km respecto a su ubicación real. En amarillo la cartografía oficial INDEC 2010, en azul la cartografía CEUR-CONICET corregida.</strong></figcaption></figure>
<figure><img src="/media/pages/wp_b91d8462f7d7.jpg" alt=""><figcaption><strong>Radios sobre el mar en la cartografía oficial de 2010. Radio 064202004, Localidad de Mar de Ajó-San Bernardo, Provincia de Buenos Aires. En amarillo, la cartografía oficial INDEC 2010, en azul la cartografía CEUR-CONICET corregida.</strong></figcaption></figure>
<figure><img src="/media/pages/wp_1c70b6f567f0.jpg" alt=""><figcaption>Localidad de Villa Berthet, Chaco. Bordes corridos hacia el oeste hasta 93 metros respecto a los ejes de calles. En amarillo, la cartografía INDEC 2010, en azul la versión CEUR-CONICET ajustada.</figcaption></figure>', 'pages/wp_7b8088c28615.jpg', 'P', '2022-06-06', NULL, '2022-06-06 15:45:24');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/06/06/incorporacion-de-la-nueva-revision-cartografica-ceur-conicet', '/content/novedades/incorporacion-de-la-nueva-revision-cartografica-ceur-conicet');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Despliegue territorial de Cáritas Argentina (2022)', 'despliegue-territorial-de-caritas-argentina-2022', NULL, '<p>La cartografía agrupa un conjunto de referencias territoriales que funcionan como espacios comunitarios de encuentro, productivos y de asistencia de la organización Cáritas Argentina. También conforman la cartografía espacios de referencia organizacionales y administrativos de la institución, así como delimitaciones eclesiales y ubicación de parroquias y capillas en todo el país.</p>
<figure>
https://youtu.be/v0pO9y3_hv4
</figure>
<p>El contenido de la cartografía abarca sedes parroquiales de Cáritas, centros barriales, centros de encuentro y cuidado comunitario, espacios educativos, emprendimientos de economía social, parroquias, capillas, obispados y delimitación de diócesis.</p>
<p>El trabajo se llevó adelante sobre la base de los registros de Cáritas y se recurrió a un equipo de voluntarios de la organización y a otros colaboradores para la validación del proceso de georreferenciamiento. </p>
<p>Se destaca el aporte de Pablo Licheri que puso a disposición una importante cantidad de ubicaciones de capillas y parroquias a partir de los datos de la app <em>Horarios de Misa</em> (<a href="https://www.horariosdemisa.com">link</a>), de la cual es responsable. </p>
<p>Los datos están actualizados al año 2022 y comprenden todo el territorio nacional.</p>
<figure><img src="/media/pages/wp_fe1c76a55a4d.jpg" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/70301">VER MAPA</a></p>', 'pages/wp_364e74af5c59.jpeg', 'P', '2022-07-15', 70301, '2022-07-15 12:49:17');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/07/15/despliegue-territorial-de-caritas-argentina-2022', '/content/novedades/despliegue-territorial-de-caritas-argentina-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estratificación y desigualdad social total país (2010)', 'estratificacion-y-desigualdad-social-total-pais', NULL, '<p>El resultado que presenta este trabajo es una estratificación territorial del país, a partir de la definición de 7 estratos que toman en consideración las condiciones materiales y de infraestructura de la vivienda y el capital socioeducativo de adultos y jóvenes de cada radio clasificado. </p>
<p>A partir de información del Censo Nacional de Población, Hogares y Vivienda 2010, se utilizó la información relativa a características de las viviendas y de sus servicios, así como grado de logros educativos de los miembros de los hogares para establecer puntos de corte aplicables a los niveles alcanzados en cada radio censal.</p>
<figure><img src="/media/pages/wp_c0529088a5df.jpg" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/97801">VER MAPA</a></p>', 'pages/wp_a0bd44057bdb.jpg', 'P', '2022-09-12', 97801, '2022-09-12 15:13:12');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2022/09/12/estratificacion-y-desigualdad-social-total-pais', '/content/novedades/estratificacion-y-desigualdad-social-total-pais');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Actualización establecimientos de salud, 2022', 'actualizacion-establecimientos-de-salud', NULL, '<p>La cartografía presenta un mapeo de instituciones de salud a nivel nacional del ámbito privado y público, a partir de información pública del Registro Federal de Establecimientos de Salud (REFES) del Ministerio de Salud de la Nación.</p>
<p>Como parte del proceso de producción de la cartografía, fueron georreferenciados 17.774 elementos sin ubicación definida en la fuente original (82% de los registros sin localización), utilizando la información de domicilio para determinar sus coordenadas geográficas.</p>
<p>Como resultado de este proceso, la cartografía ofrece: </p>
<ul>
<li>6.532 establecimientos de salud con internación</li>
<li>24.246 establecimientos de salud sin internación</li>
<li>4.004 establecimientos de salud complementarios</li>
<li>12.903 farmacias</li>
</ul>
<p><a href="https://mapa.poblaciones.org/map/147401">VER MAPA</a></p>', 'pages/wp_8189bd80a753.jpg', 'P', '2023-02-09', 147401, '2023-02-09 07:35:11');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/02/09/actualizacion-establecimientos-de-salud', '/content/novedades/actualizacion-establecimientos-de-salud');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Resultados provisionales del Censo Nacional de Población, Hogares y Viviendas (2022)', 'resultados-provisionales-del-censo-de-poblacion-2022', NULL, '<p>La cartografía presenta la desagregación por provincia y departamento de los totales de vivienda y población según los resultados provisionales del Censo Nacional de Población, Hogares y Viviendas 2022 de la Argentina. </p>
<p>Se ofrece como serie de comparación las estadísticas de población y viviendas del censo de población del año 2010.</p>
<figure><img src="/media/pages/wp_1fb465469f42.png" alt=""></figure>
<p><strong><a href="https://mapa.poblaciones.org/map/151701">VER MAPA</a></strong></p>', 'pages/wp_30d66b640aac.png', 'P', '2023-02-07', 151701, '2023-02-07 08:07:29');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/02/07/resultados-provisionales-del-censo-de-poblacion-2022', '/content/novedades/resultados-provisionales-del-censo-de-poblacion-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Establecimientos para actividades deportivas (2023)', 'establecimientos-para-actividades-deportivas-2023', NULL, '<p>La cartografía presenta un conjunto de establecimientos para actividades deportivas extraído de OpenStreetMap, listado clubes, gimnasio e instalaciones municipales del país.</p>
<figure><a href="https://mapa.poblaciones.org/map/166101/#/@-34.613003,-58.3811,10z/l=372801!v0!w0"><img src="/media/pages/wp_40f5d9adacb0.jpg" alt=""></a></figure>
<p>Se presenta las ubicación e información básica (nombre, teléfono, modalidad de funcionamiento) de 2474 clubes, 1044 gimnasios y 569 instalaciones municipales.</p>
<figure><img src="/media/pages/wp_786ebdfe27d8.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/166101">VER MAPA</a></p>', 'pages/wp_b5718b8b2fb2.jpg', 'P', '2023-06-05', 166101, '2023-06-05 14:47:35');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/05/establecimientos-para-actividades-deportivas-2023', '/content/novedades/establecimientos-para-actividades-deportivas-2023');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Actualización de infraestructura, agentes y actividades culturales', 'actualizacion-de-infraestructura-agentes-y-actividades-culturales', NULL, '<p>La cartografía presenta información actualizada referente a infraestructura, agentes y actividades culturales de Argentina.</p>
<p>Los datos mapeados provienen principalmente del Sistema de Información Cultural de Argentina y de la Comisión Nacional de Bibliotecas Populares.</p>
<p>Como resultado de este proceso, se puede acceder a la siguiente información:<br>- 4054 Bibliotecas populares y privadas.<br>- 716 Editoriales de libros.<br>- 146 Ferias del libro.<br>- 1628 Librerías.<br>- 56 Canales de TV abierta.<br>- 2134 Emisoras de radio.<br>- 3041 Fiestas populares y festivales.<br>- 1446 Monumentos y lugares históricos.<br>- 1317 Museos, casas de la historia y espacios de exhibición cultural<br>- 3136 Organizaciones sociales culturales.<br>- 316 Salas de cine.<br>- 1335 Salas de teatro.</p>
<p><a href="https://mapa.poblaciones.org/map/145401">VER MAPA</a></p>', 'pages/wp_77ba9493eb83.jpg', 'P', '2023-06-23', 145401, '2023-06-23 16:23:36');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/23/actualizacion-de-infraestructura-agentes-y-actividades-culturales', '/content/novedades/actualizacion-de-infraestructura-agentes-y-actividades-culturales');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Elevación, precipitaciones y temperaturas medias', 'elevacion-precipitaciones-y-temperaturas', NULL, '<p>Este conjunto de datos presenta información sobre elevación (altitudes del terreno), precipitaciones y temperaturas medias a partir de procesamientos de información, calculados para los radios censales y departamentos del país.</p>
<p>El mapa proporciona datos físicos detallados a diferentes escalas asociados a los polígonos, contribuyendo a una mayor facilidad de acceso a la información de altitud del terreno y clima, siendo este útil a una variedad de campos disciplinarios.</p>
<figure><a href="https://mapa.poblaciones.org/map/167401/#/@-35.657881,-65.500489,5z/l=378001!v0!a1!l1!w0"><img src="/media/pages/wp_53ff9614a49f.jpg" alt=""></a></figure>
<p>Se utilizó el Modelo Digital de Elevación del Instituto Geográfico Nacional (formado por <em>pixels </em>de aproximadamente 30 metros de lado, originados en la misión <em>Shuttle Radar Topography</em> de la<br>NASA) para obtener y calcular las altitudes para cada radio censal y departamento. Como parte de este procesamiento, se partió del modelo publicado por el IGN y se produjeron archivos TIFF consolidados a nivel provincial (los cuales se ponen a disposición para descarga directa en <a href="https://archive.org/details/dem-30metros-argentina">https://archive.org/details/dem-30metros-argentina</a>). </p>
<p>A partir de estos archivos, se extrajeron los valores de altitudes existentes al interior de cada radio censal, a partir de lo cual se calcularon sus valores máximo, mínimo y promedio. Como segunda etapa, se produjeron las métricas correspondientes a nivel departamental, a partir de agregar la información construida para los radios.  </p>
<p>El cálculo para temperatura y precipitaciones se hizo a partir de la información provista por el Atlas Climático Digital de la República Argentina de Alberto Rubí Bianchi y Silvia Ana Carla Cravero para los datos de precipitaciones y temperatura. Se proporciona la temperatura media y las precipitaciones para cada mes del año, así como el valor anualizado, habiéndose obtenido estos valores a partir de los valores medios de los puntos contenidos dentro de cada radio o departamento en las imágenes ‘rásters’ ofrecidas en el Atlas.</p>
<p><a href="https://mapa.poblaciones.org/map/167401">VER MAPA</a></p>', 'pages/wp_7428a0af878b.png', 'P', '2023-06-28', 167401, '2023-06-28 08:11:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/06/28/elevacion-precipitaciones-y-temperaturas', '/content/novedades/elevacion-precipitaciones-y-temperaturas');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Registro Nacional de Comedores y Merenderos Comunitarios (ReNaCoM)', 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom', NULL, '<p>La importancia del acceso a la alimentación ha sido reconocida en Argentina en su marco normativo, particularmente con la Ley 25.724 del "Programa Nacional de Nutrición y Alimentación" (2003). En ella, el derecho a la alimentación se destaca como fundamental para el desarrollo humano integral.</p>
<p>Los comedores y merenderos, en su mayoría impulsados por organizaciones civiles y colectivos barriales, cumplen un rol fundamental en aminorar las brechas en el cumplimiento de este derecho esencial, ofreciendo no solo alimentos, sino en muchos casos también contención y socialización.</p>
<p>En este marco, el Ministerio de Desarrollo Social de la Nación anunció en 2020 la creación del Registro Nacional de Comedores y Merenderos (ReNaCom). </p>
<figure><a href="https://mapa.poblaciones.org/map/173801/#/@-34.969792,-64.602781,6z/l=390501!v0!w0,0,0"><img src="/media/pages/wp_83f22c1d3008.png" alt=""></a></figure>
<p>En esta publicación se presentan la información producida por dicho registro, a partir de un trabajo de georreferenciación realizada para la cartografía a partir de las información de domicilio facilitada en el registro.</p>
<p><a href="https://mapa.poblaciones.org/map/173801">VER MAPA</a></p>', 'pages/wp_0a0595959527.png', 'P', '2023-08-22', 173801, '2023-08-22 08:10:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/08/22/registro-nacional-de-comedores-y-merenderos-comunitarios-renacom', '/content/novedades/registro-nacional-de-comedores-y-merenderos-comunitarios-renacom');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Zonas inundables', 'zonas-inundables', NULL, '<p>Se publica información referida a la presencia de inundaciones en la totalidad del<br>territorio a partir de las respuestas obtenidas en censos de población. Los datos provienen de los censos de población de la Argentina de los años 2001 y 2010. En estos relevamientos se incluyeron ítems a nivel de segmento censal para evaluar si la zona podía considerarse como inundable (en el caso de 2001) y si<br>había tenido inundaciones en los últimos 5 años (en el caso del censo 2010).</p>
<figure><a href="https://mapa.poblaciones.org/map/160301/#/@-29.884816,-64.114345,5z/l=390701!v1!w0"><img src="/media/pages/wp_464231198da8.png" alt=""></a></figure>
<p>Se presentan como zonas inundables los radios con 70% o más de respuestas<br>afirmativas en sus carátulas de segmento, agrupándose en tres niveles:<br>- Leve: comprende aquellos radios que poseen entre el 70% y 80% de respuestas<br>positivas.<br>- Moderada: involucra los radios censales en donde se encuentran entre un 80% y<br>un 90% de respuestas afirmativas.<br>- Crítica: son aquellos radios donde las respuestas positivos totalizan entre el 90%<br>y el total de respuestas.</p>
<p><a href="https://mapa.poblaciones.org/map/160301">VER MAPA</a></p>', 'pages/wp_90dc83461deb.jpg', 'P', '2023-08-25', 160301, '2023-08-25 08:19:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/08/25/zonas-inundables', '/content/novedades/zonas-inundables');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Transporte público', 'redes-de-transporte-publico', NULL, '<p>Cartografía sobre redes y usos del transporte público en ciudades argentinas<br>elaborada con datos sobre transacciones de pago mediante el Sistema Único de<br>Boleto Electrónico (SUBE).</p>
<p>A partir de los 12,7 millones de viajes realizados en el país el día 17 de noviembre de 2021, se realizó un mapa que permite observar las ubicaciones en la que el Sistema SUBE registró actividad en esa fecha.</p>
<figure><a href="https://mapa.poblaciones.org/map/130201/#/@-38.003675,-57.61694,12z&amp;r19163/l=293601!v0!w0,0,0,0;293101!v0!w0,0,0,0"><img src="/media/pages/wp_922ae08f3a1c.jpg" alt=""></a></figure>
<p>El mapa permite identificar líneas en servicio en las ciudades con SUBE de colectivos, trenes y subterráneos, incluyendo sus denominaciones, así como información de su uso diario según franja horaria, por punto y por radio censal.  </p>
<p><a href="https://mapa.poblaciones.org/map/130201">VER MAPA</a></p>', 'pages/wp_cdec22871342.jpg', 'P', '2023-10-17', 130201, '2023-10-17 09:05:55');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/10/17/redes-de-transporte-publico', '/content/novedades/redes-de-transporte-publico');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Comedores y merenderos comunitarios Libres del Sur', 'comedores-y-merenderos-comunitarios-libres-del-sur', NULL, '<p>La Cartografía confeccionada representa comedores y merenderos comunitarios relevados a partir del trabajo llevado a cabo por el Instituto de Investigación Social Económica y Política Ciudadana (ISEPCi) de Libres del Sur, en el marco de la elaboración su Informe Nacional del Indicador Barrial de Situación Nutricional (IBSN, 2022).</p>
<figure><a href="https://mapa.poblaciones.org/map/174601/#/@-39.25604,-63.149414,0z/l=393801!v0!w0"><img src="/media/pages/wp_87cb6cc96103.png" alt=""></a></figure>
<p>La presente cartografía cuenta con el nombre de cada comedor o merendero junto con datos adicionales de su localización como dirección, localidad, municipio, provincia y datos de latitud/longitud. </p>
<p><a href="https://mapa.poblaciones.org/map/174601">VER MAPA</a></p>', 'pages/wp_c3a3caf2e4c8.png', 'P', '2023-12-13', 174601, '2023-12-13 10:00:27');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/12/13/comedores-y-merenderos-comunitarios-libres-del-sur', '/content/novedades/comedores-y-merenderos-comunitarios-libres-del-sur');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Registro Nacional de Barrios Populares (RENABAP, 2023)', 'registro-nacional-de-barrios-populares-renabap-2023', NULL, '<p>Este mapa representa la totalidad de los Barrios Populares del Registro Nacional de Barrios Populares (RENABAP), actualizado según Decreto 573/2023 (<a href="https://www.boletinoficial.gob.ar/detalleAviso/primera/297638/20231102">link</a>). Los Barrios Populares se definen como villas, asentamientos y urbanizaciones informales, originados por estrategias de ocupación del suelo, con grados variables de precariedad, hacinamiento y tenencia irregular del suelo.</p>
<p>El RENABAP se enfoca en registrar este tipo de hábitat popular, abarcando las iniciativas de autoproducción de tierra urbana y vivienda, e incluye áreas donde el Estado puede intervenir a través de acciones de regularización.</p>
<figure><a href="https://mapa.poblaciones.org/map/191801/#/@-34.64767,-58.336029,10z,rn&amp;l1980/l=280001!v1!w0,0,0,0,0;265801!v1!i-1!w0,0,0,0"><img src="/media/pages/wp_533615bc88fb.jpg" alt=""></a></figure>
<p>La cartografía aquí presentada contiene: </p>
<ul>
<li>Nombre del barrio</li>
<li>Cantidad de familias</li>
<li>Año de creación</li>
<li>Década de creación</li>
<li>Clasificación (tipo de hábitat popular)</li>
<li>Situación dominial</li>
<li>Servicio de electricidad </li>
<li>Servicio de cloacas </li>
<li>Servicio de agua </li>
<li>Cocina</li>
<li>Localidad</li>
<li>Nro de Registro nacional (Conteo de Registro Nacional de Barrios Populares en Registro Nacional de Barrios Populares).</li>
</ul>
<p><a href="https://mapa.poblaciones.org/map/191801">VER MAPA</a></p>', 'pages/wp_53a03a9d676a.jpg', 'P', '2023-12-22', 191801, '2023-12-22 10:00:58');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/12/22/registro-nacional-de-barrios-populares-renabap-2023', '/content/novedades/registro-nacional-de-barrios-populares-renabap-2023');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Relevamiento de organizaciones sociales de la Red Argentina de Bancos de Alimentos (2021)', 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021', NULL, '<p>La Red Argentina de Bancos de Alimentos, creada en 2003, es una asociación sin fines de lucro dedicada a promover la seguridad alimentaria del país a través de la generación de una red de organizaciones que contribuyen en el rescate, almacenamiento, clasificación y distribución de alimentos aptos para consumo.</p>
<p>Los datos presentados, surgen del relevamiento de organizaciones que cumplen un rol fundamental para la Red, siendo estas las encargadas de proporcionar alimentos a quienes los necesiten.</p>
<p>Estas organizaciones cumplen un doble objetivo: la reducción del hambre y la malnutrición, y la prevención del desperdicio de aquellos alimentos que han perdido su valor comercial, contribuyendo a reducir la contaminación ambiental.</p>
<figure><a href="https://mapa.poblaciones.org/map/173401/#/@-38.200343,-55.371094,4z,rn/l=395201!v0!w0,0,0"><img src="/media/pages/wp_2b93d3d15615.png" alt=""></a></figure>
<p>La cartografía publicada contiene 3855 organizaciones e instituciones relevadas por la red, clasificadas por tipo de institución, tipo de servicio y formato de servicio que brindan.</p>
<p><a href="https://mapa.poblaciones.org/map/173401">VER MAPA</a></p>', 'pages/wp_25272848980b.png', 'P', '2024-03-27', 173401, '2024-03-27 10:34:39');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/03/27/relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021', '/content/novedades/relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Elecciones presidenciales (2019)', 'elecciones-presidenciales-2019', NULL, '<p>Esta cartografía presenta los resultados de las elecciones presidenciales generales del año 2019, agrupados por radio censal, departamento y provincia.</p>
<p>Como resultado de un trabajo de procesamiento conjunto entre LA NACIÓN Data y Poblaciones, se realizó una georreferenciación de los resultados electorales por punto votación, para luego distribuir dicha información en sus zonas próximas según radio censal.</p>
<figure><a href="https://mapa.poblaciones.org/map/166501/#/@-34.447944,-57.128906,5z/l=10301!v1!w0,0,0,0,0,0,0"><img src="/media/pages/wp_d83fc46d32d0.png" alt=""></a></figure>
<p>La cartografía contiene resultados tanto por partido político como por orientación política, en los niveles de radio censal, departamento y provincia.</p>
<p><a href="https://mapa.poblaciones.org/map/166501">VER MAPA</a></p>', 'pages/wp_106873838065.jpg', 'P', '2023-12-30', 166501, '2023-12-30 23:49:38');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/12/30/elecciones-presidenciales-2019', '/content/novedades/elecciones-presidenciales-2019');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Indicadores de vulnerabilidad para las infancias', 'indicadores-de-vulnerabilidad-para-las-infancias', NULL, '<p>El Observatorio de la Deuda Social Argentina informa que se encuentra disponible en soporte digital la cartografía “Indicadores de vulnerabilidad de las infancias”, desarrollada de forma conjunta con Sistemas Alimentarios Sostenibles (SAS).</p>
<p>En el marco de un proceso de largo plazo de creciente fragmentación social atravesado por múltiples heterogeneidades, resulta relevante disponer de diagnósticos anclados en la evidencia empírica que contemplen la dimensión espacial para visibilizar las realidades que atraviesa la estructura social y territorial argentina.</p>
<p>De esta forma, el trabajo que aquí presentamos abarca una serie de dimensiones relevantes a partir de las cuáles se pretende dar cuenta de la incidencia y la desigualdad en la distribución territorial de los factores de vulnerabilidad de la población infantil entre 0 y 5 años en la Argentina. Los principales aspectos tomados en consideración fueron el acceso a servicios domiciliarios, aspectos vinculados a las condiciones de la vivienda, carencias críticas (NBI, inseguridad alimentaria, pobreza crónica), aspectos de la composición familiar de sus hogares y mortalidad infantil.</p>
<p>La principal fuente de datos utilizada fue el Censo de Viviendas, Hogares y Personas de 2010, la información está disponible a nivel provincial, departamental y de radio censal. La información de mortalidad infantil se obtuvo a partir de los informes de la Dirección de Estadísticas e Información de la Salud (DEIS). La temporalidad que abarca la cartografía está asociada a la de las fuentes de datos los indicadores que dependen del Censo 2010 corresponden al año, el indicador mortalidad infantil corresponde a 2018, la estimación de pobreza crónica a 2018 al igual que la estimación de riesgo de inseguridad alimentaria.</p>
<p><a href="https://mapa.poblaciones.org/map/165201">https://mapa.poblaciones.org/map/165201</a></p>', 'pages/wp_b536167628f9.png', 'P', '2024-06-25', 165201, '2024-06-25 16:31:01');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/06/25/indicadores-de-vulnerabilidad-para-las-infancias', '/content/novedades/indicadores-de-vulnerabilidad-para-las-infancias');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Empleo y previsión social en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', NULL, '<p>Se presentan los datos publicados sobre empleo y seguridad social por INDEC del Censo Nacional de Población, Hogares y Viviendas del año 2022 organizadas en una selección de indicadores.</p>
<figure><a href="https://mapa.poblaciones.org/map/228601/#/@-33.433769,-59.359131,8z/l=328601!v2!a1!i2!x1!w0,0,0,0,0,0"><img src="/media/pages/wp_08b0ce4a190a.png" alt=""></a></figure>
<p>Estos incluyen los siguientes indicadores:</p>
<p><strong>Empleo y previsión social</strong></p>
<ul>
<li>Cobertura de salud
<ul>
<li> Obra social o prepaga (incluye PAMI)</li>
<li> Programas o planes estatales de salud</li>
<li> Sin cobertura de salud o plan estatal </li>
</ul>
</li>
<li>Tasa de actividad para varones y mujeres
<ul>
<li>Total (14 años o más)</li>
<li>14 a 17 años</li>
<li>18 a 29 años</li>
<li>30 a 49 años</li>
<li>50 a 64 años</li>
<li>65 años o más</li>
</ul>
</li>
<li>Tasa de empleo para varones y mujeres
<ul>
<li>Total (14 años o más)</li>
<li>14 a 17 años</li>
<li>18 a 29 años</li>
<li>30 a 49 años</li>
<li>50 a 64 años</li>
<li>65 años o más</li>
</ul>
</li>
<li>Tasa de desocupación para varones y mujeres
<ul>
<li>Total (14 años o más)</li>
<li>14 a 17 años</li>
<li>18 a 29 años</li>
<li>30 a 49 años</li>
<li>50 a 64 años</li>
<li>65 años o más</li>
</ul>
</li>
<li>Jubilaciones y pensiones
<ul>
<li> Personas que reciben jubilación (65 años y más) </li>
<li> Personas que reciben pensión (65 años y más)</li>
<li> Personas que reciben jubilación o pensión (65 años y más)</li>
<li> Personas que cobran pensión no contributiva</li>
</ul>
</li>
</ul>
<p>Los mismos están accesibles a nivel de radio, departamento y provincia para la totalidad del área de cobertura del Censo de población del año 2022 de la Argentina.</p>
<p>La información puede segmentarse por criterios político/administrativos -municipio, departamento, ciudad, barrio- y descargarse en diversos formatos para su análisis (Excel, CSV, Shapefile, SAV, Stata, R+).</p>
<p><a href="https://poblaciones.org/@259501">VER MAPA</a></p><p>', 'pages/wp_f7b50533ea77.png', 'P', '2024-11-11', 228601, '2024-11-11 08:25:20');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/11/empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/novedades/empleo-y-prevision-social-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Población en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', NULL, '<p>Se presentan los datos publicados por INDEC del Censo Nacional de Población, Hogares y Viviendas del año 2022 organizadas en una selección de indicadores. </p>
<figure><a href="https://mapa.poblaciones.org/map/229401/#/@-34.20847,-60.666504,6z/l=12201!v4!a2!l1!w0,0,0,0,0"><img src="/media/pages/wp_c5f97e8c61ca.png" alt=""></a></figure>
<p>Estos incluyen los siguientes indicadores:</p>
<p><strong>Población</strong></p>
<ul>
<li>Densidad de población
<ul>
<li>Población total (en hogares familiares). / km²</li>
<li>Población de 0 a 17 años. / km²</li>
<li>Población de 18 años y más. / km²</li>
<li>Población de 0 a 3 años. / km²</li>
<li>Población de 70 años y más. / km²</li>
</ul>
</li>
<li>Jefatura del hogar
<ul>
<li>Hogares con jefatura femenina</li>
<li>Hogares con jefe nacido en país limítrofe + Perú</li>
<li>Hogares con jefes con secundaria completa o más</li>
</ul>
</li>
<li>Niños/as y adolescentes por edad
<ul>
<li>Población de 0 a 17 años.</li>
<li>Población de 0 a 3 años.</li>
<li>Población de 4 a 5 años.</li>
<li>Población de 6 a 12 años.</li>
<li>Población de 13 a 17 años.</li>
</ul>
</li>
<li>Población adulta por edad
<ul>
<li>Población de 18 años y más.</li>
<li>Población de 18 a 29 años.</li>
<li>Población de 30 a 54 años.</li>
<li>Población de 55 a 69 años.</li>
<li>Población de 70 años y más.</li>
</ul>
</li>
<li>Tasa de feminidad
<ul>
<li>Mujeres de 0 a 17 años.</li>
<li>Mujeres de 18 a 29 años.</li>
<li>Mujeres de 30 a 54 años.</li>
<li>Mujeres de 55 a 69 años.</li>
<li>Mujeres de 70 años y más.</li>
</ul>
</li>
<li>Tipo de hogar
<ul>
<li>Hogares de parejas solas</li>
<li>Hogares de parejas con hijos</li>
<li>Hogares con hijos monoparentales</li>
<li>Hogares de parejas con hijos con otros integrantes</li>
<li>Hogares con hijos monoparentales con otros integrantes</li>
<li>Hogares multipersonales no familiares</li>
<li>Hogares de personas solas</li>
</ul>
</li>
<li>Tamaño de hogar
<ul>
<li> Hogares de 1 persona</li>
<li> Hogares de 2 personas</li>
<li> Hogares de 3 personas</li>
<li> Hogares de 4 personas</li>
<li> Hogares de 5 o más personas</li>
</ul>
</li>
</ul>
<p><strong>Fecundidad</strong></p>
<ul>
<li>Fecundidad por grupos de edad
<ul>
<li>Mujeres con 1 o más hijos nacidos vivos (14 a 49 años)</li>
<li>Mujeres con 1 o más hijos nacidos vivos (14 a 17 años)</li>
<li>Mujeres con 1 o más hijos nacidos vivos (18 a 29 años)</li>
<li>Mujeres con 1 o más hijos nacidos vivos (30 a 49 años)</li>
</ul>
</li>
</ul>
<ul>
<li>Tasa de nacimientos por mujer
<ul>
<li>Total de hijos nacidos vivos (mujeres de 14 a 49 años)</li>
<li>Total de hijos nacidos vivos (mujeres de 14 a 17 años)</li>
<li>Total de hijos nacidos vivos (mujeres de 18 a 29 años)</li>
<li>Total de hijos nacidos vivos (mujeres de 30 a 49 años)</li>
</ul>
</li>
</ul>
<p>Los mismos están accesibles a nivel de radio, departamento y provincia para la totalidad del área de cobertura del Censo de población del año 2022 de la Argentina.</p>
<p>La información puede segmentarse por criterios político/administrativos -municipio, departamento, ciudad, barrio- y descargarse en diversos formatos para su análisis (Excel, CSV, Shapefile, SAV, Stata, R+).</p>
<p><a href="https://poblaciones.org/@229401">VER MAPA</a></p><p>', 'pages/wp_e86dfd6ca9c3.png', 'P', '2024-11-13', 229401, '2024-11-13 08:25:19');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/13/poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/novedades/poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Educación en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', NULL, '<p>Se presentan los datos educativos publicados por INDEC del Censo Nacional de Población, Hogares y Viviendas del año 2022 organizadas en una selección de indicadores.</p>
<figure><a href="https://mapa.poblaciones.org/map/228501/#/@-33.193514,-59.622803,7z/l=8701!v3!a1!i3!w0,0,0,0,0,0"><img src="/media/pages/wp_58d71e13df4e.png" alt=""></a></figure>
<p>Estos incluyen los siguientes indicadores:</p>
<p><strong>Educación</strong></p>
<ul>
<li>Asistencia a educación formal
<ul>
<li>Población de 6 a 12 que asiste</li>
<li>Población de 13 a 17 sin secundaria completa que asiste</li>
<li>Población de 18 a 29 sin secundaria completa que asiste</li>
</ul>
</li>
<li>Jefes con secundaria completa o más
<ul>
<li>Hogares con jefes con secundaria completa o más</li>
</ul>
</li>
<li>Nivel educativo de la población
<ul>
<li>Población de 18 y más con primaria completa sin secundario completo</li>
<li>Población de 18 y más con primaria completa o más</li>
<li>Población de 18 y más con secundaria completa sin superior completo</li>
<li>Población de 18 y más con secundaria completa o más</li>
<li>Población de 18 y más con terciario completo</li>
<li>Población de 18 y más con universitario completo o más</li>
</ul>
</li>
<li>Nivel educativo de los jefes
<ul>
<li>Hogares con jefes con primaria completa o secundaria incompleto</li>
<li>Hogares con jefes con secundaria completa o superior incompleto</li>
<li>Hogares con jefes con terciaria completa</li>
<li>Hogares con jefes con universitaria completa</li>
</ul>
</li>
</ul>
<p>Los mismos están accesibles a nivel de radio, departamento y provincia para la totalidad del área de cobertura del Censo de población del año 2022 de la Argentina..</p>
<p>La información puede segmentarse por criterios político/administrativos -municipio, departamento, ciudad, barrio- y descargarse en diversos formatos para su análisis (Excel, CSV, Shapefile, SAV, Stata, R+).</p>
<p><a href="https://poblaciones.org/@228501">VER MAPA</a></p><p>', 'pages/wp_d090b4c6e5bf.jpg', 'P', '2024-11-12', 228501, '2024-11-12 08:05:21');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/12/educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/novedades/educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Hábitat y servicios en el Censo Nacional de Población, Hogares y Viviendas (2022)', 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', NULL, '<p>Se presentan los datos publicados por INDEC del Censo Nacional de Población, Hogares y Viviendas del año 2022 organizadas en una selección de indicadores. </p>
<figure><a href="https://mapa.poblaciones.org/map/229301/#/@-25.800941,-62.512207,7z/l=3401!v1,2!a1!w0"><img src="/media/pages/wp_9e964dec8172.png" alt=""></a></figure>
<p>Estos incluyen los siguientes indicadores:</p>
<p><strong>Hábitat</strong></p>
<ul>
<li>Calidad constructiva de la vivienda
<ul>
<li>Hogares sin piso tipo 1 (cerámica, baldosa, mosaico, mármol, madera, alfombrado)</li>
<li>Hogares sin cielorraso</li>
<li>Hogares sin cobertura de techo tipo 1 (Membrana, baldosa, losa o teja)</li>
</ul>
</li>
<li>Necesidades básicas insatisfechas (NBI)
<ul>
<li>Hogares con al menos un indicador NBI</li>
</ul>
</li>
<li>Disponibilidad de bienes
<ul>
<li>Hogares con computadora</li>
<li>Hogares con teléfono celular</li>
</ul>
</li>
<li>Hacinamiento
<ul>
<li>Hogares con hacinamiento (&gt;2 personas por cuarto)</li>
<li>Hogares con hacinamiento crítico (&gt; 3 personas por cuarto)</li>
</ul>
</li>
<li>Hogares con servicio doméstico sin retiro (con cama)
<ul>
<li>Hogares con una o más personas de servicio doméstico sin retiro (con cama)</li>
</ul>
</li>
<li>Tenencia de la vivienda
<ul>
<li>Hogares propietarios de la vivienda</li>
<li>Hogares inquilinos de la vivienda</li>
<li>Hogares ni propietarios ni inquilinos</li>
</ul>
</li>
</ul>
<p><strong>Servicios</strong></p>
<ul>
<li>Acceso a agua de red
<ul>
<li>Hogares sin agua para beber y cocinar proveniente de red pública</li>
<li>Hogares sin cañería de agua en la vivienda</li>
</ul>
</li>
<li>Acceso a gas de red
<ul>
<li>Hogares con garrafa o leña como combustible usado principalmente para cocinar</li>
</ul>
</li>
<li>Disposición de excretas
<ul>
<li>Hogares sin cloaca</li>
<li>Hogares sin sistema de botón, cadena o mochila para limpieza del inodoro.</li>
<li>Hogares con desagüe a hoyo o pozo ciego sin cámara</li>
</ul>
</li>
</ul>
<p>Los mismos están accesibles a nivel de radio, departamento y provincia para la totalidad del área de cobertura del Censo de población del año 2022 de la Argentina.</p>
<p>La información puede segmentarse por criterios político/administrativos -municipio, departamento, ciudad, barrio- y descargarse en diversos formatos para su análisis (Excel, CSV, Shapefile, SAV, Stata, R+).</p>
<p><a href="https://poblaciones.org/@229301">VER MAPA</a></p><p>', 'pages/wp_f218be7674c3.jpg', 'P', '2024-11-14', 229301, '2024-11-14 09:10:58');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/14/habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022', '/content/novedades/habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nuevas funciones disponibles en Poblaciones - v3.11', 'mejoras-disponibles-en-poblaciones-v3-11', NULL, '<p>A continuación puede verse un resumen de las mejoras disponibles en la versión 3.11.</p>
<ul>
<li><strong>Paneles flotantes</strong>. El visor fue rediseñado para asegurar que los paneles laterales no quiten visibilidad al mapa siempre que esto fuera posible. De esta forma, en lugar de extenderse como franjas hasta la parte inferior de la pantalla, se ajustan al contenido presentado.</li>
</ul>
<ul>
<li><strong>Exportación a Excel y metadatos en formato enriquecido</strong>. Las descargas en Excel incorporan formateo diferenciado en los títulos de columnas, para facilitar su lectura. La definición del resumen en metadatos permite dar formato al texto para mejorar la legibilidad del PDF de metadatos.</li>
</ul>
<ul>
<li><strong>Importación desde Excel o Csv para etiquetas de variables. </strong>Las etiquetas de valores de variables pueden ser incorporadas desde archivos externos, tomando listas de valor-descripción para su definición.<strong> </strong></li>
</ul>
<figure><img src="/media/pages/wp_5f1664fc028f.png" alt=""></figure>
<ul>
<li><strong>Exportación de diccionario</strong>. La plataforma genera en forma automática archivos Excel con los diccionarios de datos de las cartografías (nombres y etiquetas de las variables de los datasets).</li>
<li><strong>Estadísticas históricas</strong>. Las visitas recibidas en cada cartografía pueden verse agrupadas por mes o trimestre para el análisis estadístico de los visitantes.</li>
</ul>
<figure><img src="/media/pages/wp_b9e3e2606533.png" alt=""></figure>
<ul>
<li><strong>Compartir</strong>. Nuevas opciones para compartir la vista actual por WhatsApp, X, LinkedIn y Facebook. Más opciones de personalización para insertar los mapas en forma embebida en otras páginas.</li>
</ul>
<figure><img src="/media/pages/wp_431b5e241c43.png" alt=""></figure>
<figure><img src="/media/pages/wp_07e21a408c15.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_f24579df0c64.png', 'P', '2023-11-06', NULL, '2023-11-06 22:37:58');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2023/11/06/mejoras-disponibles-en-poblaciones-v3-11', '/content/novedades/mejoras-disponibles-en-poblaciones-v3-11');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Ajuste poblacional según información satelital', 'ajuste-poblacional-segun-informacion-satelital', NULL, '<p><strong>Poblaciones </strong>incorpora para la visualización de información de polígonos censales de nivel subprovincial de los censos de 2001, 2020 y 2022 (radios y departamentos) información satelital de luz nocturna. </p>
<p>Con apoyo en los archivos <em>raster</em> producidos por el proyecto WorldPop, se aplican en forma automática tonalidades diferenciadas para todos los indicadores pre-existentes basados en la cartografía censal de los años 2001, 2010 y 2022 (ajuste dasimétrico). El nivel de este ajuste puede ser configurado desde las opciones de visualización de cada indicador.</p>
<figure><img src="/media/pages/wp_0c28d971ac3d.png" alt=""></figure>
<p>El proyecto <strong>WorldPop </strong>estima a partir de datos satelitales de luz nocturna la ubicación de las zonas habitadas, ajustando las estimaciones de población a dichas regiones. A partir de la combinación de sus imágenes con las cartografías censales, se destacan las concentraciones de población con mayor detalle que el nivel de radio o departamento, combinando estas claves visuales con la información censal de dichos niveles.</p>
<p>Este ajuste dasimétrico automatizado está disponible en los indicadores públicos de la plataforma, y funciona de igual forma en los mapas creados por usuarios, con la sola condición de ser generados a partir de códigos censales (de departamentos o radios) de los censos del período 2001-2022. Se trata de una clave visual, que no modifica la información estadística ni las descargas de datos o polígonos.</p>
<ul>
<li>Para más información sobre el proyecto WorldPop, ver: <a href="http://www.ceur-conicet.gov.ar/novedad.php?novedad_id=168">https://www.worldpop.org/</a></li>
</ul>
<ul>
<li>Para ver un ejemplo de ajuste dasimétrico en Poblaciones: <a href="https://mapa.poblaciones.org/map/#/@-27.242113,-64.2865,8z/l=58701!v3!a1!gL!w0">[ Natalidad por departamento ]</a></li>
</ul>', 'pages/wp_59ef8d4b0cc2.png', 'P', '2024-11-01', NULL, '2024-11-01 23:21:12');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/01/ajuste-poblacional-segun-informacion-satelital', '/content/novedades/ajuste-poblacional-segun-informacion-satelital');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mejoras disponibles en Poblaciones - v4.02', 'mejoras-disponibles-en-poblaciones-v4-02', NULL, '<p>A continuación puede verse un resumen de las mejoras disponibles en la versión 4.02.</p>
<ul>
<li><strong>Selección múltiple. </strong>Presionando la tecla CTRL, es posible realizar selecciones múltiples para segmentar la información consultada. De esta forma, puede verse y descargarse la información estadística de grupos de zonas geográficas (ej. varias provincias, varios departamentos), sean de niveles iguales o de niveles heterogéneos (ej. dos partidos del conurbano bonaerense y un barrio de la Ciudad de Buenos Aires).</li>
</ul>
<ul>
<li><strong>Listados de cartografías</strong>. Más flexibilidad en el uso de cartografías de usuarios, para filtrar, ordenar y archivar los mapas realizados.</li>
</ul>
<figure><img src="/media/pages/wp_7d4c6b093f0c.png" alt=""></figure>
<ul>
<li><strong>Identificadores persistentes (arks). </strong> Los ARK son identificadores persistentes creados para evitar la pérdida de validez de referencias en internet a lo largo del tiempo. Al igual que los DOI, los ARK permiten que un recurso puede ser accedido por medio de una dirección independiente a su servidor de alojamiento actual. Poblaciones ofrece gratuitamente ARKs para las cartografías, dando un identificador corto y estable para referirlo, apoyado en la infraestructura de la ARK Alliance. Más información: <a href="https://arks.org/">https://arks.org/</a></li>
</ul>
<figure><img src="/media/pages/wp_ff92ce199990.png" alt=""></figure>
<ul>
<li><strong>Nuevas pantallas de registración e identificación</strong>. Para mejorar la usabilidad en el ingreso al sitio, se rediseñó el circuito de ingreso al sitio.</li>
</ul>
<figure><img src="/media/pages/wp_99cb265d74e9.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_9d576f354299.png', 'P', '2024-11-07', NULL, '2024-11-07 00:53:39');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2024/11/07/mejoras-disponibles-en-poblaciones-v4-02', '/content/novedades/mejoras-disponibles-en-poblaciones-v4-02');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mapa Educativo (2024)', 'mapa-educativo-2024', NULL, '<p>La cartografía presenta el listado de establecimientos educativos de nivel inicial, primario, secundario y superior de la Argentina. El mapa de establecimientos educativos de Poblaciones muestra la distribución y características de la oferta educativa nacional, tanto pública como privada. </p>
<p>Está orientada a facilitar la comprensión de la cobertura y la accesibilidad de los servicios educativos en las distintas jurisdicciones y municipios del país. </p>
<p>La información se actualiza utilizando datos del Mapa Interactivo de la Oferta Educativa del Ministerio de Capital Humano de la Nación. Además, se complementa con fuentes secundarias que enriquecen los datos básicos (ubicación, nombre y tipo de gestión) con información adicional sobre cada institución, como la cantidad de secciones, horarios de funcionamiento y recursos disponibles, entre ellos las bibliotecas. </p>
<p>A partir de 2024, incluye información de matrícula total por sexo para los establecimientos de nivel inicial, primario y secundario, así como también cantidad de egresados y secciones (cursos).</p>
<p><a href="https://mapa.poblaciones.org/map/225201">VER MAPA</a></p>', 'pages/wp_25ca4e7fee4f.png', 'P', '2025-02-19', 225201, '2025-02-19 15:14:18');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/02/19/mapa-educativo-2024', '/content/novedades/mapa-educativo-2024');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estadísticas Vitales (2021)', 'estadisticas-vitales-2021', NULL, '<p>La publicación presenta información de estadísticas vitales de la Argentina para el año 2021. Incluye totales de nacimientos y defunciones por grupo de edad, desagregados por departamento y provincia, continuando la serie ya disponible para los años 2005, 2010, 2015 y 2018. Estos indicadores son elaborados a partir de información suministrada por la Dirección de Estadísticas e Información de la Salud del Ministerio de Salud de la Nación. </p>
<p>Se ofrecen también estimaciones de población total por departamento y de cantidad de niños nacidos vivos en cada período.</p>
<p>Para la Ciudad de Buenos Aires, la información de los años 2005 y 2010 se encuentra desagregada por Circunscripción Electoral, mientras que la información correspondiente a los años 2015, 2018 y 2021 se presenta desagregada por Comuna.</p>
<p><a href="https://mapa.poblaciones.org/map/274101">VER MAPA</a></p>', 'pages/wp_bfd220f9ee8f.png', 'P', '2025-04-08', 274101, '2025-04-08 08:41:43');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/04/08/estadisticas-vitales-2021', '/content/novedades/estadisticas-vitales-2021');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Indicadores censales de fecundidad (1991-2022)', 'indicadores-censales-de-fecundidad-1991-2022', NULL, '<p>Esta cartografía presenta indicadores construidos a partir de los censos de población de Argentina comprendidos entre los años 1991 y 2022. Incluye información como la proporción de personas jóvenes que han tenido hijos y el promedio de hijos por mujer, entre otros.</p>
<p>La fecundidad es un fenómeno demográfico que refiere al número de hijos que tienen, en promedio, las personas a lo largo de su vida.  En Argentina, los niveles de fecundidad han experimentado una disminución sostenida en las últimas décadas, pero su comportamiento varía según regiones y contextos.</p>
<p>El objetivo de esta cartografía, es brindar una mirada detallada sobre cómo se expresa la fecundidad en distintas partes del país. Todos los datos pueden ser consultados y descargados para su análisis.</p>
<p><a href="https://mapa.poblaciones.org/map/229201">VER MAPA</a></p>', 'pages/wp_a13732c87fb3.png', 'P', '2025-04-29', 229201, '2025-04-29 12:41:41');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/04/29/indicadores-censales-de-fecundidad-1991-2022', '/content/novedades/indicadores-censales-de-fecundidad-1991-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Parques Nacionales de Argentina (2025)', 'parques-nacionales-de-argentina', NULL, '<p>La información contenida en esta cartografía proporciona acceso a los datos sobre la distribución, extensión y características de los Parques Nacionales de Argentina. Desde 1934, por medio de la Ley 12103/34, existe en Argentina una administración centralizada en el gobierno nacional de un conjunto de espacios establecidos como parques o reservas naturales.</p>
<p>La conservación de estos espacios se encuentra justificada por su belleza natural, por interés científico y por el aporte que su preservación representa a la biodiversidad nacional, ya que desempeñan un rol esencial en el equilibrio ambiental y en la historia natural.</p>
<p>La información presentada fue obtenida del Sistema de Información de Biodiversidad de la Administración de Parques Nacionales. Estos datos incluyen la delimitación de la área correspondiente a cada parque, su nombre, superficie, año de creación, ley asociada, así como la ecorregión y la región a la que pertenece.</p>
<p><a href="https://mapa.poblaciones.org/map/276501">VER MAPA</a></p>', 'pages/wp_8a5235bb52e9.png', 'P', '2025-04-29', 276501, '2025-04-29 09:17:24');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/04/29/parques-nacionales-de-argentina', '/content/novedades/parques-nacionales-de-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mapa de pueblos indígenas, lenguas y educación intercultural en Argentina', 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', NULL, '<p>La presencia de pueblos indígenas en Argentina forma parte central de la historia y el presente del país. Esta cartografía temática ofrece información georreferenciada sobre los principales pueblos indígenas que habitan el territorio nacional, sus lenguas, y la presencia de educación intercultural bilingüe. El objetivo es facilitar un panorama organizado de datos que, en su conjunto, permiten dimensionar aspectos culturales, lingüísticos y educativos que a menudo no se encuentran sistematizados de manera accesible.</p>
<p>El mapa incluye información sobre la localización de comunidades (según el listado de comunidades indígenas del INAI), la distribución de las lenguas indígenas reconocidas (por elaboración propia, resultados de Pruebas Aprender y Censo 2022), los pueblos según su adscripción en relevamientos censales recientes (Censos 2010 y 2022), y la ubicación y matrícula de establecimientos con educación intercultural bilingüe (Relevamiento de Establecimientos Educativos 2021 y 2024).</p>
<figure><a href="https://mapa.poblaciones.org/map/81801/#/@-35.900523,-51.811523,5z,rn/l=416601!v0!d1!w0;218701!v1!w0"><img src="/media/pages/wp_a513e9090c7c.png" alt=""></a></figure>
<p>Para cada lengua, se ofrece una ficha con información complementaria sobre su familia lingüística, características de la población hablante y zonas de mayor influencia. Esta ficha ofrece también referencias para buscar más información y links al registro oral de ''cómo suena'':</p>
<figure><img src="/media/pages/wp_b3fe77d98a97.png" alt=""></figure>
<p>Se trata de un trabajo de colaboración entre el el Instituto de Geografía, Historia y Ciencias Sociales (Universidad del Centro de la Provincia de Buenos Aires y CONICET), el Instituto Nacional de Antropología y Pensamiento Latinoamericano, el Instituto Superior de Estudios Sociales (Universidad de Tucumán y CONICET), el Instituto de Lingüística (Universidad de Buenos Aires), y más de 20 especialistas de todo el país que permitieron la construcción y validación de la información ofrecida.</p>
<p>A través de estas diversas capas temáticas, se busca aportar al conocimiento sobre la diversidad cultural y lingüística del país, permitiendo explorar múltiples dimensiones: territoriales, educativas, lingüísticas e institucionales. La información puede ser consultada en línea y también descargada en formatos abiertos, lo que permite su uso tanto en ámbitos educativos como de investigación, gestión o participación comunitaria.</p>
<p><a href="https://poblaciones.org/@81801">VER MAPA</a></p>
<p>Imagen de portada: Emilio Haro Galli, 2023, Mural de la resistencia. Más información: <a href="https://mediosindigenas.ub.edu/borraron-el-mural-de-la-resistencia-memoria-de-la-lucha-indigena-en-jujuy-argentina/">https://mediosindigenas.ub.edu/borraron-el-mural-de-la-resistencia-memoria-de-la-lucha-indigena-en-jujuy-argentina/</a>. </p>', 'pages/wp_b7f48a6ef45d.jpg', 'P', '2025-05-28', 81801, '2025-05-28 00:36:21');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/05/28/mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', '/content/novedades/mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mortalidad Infantil (2021)', 'mortalidad-infantil-2021', NULL, '<p>Esta publicación presenta información de natalidad y mortalidad por departamento y provincia (por domicilio declarado) para el año 2021, continuando la serie ya disponible para los años 2005, 2010, 2015 y 2018. La cartografía se encuentra elaborada a partir de datos del Ministerio de Salud, información de mortalidad infantil por departamento y provincia, según domicilio declarado para los años 2005, 2010, 2015, 2018 y 2021.</p>
<p>Para la Ciudad de Buenos Aires, la información de los años 2005 y 2010 se encuentra desagregada por Circunscripción Electoral, mientras que la información correspondiente a los años 2015, 2018 y 2021 se presenta desagregada por Comuna.</p>
<p>Complementariamente a los valores de mortalidad infantil se incluye la cantidad de niños nacidos vivos en cada período. Las tablas ofrecen también información de mortalidad general y la cantidad de población estimada según proyecciones por departamento y provincia realizadas por INDEC.</p>
<p><a href="https://poblaciones.org/@275701">VER MAPA</a></p>', 'pages/wp_3f7cb71dd414.png', 'P', '2025-07-21', 275701, '2025-07-21 16:23:23');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/07/21/mortalidad-infantil-2021', '/content/novedades/mortalidad-infantil-2021');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Presentación: Mapa de pueblos indígenas, lenguas y educación intercultural en Argentina', 'presentacion-mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', NULL, '<p>El pasado 15 de julio de 2025, el Instituto de Lingüística de la Facultad de Filosofía y Letras (UBA) organizó y transmitió la presentación del <a href="https://mapa.poblaciones.org/map/81801">Mapa de pueblos indígenas, lenguas y educación intercultural en Argentina</a>, publicado en nuestra plataforma.</p>
<p>Durante el encuentro, los autores del mapa —Fernando Longhi, Ana Carolina Hecht, Paola Cúneo y Pablo De Grande— mostraron su proceso de elaboración, destacando el contexto en que fue desarrollado, retomando antecedentes de cartografías lingüísticas en América Latina, las fuentes y especialistas consultados, y las decisiones técnicas y conceptuales que le dieron forma.</p>
<figure><a href="https://youtu.be/i8mdsnjVCbI"><img src="/media/pages/wp_6c7cc84dc9dc.png" alt=""></a></figure>
<p>La presentación incluyó una interacción en vivo con la cartografía, abordando la ubicación de comunidades indígenas reconocidas, la distribución y situación sociolingüística, y la oferta de establecimientos educativos con Educación Intercultural Bilingüe (EIB). También, se debatieron los desafíos de mapear la diversidad lingüística, así como la construcción social y conceptual de las categorías de “lengua” y “hablante”, y los límites entre dialectos y variedades.</p>
<p>Para poder ver la presentación completa, visitar el link: <a href="https://youtu.be/i8mdsnjVCbI">https://youtu.be/i8mdsnjVCbI</a>.    </p>', 'pages/wp_fd2278d06ffd.png', 'P', '2025-07-21', 81801, '2025-07-21 16:19:11');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/07/21/presentacion-mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina', '/content/novedades/presentacion-mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Elecciones presidenciales (2023)', 'elecciones-presidenciales-2023', NULL, '<p>Esta cartografía presenta los resultados de las elecciones presidenciales del año 2023, agrupados por radio censal, departamento y provincia.</p>
<p>Este trabajo, es resultado del procesamiento conjunto entre La Nación Data y Poblaciones. Se realizó una georreferenciación de los resultados electorales por punto de votación, para luego distribuir dicha información en sus zonas próximas según radio censal.</p>
<figure><a href="https://mapa.poblaciones.org/map/263401/l-hojg6z4pykey3rhx/#/@-37.175127,-51.677937,4z/l=10401!v1!w0,0,0"><img src="/media/pages/wp_79feb8581078.png" alt=""></a></figure>
<p>La cartografía contiene resultados tanto por partido político como por orientación política comparable para la elección general y para el ballotage.</p>
<p><a href="https://mapa.poblaciones.org/map/263401">Ver Mapa</a></p>', 'pages/wp_106873838065.jpg', 'P', '2025-08-19', 263401, '2025-08-19 11:31:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/08/19/elecciones-presidenciales-2023', '/content/novedades/elecciones-presidenciales-2023');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Basurales, rellenos sanitarios y plantas de tratamiento', 'basurales-rellenos-sanitarios-y-plantas-de-tratamiento', NULL, '<p>Esta cartografía pone a disposición la ubicación de basurales, rellenos sanitarios y plantas de tratamiento en el territorio nacional, a partir de información proveniente del Mapa Federal de Basurales a Cielo Abierto llevado a cabo por el Ministerio de Ambiente y Desarrollo Sostenible de la Nación durante el año 2023 en el marco del Plan Federal de Erradicación de Basurales a Cielo Abierto y la Ley N° 25.916 de Gestión Integral de Residuos Domiciliarios, que establece presupuestos mínimos para la gestión responsable de residuos y prohíbe prácticas que impliquen riesgos ambientales o sanitarios.</p>
<p>Para esta cartografía, se procesaron los datos del Mapa Federal de Basurales a Cielo Abierto, extrayendo aquellas entidades clasificadas como basurales, rellenos sanitarios y plantas de tratamiento. </p>
<p>Dicho relevamiento, formó parte de la iniciativa Argentina Recicla, que buscó visibilizar y fortalecer la Gestión Integral e Inclusiva de Residuos Sólidos Urbanos (GIRSU) en todo el país. Los datos disponibles permiten identificar y georreferenciar los principales sitios de disposición de residuos, especialmente basurales a cielo abierto.</p>
<figure><a href="https://mapa.poblaciones.org/map/286401/l-h4vtkl3vp49ocbet/#/@-35.941421,-56.953125,4z,h&amp;r7314/l=561101!v0!w0"><img src="/media/pages/wp_aa3aef7ee52d.png" alt=""></a></figure>
<p><a href="https://mapa.poblaciones.org/map/286401/l-h4vtkl3vp49ocbet">Ver Mapa</a></p>', 'pages/wp_cb009780222a.jpg', 'P', '2025-09-04', 286401, '2025-09-04 11:07:27');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/09/04/basurales-rellenos-sanitarios-y-plantas-de-tratamiento', '/content/novedades/basurales-rellenos-sanitarios-y-plantas-de-tratamiento');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Áreas desmontadas en el Chaco Seco argentino (1976-2023)', 'areas-desmontadas-en-el-chaco-seco-argentino-1976-2023', NULL, '<p>El <strong>Chaco Seco</strong> es una de las regiones más afectadas por el avance de la frontera agropecuaria en Argentina. La expansión de la agricultura y la ganadería ha implicado desmontes masivos, degradación del suelo y pérdida de funciones ambientales clave, comprometiendo la biodiversidad y la vida de comunidades locales.</p>
<p>A partir de los datasets publicados por el <a href="https://lart.agro.uba.ar/monitoreo-de-desmonte/">Monitoreo de Deforestación en el Chaco Seco</a> se muestra en la cartografía la superficie natural desmontada en el Chaco Seco argentino entre 1976 y 2023. Se presentan dos indicadores: (1) el porcentaje de la superficie natural inicial transformada en cada departamento por períodos de diez años; y (2) las áreas desmontadas aproximadas por grupos de lotes.</p>
<figure><a href="https://mapa.poblaciones.org/map/221701/#/@-28.838224,-61.523438,6z/l=476101!v3!tH!w0;575001!v0!i-1!w0"><img src="/media/pages/wp_f901154aa58e.jpg" alt=""></a></figure>
<p><a href="https://mapa.poblaciones.org/map/221701/#/@-27.966571,-63.544922,6z/l=575001!v0!w0">Ver Mapa</a></p>', 'pages/wp_6655b5cc2549.png', 'P', '2025-11-18', 221701, '2025-11-18 08:33:24');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/18/areas-desmontadas-en-el-chaco-seco-argentino-1976-2023', '/content/novedades/areas-desmontadas-en-el-chaco-seco-argentino-1976-2023');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Dispositivos de la Red SEDRONAR', 'dispositivos-de-la-red-sedronar', NULL, '<p>Esta cartografía presenta la distribución territorial de los distintos dispositivos de la red Sedronar: los Centros de Atención Inmediata (CAI), los Dispositivos Territoriales Comunitarios (DTC) y las Instituciones Conveniadas (IC). En conjunto, conforman una red de atención, acompañamiento y tratamiento frente a los consumos problemáticos de sustancias, basada en un enfoque integral, comunitario y de restitución de derechos.</p>
<figure><a href="https://mapa.poblaciones.org/map/297701/#/@-34.786824,-58.270111,10z/l=554201!v0!w0"><img src="/media/pages/wp_0e7715fa8746.jpg" alt=""></a></figure>
<p><a href="https://poblaciones.org/@297701">Ver Mapa</a></p>', 'pages/wp_5d4cdb0b8c6a.jpg', 'P', '2025-11-13', 297701, '2025-11-13 09:16:41');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/13/dispositivos-de-la-red-sedronar', '/content/novedades/dispositivos-de-la-red-sedronar');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Poblaciones como herramienta para la enseñanza: encuentro con carreras de Geografía e Historia en Tandil', 'poblaciones-como-herramienta-para-la-ensenanza-encuentro-con-carreras-de-geografia-e-historia-en-tandil', NULL, '<p>El pasado martes 28 de octubre se realizó un encuentro sobre el uso de la plataforma Poblaciones en el Instituto Superior de Formación Docente y Técnica N°10 “Dr. Osvaldo Zarini”, de la ciudad de Tandil. La actividad fue coordinada por Sandra Mordentti, docente de la carrera de Geografía (UNCPBA-FCH), y estuvo dirigida a estudiantes y docentes de las carreras de Geografía e Historia.</p>
<figure><img src="/media/pages/wp_bb81e6861972.jpeg" alt=""></figure>
<p>La actividad estuvo dirigida a estudiantes y docentes de las carreras de Geografía e Historia, y se desarrolló en el marco de un espacio de intercambio y reflexión sobre el uso de herramientas digitales en la enseñanza. Durante la jornada se presentó la plataforma Poblaciones como una herramienta colaborativa que facilita el acceso, la visualización y el análisis de datos abiertos con enfoque espacial.</p>
<p>El encuentro propició un intercambio en torno a las posibilidades de aplicación de la plataforma en contextos educativos, destacando su potencial para trabajar contenidos vinculados con la realidad social y territorial desde una perspectiva interdisciplinaria.</p>', 'pages/wp_3aed2e825ecf.png', 'P', '2025-11-18', NULL, '2025-11-18 08:33:47');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/18/poblaciones-como-herramienta-para-la-ensenanza-encuentro-con-carreras-de-geografia-e-historia-en-tandil', '/content/novedades/poblaciones-como-herramienta-para-la-ensenanza-encuentro-con-carreras-de-geografia-e-historia-en-tandil');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Actualización establecimientos de salud (2025)', 'actualizacion-establecimientos-de-salud-2025', NULL, '<p>Esta cartografía presenta los listados de establecimientos elaborados a partir de los registros nacionales del Ministerio de Salud: el Registro Federal de Establecimientos de Salud (REFES) y el Registro Federal de Farmacias (REFAR). Reúne información sobre hospitales y centros de salud con y sin internación, farmacias y otros establecimientos de diagnóstico y tratamiento, georreferenciados a partir de los datos provistos por el Sistema Integrado de Información Sanitaria Argentino (SISA).</p>
<p>A los establecimientos que no contaban con datos de latitud y longitud en los registros oficiales se les asignaron coordenadas mediante un proceso de vinculación con bases cartográficas o series previas de establecimientos elaboradas por el equipo de Poblaciones.</p>
<p>La cantidad de casos georreferenciados por tipo de establecimiento fue:</p>
<ul>
<li>3.951 establecimientos de salud con internación</li>
</ul>
<ul>
<li>25.808 establecimientos de salud sin internación</li>
</ul>
<ul>
<li>3.343 establecimientos de salud complementarios</li>
</ul>
<ul>
<li>14.179 farmacias</li>
</ul>
<p><a href="https://poblaciones.org/@311101">Ver Mapa</a></p>', 'pages/wp_8189bd80a753.jpg', 'P', '2025-11-20', 311101, '2025-11-20 12:56:49');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/20/actualizacion-establecimientos-de-salud-2025', '/content/novedades/actualizacion-establecimientos-de-salud-2025');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Organización territorial del sistema judicial argentino', 'organizacion-territorial-del-sistema-judicial-argentino', NULL, '<p>Se incorporan a Poblaciones delimitaciones relativas a la organización territorial del sistema judicial en sus niveles <strong>nacional y jurisdiccional</strong>.</p>
<p>A nivel nacional, se presenta el mapa de <strong>regiones judiciales</strong>, según información facilitada por el Consejo de la Magistratura de la Nación. Estas 16 regiones permiten identificar territorialmente las zonas de organización de la justicia nacional. Gracias a esta incorporación, los indicadores disponibles en la plataforma pueden segmentarse para cualquiera de estas regiones:</p>
<figure><img src="/media/pages/wp_4a1e44bb6da8.png" alt=""></figure>
<p>A nivel <strong>provincial</strong>, se presenta el mapa de <strong>circunscripciones judiciales</strong> para la totalidad de jurisdicciones del país (137 circunscripciones). Sin existir una fuente oficial que ofrezca esta información, se procedió al rastreo para cada provincia y para la Ciudad de Buenos Aires de los criterios de regionalización y límites territoriales sus sistemas judiciales. Según la jurisdicción, estas delimitaciones adoptan distintas denominaciones: circunscripciones, departamentos, jurisdicciones, distritos, zonas, entre otras. Para reconstruirlas se utilizaron como fuente leyes orgánicas provinciales, mapas online y visores web provinciales, conservando la denominación definida en cada caso.</p>
<figure><img src="/media/pages/wp_a6346b30c450.png" alt=""></figure>
<p>Es posible acceder a los mapas de Regiones y de Circunscripciones judiciales agregándolos al mapa mediante el botón “Agregar (+)” → “Delimitaciones”.</p>
<figure><img src="/media/pages/wp_4bf0737f1f05.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/#/@-36.61514,-56.777344,4z/l=20!tb">Ver Regiones judiciales</a></p>
<p><a href="https://mapa.poblaciones.org/map/#/@-36.61514,-56.777344,4z/l=21!tb!d0">Ver Circunscripciones judiciales</a></p>', 'pages/wp_32b96078ceb4.png', 'P', '2025-12-16', NULL, '2025-12-16 12:04:52');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/12/16/organizacion-territorial-del-sistema-judicial-argentino', '/content/novedades/organizacion-territorial-del-sistema-judicial-argentino');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Municipios y otras formas de gobiernos locales (2022)', 'municipios-y-otras-formas-de-gobiernos-locales-2022', NULL, '<p>Se incorporaron a Poblaciones las delimitaciones de Municipios y otras formas de gobiernos locales (2022), disponibles para su acceso directo desde el visor. </p>
<p>Estas delimitaciones integran las categorías de gobiernos locales reconocidas oficialmente por las jurisdicciones provinciales, conforme a la clasificación adoptada por la Resolución 144/2022 del Instituto Nacional de Estadísticas y Censos (INDEC). Los gobiernos locales constituyen áreas territoriales político-administrativas regidas por un gobierno creado conforme al régimen municipal establecido por cada provincia o por la Ciudad Autónoma de Buenos Aires, en acuerdo con los artículos 5 y 123 de la Constitución Nacional. </p>
<p>Los gobiernos locales representan el primer nivel de gobierno territorial y presentan una notable diversidad institucional entre jurisdicciones, existiendo municipios, comunas, comunas rurales, comisiones de fomento, comisiones municipales y juntas de gobierno.</p>
<figure><a href="https://mapa.poblaciones.org/map/#/@-33.916057,-66.137695,7z&amp;r11916/l=2!tb!a1!v0!w1!c9F0500!d0;4!tb!a1!v0!w1!c9F0500!d0;19!tb!w1!c808900!d0"><img src="/media/pages/wp_e05ecfa22220.png" alt=""></a></figure>
<p>Para agregarlas desde el mapa, utilizar el botón “Agregar (+)” → “Delimitaciones”. </p>
<figure><img src="/media/pages/wp_f7f7a8a0c303.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/#/@-35.449052,-55.634766,4z/l=2!tb!a1!d0">Ver Municipios</a></p>
<p><a href="https://mapa.poblaciones.org/map/#/@-35.449052,-55.634766,4z/l=19!tb!d0">Ver Gobiernos locales</a></p>', 'pages/wp_f7a0b7e95ee0.png', 'P', '2025-12-22', NULL, '2025-12-22 10:26:36');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/12/22/municipios-y-otras-formas-de-gobiernos-locales-2022', '/content/novedades/municipios-y-otras-formas-de-gobiernos-locales-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Localidades (2022)', 'localidades-2022', NULL, '<p>Se incorporaron a Poblaciones las delimitaciones de Localidades (2022), disponibles para su acceso directo desde el visor. </p>
<p>A partir de la publicación del Instituto Nacional de Estadísticas y Censos de Argentina (INDEC) de los límites y nombres de las localidades del país identificadas para el Censo Nacional de Poblaciones, Hogares y Viviendas del año 2022, se presenta la actualización de las localidades del país.  </p>
<p>Las localidades refieren a subdivisiones del territorio de uso corriente, usualmente sin autonomía política ni uso administrativo sistemático. Pueden referir a ciudades, pueblos o pequeños asentamientos, y se caracterizan por ser asentamientos continuos de población.   </p>
<p>Además de accederse a cualquier localidad desde el buscador, o haciendo clic en las etiquetas del mapa, pueden agregarse al mapa mediante el botón “Agregar (+)” → “Delimitaciones”.</p>
<figure><img src="/media/pages/wp_8ded8b648fb5.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/#/@-27.133804,-54.755859,4z/l=11!tb!a1!d0">Ver Localidades</a></p>', 'pages/wp_dad9b6b6f531.png', 'P', '2026-09-22', NULL, '2026-09-22 09:59:20');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/22/localidades-2022', '/content/novedades/localidades-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Corrección en indicadores de nivel educativo del Censo 2022', 'correccion-en-indicadores-de-nivel-educativo-del-censo-2022', NULL, '<p>Informamos que se realizó una corrección en los valores de indicadores de nivel educativo publicados en poblaciones.org, elaborados a partir del Censo Nacional de Población, Hogares y Viviendas 2022. La actualización afecta a 20 variables (14 de población y 6 de hogares) vinculadas al nivel educativo alcanzado por distintas franjas etarias y por jefes/as y cónyuges de hogar.</p>
<p>En la mayor parte de los casos, las diferencias entre los valores anteriores y los actuales son inferiores a 2 puntos porcentuales a nivel jurisdiccional. Sin embargo, dos variables presentaron variaciones de mayor magnitud: <em>Población de 18 y más con primaria incompleta o menos</em> y <em>Hogares con jefes con secundaria completa o superior incompleto</em>, con diferencias que superaron los 5 y 9 puntos porcentuales en algunas jurisdicciones. Los valores se encuentran corregidos en la información disponible online desde el 28/3/26.</p>
<p><strong>Origen del incidente</strong><br>Al construir los indicadores en diciembre de 2024 a partir de la versión web de REDATAM publicada por INDEC, se utilizó la variable <em>Años de Escolaridad Completos </em>(AESC). El diccionario de datos indicaba que el valor 100 correspondía a los casos sin información. Con base en esa documentación, el procesamiento excluyó los registros con valor 100 y consideró válidos a los demás.</p>
<p>En febrero de 2026, al realizar una extracción a partir de otras variables, se detectaron diferencias con los valores producidos en 2024. La revisión del proceso permitió constatar que, tanto en la base de datos web como en la base de datos de escritorio en formato RedatamX, los casos sin información están codificados con el valor 99 en lugar de 100, como indicaba el diccionario descargable. Esto provocó que los casos "sin dato" quedaran incorrectamente incluidas en las categorías superiores de nivel educativo.</p>
<p>Adicionalmente, se identificó que la variable AESC también toma el valor 99 (sin dato) cuando se conoce el nivel educativo alcanzado pero no el año de cursada. Esta imputación de "sin dato" para indicadores donde resultaba suficiente saber que la persona superó cierto nivel (como en jefes/as de hogar con secundario completo o más) generaba subregistros, ya que por ejemplo alguien con universitaria incompleto (año de carrera no informado) puede ser clasificado como "secundario completo", sin necesidad de arrastrar el "sin dato" de la variabla AESC. </p>
<p><strong>Resolución</strong><br>Una vez identificadas las discrepancias, se recalcularon los indicadores y variables afectados utilizando las variables básicas (asiste o no, en qué nivel, etc) de la base de datos REDATAM. Los nuevos conjuntos de datos reemplazaron a los anteriores en la totalidad de los niveles geográficos disponibles en la plataforma para el año 2022 (provincias, departamentos y radios censales) el 28 de marzo de 2026.</p>
<p><strong>Documentos disponibles</strong></p>
<p>Se pone a disposición el informe técnico con el detalle de indicadores afectados y sus valores a nivel jurisdiccional antes y después de la corrección.</p>
<p><a href="https://poblaciones.org/wp-content/uploads/2026/04/informe-2022.pdf">De Grande, Salvia (2026). Correccion en indicadores de nivel educativo, Censo 2022</a></p>
<p>Para facilitar la evaluación de las diferencias en áreas subprovinciales, se ponen a disposición en el pdf adjunto, archivos con información a nivel de radio, departamento y provincia, con valores previos y posteriores a la corrección.</p>
<figure><p>Indicadores de personas Indicadores de hogares </p><p><strong>Previo a la corrección</strong> <strong>Previo a la corrección</strong> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-provincias-2022-previo-a-correccion.xlsx">Indicadores por provincia</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-hogares-provincias-2022-previo-a-correccion.xlsx">Indicadores por provincia</a> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-departamentos-2022-previo-a-correccion.xlsx">Indicadores por departamento</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-hogares-departamentos-2022-previo-a-correccion.xlsx">Indicadores por departamento</a> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-radios-2022-previo-a-correccion.xlsx">Indicadores por radio</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-provincias-2022-previo-a-correccion.xlsx">Indicadores por radio</a> </p><p><strong>Corregidas</strong> <strong>Corregidas</strong> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-provincias-2022-corregida.xlsx">Indicadores por provincia</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-hogares-provincias-2022-corregida.xlsx">Indicadores por provincia</a> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-departamentos-2022-corregida.xlsx">Indicadores por departamento</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-hogares-departamentos-2022-corregida.xlsx">Indicadores por departamento</a> </p><p> <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-personas-radios-2022-corregida.xlsx">Indicadores por radio</a>  <a href="https://poblaciones.org/wp-content/uploads/2026/04/indicadores-de-hogares-radios-2022-corregida.xlsx">Indicadores por radio</a> </p></figure>
<p><a href="https://mapa.poblaciones.org/map/228501/#/@-37.315319,-59.157944,12z/l=8701!v3!a2!w0,0,0,0,0,0">Ver Mapa</a></p>', 'pages/wp_f39af6ae446d.png', 'P', '2026-04-15', 228501, '2026-04-15 09:58:37');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/04/15/correccion-en-indicadores-de-nivel-educativo-del-censo-2022', '/content/novedades/correccion-en-indicadores-de-nivel-educativo-del-censo-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Incorporación de relieve en el mapa', 'incorporacion-de-la-vista-de-relieve-en-poblaciones', NULL, '<p>Se encuentra disponible en Poblaciones la posibilidad de sombrear el mapa de calles según el relieve del terreno circundante. Esta vista fue elaborado utilizando el Modelo de Elevación Digital (DEM) con resolución de 30 metros publicado por el Instituto Geográfico Nacional (<a href="https://www.ign.gob.ar/content/nuevos-modelos-digitales-de-elevaciones-para-la-rep%C3%BAblica-argentina">link</a>), produciendo una imagen a nivel nacional de las diferentes elevaciones que presenta el territorio.</p>
<p>Esta nueva herramienta permite comprender mejor la relación entre el espacio físico y las dinámicas sociales y poblacionales del país, haciendo más visible la presencia de montañas, sierras y desniveles naturales. La incorporación del relieve busca mejorar la interpretación de la información disponible en la plataforma, aportando mayor contexto geográfico a los indicadores disponibles.</p>
<figure><a href="https://mapa.poblaciones.org/map/#/@-37.747708,-63.632813,4z/brne"><img src="/media/pages/wp_78ee08fd93cf.png" alt=""></a></figure>
<p>La funcionalidad se encuentra incorporada al mapa para todas las ciudades y regiones del país y puede activarse desde el botón de selección de mapa que se encuentra en la zona inferior izquierda del mapa, eligiendo la opción <strong>“Relieve”</strong>.</p>
<figure><img src="/media/pages/wp_29d3f312606c.png" alt=""></figure>
<p><a href="https://mapa.poblaciones.org/map/#/@-37.747708,-63.632813,4z/brne">Vista de Relieve</a></p>', 'pages/wp_fb6c91f2bd91.jpg', 'P', '2026-05-21', NULL, '2026-05-21 11:42:49');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/05/21/incorporacion-de-la-vista-de-relieve-en-poblaciones', '/content/novedades/incorporacion-de-la-vista-de-relieve-en-poblaciones');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estratificación y desigualdad social (2022)', 'estratificacion-y-desigualdad-social-2022', NULL, '<p>Se encuentra disponible la actualización de la cartografía "Estratificación y desigualdad social", elaborada a partir de la información del Censo Nacional de Población, Hogares y Vivienda 2022 de Argentina. </p>
<p>Esta nueva versión actualiza la clasificación socioeconómica de los radios censales del país realizada previamente sobre el censo 2010, incorporando la información relevada por el último censo nacional.</p>
<figure><a href="https://mapa.poblaciones.org/map/#/@-33.079107,-60.674401,11z/l=180701!v1!w0"><img src="/media/pages/wp_6c1d4dfa57c1.png" alt=""></a></figure>
<p>La clasificación permite identificar segmentos socioeconómicos mediante la categorización según características habitacionales y del capital socioeducativo de los hogares, con el propósito de representar territorialmente las condiciones de vida de la población a escala de radio censal. </p>
<figure><img src="/media/pages/wp_7c9c5a71d3a1.png" alt=""></figure>
<p>Para ello se aplicó un procedimiento de segmentación en etapas sucesivas, basado en puntos de corte definidos sobre distintas dimensiones individuales y de los hogares, cuya metodología puede consultarse desde la cartografía.</p>
<p><a href="https://mapa.poblaciones.org/map/324001/#/@-36.186855,-51.767578,4z/brn/l=180701!v1!w0">VER MAPA</a></p>', 'pages/wp_44a0afbe3427.png', 'P', '2026-08-24', 324001, '2026-08-24 10:04:49');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/24/estratificacion-y-desigualdad-social-2022', '/content/novedades/estratificacion-y-desigualdad-social-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Estadísticas vitales (2024)', 'estadisticas-vitales-2024', NULL, '<p>La publicación presenta información de estadísticas vitales de la Argentina para el año 2024. Incluye información sobre nacimientos y defunciones por departamento y provincia, así como indicadores de mortalidad por grupos de edad, continuando la serie ya disponible para los años 2005, 2010, 2015, 2018 y 2021. La información fue elaborada a partir de datos publicados por la Dirección de Estadísticas e Información de la Salud (DEIS) del Ministerio de Salud de la Nación, obtenida mediante un pedido de acceso a la información pública realizado en el marco de la Ley N.º 27.275.</p>
<p>La cartografía incorpora la población estimada para 2024 según las proyecciones del INDEC para departamentos y provincias, utilizada para el cálculo de los indicadores.</p>
<figure><a href="https://mapa.poblaciones.org/map/341001/#/@-34.458433,-49.921875,4z/l=57401!v5!w0"><img src="/media/pages/wp_8dc5e6956f92.png" alt=""></a></figure>
<p>Para la Ciudad de Buenos Aires, la información correspondiente a los años 2005 y 2010 se presenta desagregada por Circunscripción Electoral, mientras que la información de los años 2015, 2018, 2021 y 2024 se presenta desagregada por Comuna.</p>
<p><a href="https://poblaciones.org/@341001">VER MAPA</a></p>', 'pages/wp_8c27dd8b00aa.png', 'P', '2026-08-07', 341001, '2026-08-07 12:35:00');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/07/estadisticas-vitales-2024', '/content/novedades/estadisticas-vitales-2024');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nuevas funciones disponibles en Poblaciones - v4.4', 'nuevas-funciones-disponibles-en-poblaciones-v4-4', NULL, '<p>A continuación puede verse un resumen de las mejoras disponibles en la versión 4.4.</p>
<ul>
<li><strong>Escala en el mapa</strong>. En la parte inferior del visor puede verse representada la escala activa aplicada en la representación del mapa: </li>
</ul>
<figure><img src="/media/pages/wp_4f1b4d62a46b.png" alt=""></figure>
<ul>
<li><strong>Nuevo selector de tipo de mapa base y sombreado de relieve</strong>. Se introduce un nuevo selector de tipo de mapa, desde el cual se controla el tipo de mapa base utilizado, la inclusión de etiquetas y la activación de sombrado de relieve:</li>
</ul>
<figure><img src="/media/pages/wp_0fe7d99d6b72.png" alt=""></figure>
<ul>
<li><strong>Identificadores estables estándar de tipo ARK</strong>. Las cartografías publicadas en Poblaciones se benefician ahora de un identificador estable estandarizado que mejora su disponibilidad futura.</li>
</ul>
<figure><img src="/media/pages/wp_aa4cea15c2a1.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_f24579df0c64.png', 'P', '2025-11-10', NULL, '2025-11-10 00:00:02');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2025/11/10/nuevas-funciones-disponibles-en-poblaciones-v4-4', '/content/novedades/nuevas-funciones-disponibles-en-poblaciones-v4-4');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nuevas funciones disponibles en Poblaciones - v5.2', 'nuevas-funciones-disponibles-en-poblaciones-v5-2', NULL, '<p>A continuación puede verse un resumen de las mejoras disponibles en la versión 5.2.</p>
<ul>
<li><strong>Listas desplegables para nivel del mapa y tipo de métrica</strong>. La selección de nivel de visualización (ej. provincias, departamentos, radios) se facilita por medio de un control desplegable, con la opción de fijarla y dejarla en su modo ''automático'':</li>
</ul>
<figure><img src="/media/pages/wp_d5befebeb280.png" alt=""></figure>
<ul>
<li><strong>Leyendas flotantes</strong>. Al cerrarse el panel de estadísticas, el mapa ofrece una modalidad de leyendas flotantes interactivas para tener una descripción simplificada de los indicadores activos. Las leyendas flotantes pueden ocultarse con el botón que se encuentra junto a los controles de acercar y alejar el mapa (zoom):</li>
</ul>
<figure><img src="/media/pages/wp_0043987ec3f8.png" alt=""></figure>
<ul>
<li><strong>Mejoras en presentación y descarga de delimitaciones</strong>. Las delimitaciones que agrupan diferentes tipos de regiones las distinguen en diferentes colores y al descargarse incluyen una columna reflejando su categorización:</li>
</ul>
<figure><img src="/media/pages/wp_492eab3ddfdc.png" alt=""></figure>
<ul>
<li><strong>GeoPackage</strong>. soporte para el formato de datos espaciales abierto GeoPackage (.gpkg), permitiendo utilizarlo para descargar la información y crear datasets. En la descarga, incluya la información de leyendas, coloreo y puntos de corte para visualizar los indicadores en el software QGIS:<br> </li>
</ul>
<figure><img src="/media/pages/wp_8b182746bc03.png" alt=""></figure>
<ul>
<li><strong>Incorporación de capas base para enriquecer el mapa</strong>. información contextual (cursos de agua, rutas, trenes, divisiones administrativa) que pueda activarse y ocultarse desde el control de selección de mapa base, complementando a los indicadores seleccionados:</li>
</ul>
<figure><img src="/media/pages/wp_860aa2d0d14f.png" alt=""></figure>
<ul>
<li><strong>Gráficos en el panel de estadísticas</strong>. La información del panel de estadísticas se resumen gráficos interactivos para todos los indicadores disponibles:</li>
</ul>
<figure><img src="/media/pages/wp_7289e7c34333.png" alt=""></figure>
<ul>
<li><strong>Herramientas contextuales</strong>. Presionando el botón secundario del mouse es posible medir distancias y abrir en otras solapas del navegador mapas en la ubicación actual y ayuda asistida por IA.</li>
</ul>
<figure><img src="/media/pages/wp_a2cbf829ae36.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md"></a><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_17337e7f0817.png', 'P', '2026-08-14', NULL, '2026-08-14 08:00:51');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/14/nuevas-funciones-disponibles-en-poblaciones-v5-2', '/content/novedades/nuevas-funciones-disponibles-en-poblaciones-v5-2');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mapa de inquilinización en Argentina (1991-2022)', 'mapa-de-inquilinizacion-en-argentina-1991-2022', NULL, '<p>La cartografía “Inquilinización en Argentina (1991-2022)”, de la Dra. Sara M. Boccolini (CIECS-CONICET-UNC), publicada en el portal <a href="https://postciudad.ar/">Postciudad.ar</a>, se encuentra disponible ahora también en Poblaciones.</p>
<p>En las últimas tres décadas, el acceso a la vivienda en Argentina experimentó una transformación que fue modificando las formas de habitar y de acceder al suelo urbano. Acceder a una vivienda propia se volvió progresivamente más difícil, mientras creció el peso de los hogares que recurren al alquiler como forma de acceso a la vivienda. Esta tendencia, conocida como inquilinización, resultó particularmente visible en los grandes aglomerados urbanos y estuvo acompañada por una reducción de la proporción de hogares propietarios.</p>
<p>El mapa muestra la evolución de la inquilinización para el total de localidades urbanas (más de un habitante por hectárea) a partir de información censal publicada por el INDEC. Los datos dan cuenta de una participación creciente del alquiler como modo de acceso a la vivienda: en caso del AMBA, los hogares inquilinos pasaron del 12,6% en 2001 al 23,3% en 2022, mientras los propietarios descendieron del 76,7% al 64%, siendo una tendencia presente a nivel nacional en otros aglomerados.</p>
<figure><a href="https://mapa.poblaciones.org/map/#/@-31.424042,-64.117768,12z/l=618601!v3!w0"><img src="/media/pages/wp_71f70b17f521.png" alt=""></a></figure>
<p>Este mapa presenta información a escala de radio censal sobre la cantidad de hogares y su régimen de tenencia, permitiendo visualizar la dinámica en cuatro décadas de la proporción de hogares inquilinos y hogares propietarios de su vivienda. A partir de estos datos, los radios censales fueron clasificados según el predominio de cada régimen de tenencia, permitiendo analizar territorialmente las transformaciones en las formas de acceso a la vivienda y aproximarse al proceso de inquilinización de las áreas urbanas y periurbanas del país a través de los distintos períodos censales.</p>
<p><a href="https://poblaciones.org/@341301">VER MAPA</a></p>', 'pages/wp_30caa80dc65a.png', 'P', '2026-08-21', 341301, '2026-08-21 15:31:28');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/21/mapa-de-inquilinizacion-en-argentina-1991-2022', '/content/novedades/mapa-de-inquilinizacion-en-argentina-1991-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Índice de vulnerabilidad sanitaria (2022-2025)', 'indice-de-vulnerabilidad-sanitaria-2022-2025', NULL, '<p>Comprender las desigualdades en el acceso a la salud también implica mirar dónde vive la población y qué posibilidades tiene de llegar a los servicios sanitarios. Desde esta perspectiva, la Fundación Bunge y Born, a través de Fractal, su Laboratorio de Bienes Públicos Digitales, desarrolló el Índice de Vulnerabilidad Sanitaria (IVS), una herramienta que busca aportar una mirada territorial sobre las condiciones de acceso a la salud pública en Argentina.</p>
<p>La cartografía combina información sociodemográfica y geográfica para construir una representación de la vulnerabilidad sanitaria a escala nacional. La combinación de datos del Censo 2022, de la localización de establecimientos de salud pública y de la estructura de la red vial, permitió cuantificar los desplazamientos necesarios para acceder a servicios de salud.</p>
<figure><a href="https://mapa.poblaciones.org/map/#/@-30.032015,-50.756836,4z/brn/l=40201!v1!w0"><img src="/media/pages/wp_13ce3c63a355.png" alt=""></a></figure>
<p>El resultado es un mapa que permite recorrer el territorio argentino y reconocer cómo varían las condiciones de vulnerabilidad en el acceso entre distintas áreas del país. De esta manera, la dimensión espacial se incorpora al análisis de las desigualdades sanitarias y permite observar situaciones que pueden quedar ocultas cuando se consideran únicamente indicadores agregados.</p>
<p>El IVS se suma a otras herramientas desarrolladas por Fractal a partir de información pública, buscando facilitar su consulta y uso para el análisis de distintas problemáticas del territorio. El proyecto cuenta además con documentos e investigaciones que permiten profundizar en su metodología y en las desigualdades sanitarias que atraviesan al país.</p>
<p>Desde Poblaciones.org ponemos esta información a disposición en formato cartográfico, para que pueda ser consultada, recorrida y puesta en relación con otras dimensiones del territorio argentino.</p>
<p><a href="https://mapa.poblaciones.org/map/19501/#/@-36.005676,-51.108284,4z/bc/l=40201!v1!w0">VER MAPA</a></p>', 'pages/wp_75259f9adc30.png', 'P', '2026-08-27', 19501, '2026-08-27 10:07:49');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/08/27/indice-de-vulnerabilidad-sanitaria-2022-2025', '/content/novedades/indice-de-vulnerabilidad-sanitaria-2022-2025');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Aglomerados urbanos (2022)', 'aglomerados-urbanos-2022', NULL, '<p>Se incorporaron a Poblaciones nuevas delimitaciones de aglomerados urbanos 2022, permitiendo su uso directo en el visor. Estas unidades pueden agregarse desde el mapa a través del botón ''Agregar (+)'' → ''Delimitaciones'':</p>
<figure><img src="/media/pages/wp_9d98dcc38700.png" alt=""></figure>
<p>Los aglomerados urbanos, según INDEC, constituyen conjuntos de localidades contiguas con continuidad física del tejido urbano, conformando unidades socioespaciales integradas. En función de su configuración territorial y su importancia administrativa o funcional, se distinguen diferentes tipos de aglomerados incluidos en la plataforma:</p>
<ul>
<li><strong>Aglomerados que involucran más de una provincia/jurisdicción (Interprovinciales)</strong></li>
</ul>
<p>Comprenden unidades urbanas cuya extensión abarca más de una jurisdicción provincial, ya sea por expansión conjunta de ciudades cercanas o por crecimiento urbano que excede el límite jurisdiccional original. Esto puede ocurrir en dos situaciones:</p>
<ol>
<li>Expansión de dos ciudades cercanas ubicadas en provincias distintas, que con el tiempo conforman un único continuo urbano (por ejemplo, Viedma–Carmen de Patagones).</li>
<li>Ciudades cuyo crecimiento excede los límites provinciales originales, extendiéndose hacia otra jurisdicción (como el Área Metropolitana de Buenos Aires).</li>
</ol>
<ul>
<li><strong>Aglomerados circunscriptos a una única provincia</strong> <strong>(Intraprovincial)</strong></li>
</ul>
<p>Incluyen aquellos aglomerados definidos por el INDEC cuya totalidad se desarrolla dentro de una única jurisdicción. Para su incorporación se utilizaron los polígonos censales de localidades, integrando aquellas con código de aglomerado y fusionando localidades contiguas en función de la continuidad del tejido urbano.</p>
<ul>
<li><strong>Aglomerados adicionales de interés</strong></li>
</ul>
<p>Se incorporan también unidades espaciales que, por su relevancia político-administrativa, cultural o histórica, destacandose el Gran La Plata como una categoría que si bien dejó de existir como aglomerado oficial para el INDEC en el Censo 2022, se mantiene como unidad espacial de interés por su importancia administrativa, histórica y funcional en la región capital de la provincia de Buenos Aires.</p>
<p><a href="https://mapa.poblaciones.org/map/#/@-36.61514,-56.777344,4z/l=9!tb!a1!d0">Ver Aglomerados</a></p>', 'pages/wp_593106b5c510.png', 'P', '2026-09-22', NULL, '2026-09-22 10:02:39');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/22/aglomerados-urbanos-2022', '/content/novedades/aglomerados-urbanos-2022');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Regiones educativas (2026)', 'organizacion-territorial-de-la-gestion-educativa-en-argentina', NULL, '<p>Se incorporan a Poblaciones las delimitaciones de las Regiones Educativas de las jurisdicciones argentinas, disponibles para su acceso directo desde el visor. Esta nueva publicación reúne las unidades territoriales de gestión educativa desarrolladas por las provincias y la Ciudad Autónoma de Buenos Aires, respetando la denominación utilizada en cada jurisdicción.</p>
<figure><img src="/media/pages/wp_544ef08ab36d.png" alt=""></figure>
<p>La cartografía fue elaborada reconstruyendo las delimitaciones para cada jurisdicción mediante el relevamiento e integración de normativa, documentación técnica, cartografía oficial e información institucional publicada por los organismos educativos jurisdiccionales. Cuando estuvo disponible se retomó la cartografía de cada jurisdicción, y en los demás casos se reconstruyeron las regiones a partir de sus definiciones normativas o de información secundaria.</p>
<p>Para Salta, Corrientes y Santiago del Estero la falta de información suficiente no permitió reconstruir sus delimitaciones territoriales.</p>
<p>Es posible acceder al mapa de <strong>Regiones Educativas</strong> agregándolo desde el botón <strong>"Filtrar" → "Regiones Educativas"</strong> dentro del visor de Poblaciones.</p>
<p><a href="https://poblaciones.org/@b26">Ver Regiones Educativas</a></p>', 'pages/wp_8e9ff550eab4.png', 'P', '2026-09-28', NULL, '2026-09-28 19:00:17');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/28/organizacion-territorial-de-la-gestion-educativa-en-argentina', '/content/novedades/organizacion-territorial-de-la-gestion-educativa-en-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Mortalidad Infantil (2024)', 'mortalidad-infantil-2024', NULL, '<p>Esta cartografía presenta información sobre natalidad y mortalidad por departamento y provincia para el año 2024, continuando la serie ya disponible para los años 2005, 2010, 2015, 2018 y 2021. La información fue elaborada a partir de datos publicados por la Dirección de Estadísticas e Información de la Salud (DEIS) del Ministerio de Salud de la Nación, obtenida mediante un pedido de acceso a la información pública realizado en el marco de la Ley N.º 27.275.</p>
<p>Para la Ciudad de Buenos Aires, la información de los años 2005 y 2010 se encuentra desagregada por Circunscripción Electoral, mientras que la información correspondiente a los años 2015, 2018, 2021 y 2024 se presenta desagregada por Comuna.</p>
<p>Complementariamente a los valores de mortalidad infantil se incluye la cantidad de niños nacidos vivos en cada período. Las tablas ofrecen también información de mortalidad general y la cantidad de población estimada según proyecciones por departamento y provincia realizadas por INDEC.</p>
<p><a href="https://mapa.poblaciones.org/map/352001">VER MAPA</a></p>', 'pages/wp_5696e45e22ad.jpg', 'P', '2026-09-22', 352001, '2026-09-22 11:46:35');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/09/22/mortalidad-infantil-2024', '/content/novedades/mortalidad-infantil-2024');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Riesgo de inseguridad alimentaria severa. 2010-202', 'riesgo-de-inseguridad-alimentaria-severa-2010-202', NULL, '<p>La cartografía presenta los resultados de la estimación del riesgo de los hogares de padecer inseguridad alimentaria severa a nivel de radio censal, departamento y provincia para la totalidad del país en los años 2010 y 2022. La estimación se realizó a partir de los datos de la Encuesta de la Deuda Social Argentina de 2010-2013 y 2021-2024, y de los Censos Nacionales de Población, Hogares y Viviendas de 2010 y 2022.</p>
<p>Acceso al <a href="https://mapa.poblaciones.org/map/#/@-35.144756,-57.271728,7z/l=619201!v1!a1!s1!w0,0,0">mapa</a></p>
<figure><img src="/media/pages/wp_847f387cb3e0.png" alt=""></figure>', NULL, 'P', '2026-11-13', NULL, '2026-11-13 17:13:56');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/11/13/riesgo-de-inseguridad-alimentaria-severa-2010-202', '/content/novedades/riesgo-de-inseguridad-alimentaria-severa-2010-202');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Proyecciones de población (2015-2033)', 'proyecciones-de-poblacion-2015-2033', NULL, '<p>La cartografía reúne las proyecciones oficiales de población elaboradas por el Instituto Nacional de Estadística y Censos (INDEC) para la Argentina, a escala provincial y departamental, para el período 2015-2033. Este conjunto de datos ofrece información para analizar la distribución territorial de la población y su evolución estimada a lo largo de los períodos considerados. Incluye dos series de estimaciones:</p>
<ul>
<li>Serie basada en el Censo 2010: datos estimados para los años 2015, 2018, 2021 y 2024.</li>
<li>Serie basada en el Censo 2022: datos estimados para los años 2024, 2027, 2030 y 2033.</li>
</ul>
<p>Los valores se expresan en cantidades absolutas de población y tienen como fecha de referencia el 1 de julio de cada año. </p>
<figure><a href="https://mapa.poblaciones.org/map/353101/#/@-36.125543,-55.195313,4z/bsn/l=627901!v3!a1!i-1!l1!w0;628001!v3!a1!l1!w0"><img src="/media/pages/wp_8a3916486f48.png" alt=""></a></figure>
<p>Accedé al mapa para explorar las proyecciones de población de las distintas jurisdicciones del país.</p>
<p><a href="https://mapa.poblaciones.org/map/353101/#/@-34.209581,-63.632813,4z/l=628001!v3!w0">VER MAPA</a></p>', 'pages/wp_39dd4833884a.png', 'P', '2026-11-02', 353101, '2026-11-02 09:18:10');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/11/02/proyecciones-de-poblacion-2015-2033', '/content/novedades/proyecciones-de-poblacion-2015-2033');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Primer censo de la República Argentina (1869)', 'primer-censo-de-la-republica-argentina-1869', NULL, '<p>El Primer Censo de la República Argentina se realizó los días 15, 16 y 17 de septiembre de 1869, durante la presidencia de Domingo Faustino Sarmiento. Fue el primer relevamiento de población de alcance nacional y marcó un punto de partida para la producción sistemática de estadísticas demográficas en el país. El censo se llevó adelante en un período de importantes transformaciones políticas, sociales y territoriales, en el que el Estado nacional comenzaba a consolidar su organización. Contar con información sobre la cantidad de habitantes, su distribución territorial y sus características sociales y demográficas resultaba fundamental para conocer la composición de la población y las condiciones del país. Con ese objetivo, el relevamiento buscó ofrecer una primera caracterización general de la población argentina.</p>
<p>En términos territoriales, el relevamiento de personas comprendió las 14 provincias existentes en ese momento, registrando en ellas un total de 1.647.882 habitantes. La provincia de Buenos Aires era la más poblada, con 317.320 habitantes, seguida por Córdoba (210.508), Entre Ríos (133.573), Santiago del Estero (132.898) y Corrientes (129.023). En el otro extremo, Jujuy (40.379), La Rioja (48.145) y San Luis (52.850) eran las de menor población. La Ciudad de Buenos Aires contaba con 89.589 habitantes. Algunas áreas que actualmente forman parte del territorio argentino no fueron censadas directamente, debido a que se encontraban fuera del control efectivo del Estado nacional. La población de Chaco, Chubut, Formosa, La Pampa, Misiones, Neuquén, Río Negro, Santa Cruz y Tierra del Fuego fue estimada. Esta situación es una particularidad importante del censo, ya que implica diferencias en la cobertura territorial de la información respecto de censos posteriores.</p>
<figure><a href="https://censo.gob.ar/index.php/historia/#1869"><img src="/media/pages/wp_6ca374cb8019.png" alt=""></a></figure>
<p>El operativo se apoyó en entrevistas directas bajo la modalidad de censo de hecho, es decir, las personas fueron registradas en el lugar donde se encontraban al momento del relevamiento. Se utilizó una planilla nominativa en la que se anotaban los nombres y apellidos de los habitantes y se indagaba sobre distintas características: sexo, edad, estado civil, nacionalidad, lugar de nacimiento, ocupación y alfabetismo, entre otras. También se relevaron determinadas condiciones de salud y discapacidad, utilizando categorías propias de la época. En total, el cuestionario comprendía ocho preguntas.</p>
<p>A más de 150 años de su realización, el Primer Censo Nacional constituye una fuente de gran valor para reconstruir y analizar las características de la población argentina durante el siglo XIX. Sus registros permiten aproximarse a la composición demográfica y social de la época, así como a la distribución de la población en un territorio cuya organización política y administrativa todavía se encontraba en proceso de consolidación.</p>
<p>A partir de este relevamiento se desarrollaron dos cartografías que permiten abordar su información desde distintas perspectivas. Ambas recuperan datos del mismo operativo censal, pero se construyen sobre fuentes estadísticas diferentes y presentan distintas formas de organización y representación de la información.</p>
<figure><img src="/media/pages/wp_d56891c99730.png" alt=""></figure>
<p><strong>Cartografía basada en el informe censal</strong></p>
<p>Esta cartografía reúne información publicada en los resultados del Primer Censo de 1869 (De la Fuente, 1872). Integra los registros publicados por Guillermo Velázquez (2020) en forma digital de variables departamentales con la base de polígonos de la división político-administrativa de 1869 del territorio argentino elaborada por Gonzalo Rodriguez (2022).</p>
<p>La información se organiza a escala provincial y departamental. Su elaboración implicó la revisión y adecuación de las fuentes geográficas y estadísticas, la estandarización de denominaciones y la compatibilización de las unidades territoriales para vincular la información. </p>
<p><a href="https://poblaciones.org/@351201">VER MAPA basado en el informe censal</a></p>
<figure><img src="/media/pages/wp_7a556194d684.png" alt=""></figure>
<p><strong>Cartografía basada en la muestra censal</strong></p>
<p>Esta cartografía se elaboró a partir de la muestra de fichas censales del primer censo nacional, elaborada y digitalizada por Jorge Somoza y Alfredo Lattes (1967), puesta a disposición en formato CSV y SPSS por Diego Quartulli (2014).</p>
<p>Esta cartografía utiliza información de microdatos individuales, lo que permite explorar dimensiones de la estructura demográfica y relaciones entre las características de la población no disponibles en los tabulados del informe censal de 1869.</p>
<p>La digitalización de los polígonos respeta los códigos de departamento y provincia de la muestra publicada por Quartulli (2014), lo que facilita el mapeo de procesamientos que se realicen a partir de la muestra.  </p>
<p><a href="https://poblaciones.org/@354801">VER MAPA basado en la muestra</a></p>
<p><strong>Referencias</strong></p>
<p>De la Fuente, D. G. (1872). Primer Censo de la República Argentina. Buenos Aires: Imprenta del Porvenir. Disponible en: <a href="https://censo.gob.ar/index.php/historia/">https://censo.gob.ar/index.php/historia/</a></p>
<p>Quartulli, Diego (2014). Historia y actualidad de dos muestras censales de población. Argentina, 1869 y 1895. Disponible en: <a href="https://censos1869-1895.sociales.uba.ar">https://censos1869-1895.sociales.uba.ar</a>.</p>
<p>Rodriguez, G. M. (2022). Base cartográfica de departamentos para los censos nacionales de la República Argentina desde 1869 a 2010. Consejo Nacional de Investigaciones Científicas y Técnicas. Disponible en: <a href="http://hdl.handle.net/11336/149867">http://hdl.handle.net/11336/149867</a></p>
<p>Somoza, J. L., y Lattes, A. E. (1967). Muestras de los dos primeros censos nacionales de población, 1869 y 1895. Documento de Trabajo N.º 46. Centro de Investigaciones Sociales, Instituto Torcuato Di Tella.</p>
<p>Velázquez, G. (2020). <em>Base de variables censales a escala provincial y departamental</em>. Repositorio Institucional CONICET Digital. Disponible en: <a href="https://ri.conicet.gov.ar/items/3c8e4a0e-3893-440f-a59f-52facf58e69f">https://ri.conicet.gov.ar/items/3c8e4a0e-3893-440f-a59f-52facf58e69f</a>.</p>', 'pages/wp_dd96e47d240f.png', 'P', '2026-12-01', 351201, '2026-12-01 12:10:09');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/12/01/primer-censo-de-la-republica-argentina-1869', '/content/novedades/primer-censo-de-la-republica-argentina-1869');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'VII Jornadas Nacionales de Investigación en Geografía Argentina', 'vii-jornadas-nacionales-de-investigacion-en-geografia-argentina', NULL, '<p>Entre los días 14 y el 16 de octubre de 2026 se desarrollaron en el Campus Universitario de Tandil las <strong>VII Jornadas Nacionales de Investigación en Geografía Argentina y las XIII Jornadas de Investigación y Extensión del Centro de Investigaciones Geográficas</strong>. </p>
<p>La ponencia <strong>Notas sobre el derecho a la información geoespacial como dimensión de la justicia espacial a partir de la experiencia en Poblaciones.org</strong>, presentada por el Dr. Pablo De Grande, abordó como temática el acceso a la información geoespacial como una dimensión relevante de la justicia espacial, presentando los ejes principales del proceso de diseño y puesta en funcionamiento de la plataforma Poblaciones desde una perspectiva de derechos.</p>
<figure><img src="/media/pages/wp_4762953b6dc4.jpg" alt=""></figure>
<p>A partir de esto, se reflexionó sobre el papel de las plataformas abiertas de datos espaciales en la democratización del acceso a la información, la disponibilidad de herramientas para explorar y comprender las dinámicas territoriales y las posibilidades que estos recursos ofrecen para contribuir a una sociedad más informada.</p>', 'pages/wp_585b415b627a.jpg', 'P', '2026-12-01', NULL, '2026-12-01 12:11:37');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/12/01/vii-jornadas-nacionales-de-investigacion-en-geografia-argentina', '/content/novedades/vii-jornadas-nacionales-de-investigacion-en-geografia-argentina');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Puntos de OpenStreetMap (2026)', 'puntos-de-openstreetmap-2026', NULL, '<p>Esta cartografía presenta información sobre distintos equipamientos públicos y servicios en Argentina, a partir de datos de OpenStreetMap correspondientes a 2026. El mapa permite explorar la ubicación de dependencias policiales, establecimientos penitenciarios, iglesias, templos y lugares de culto, oficinas de correo, sucursales bancarias, cajeros automáticos, tribunales y juzgados, cuarteles de bomberos, plazas y espacios verdes, y establecimientos destinados a actividades deportivas, como clubes, gimnasios e instalaciones municipales.</p>
<p>Además de consultar la localización de estos puntos de interés, es posible explorar su distribución y densidad a escala departamental y provincial, mediante indicadores que expresan la cantidad de equipamientos cada 100.000 habitantes (y cada millón de habitantes en el caso de los establecimientos penitenciarios).</p>
<p>Esta edición actualiza los indicadores publicados en 2019 e incorpora nuevas categorías de equipamientos, ampliando las posibilidades de consulta y análisis de la distribución territorial de servicios y espacios de uso cotidiano.</p>
<p>Los datos proceden de las extracciones de OpenStreetMap realizadas por Geofabrik para Argentina en 2026. Para el cálculo de los indicadores se utilizaron los resultados del Censo Nacional de Población, Hogares y Viviendas 2022 (INDEC) y las proyecciones de población departamental para 2026.</p>
<p><a href="https://poblaciones.org/@361401">VER MAPA</a></p>', 'pages/wp_5bd428d8d5be.png', 'P', '2026-12-08', 361401, '2026-12-08 10:37:48');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/12/08/puntos-de-openstreetmap-2026', '/content/novedades/puntos-de-openstreetmap-2026');
INSERT IGNORE INTO content_page (cpa_type, cpa_caption, cpa_slug, cpa_summary, cpa_body, cpa_image, cpa_status, cpa_date, cpa_work_id, cpa_update) VALUES ('N', 'Nuevas funciones disponibles en Poblaciones - v5.7', 'nuevas-funciones-disponibles-en-poblaciones-v5-7', NULL, '<p>A continuación puede verse un resumen de las mejoras disponibles en la versión 5.7, acumuladas desde la versión 5.1.</p>
<ul>
<li><strong>Panel laterial de indicadores y regiones</strong>. El nuevo panel ofrece una exploración más navegable de indicadores y regiones disponibles, integrado a la búsqueda y consulta de accesos recientes.</li>
</ul>
<figure><img src="/media/pages/wp_1b339098282c.png" alt=""></figure>
<ul>
<li><strong>Mejoras de usabilidad en celulares</strong>. Los paneles del visor responder mejor a ''gestos'' de celular y se ajustar más adecuadamente a las necesidades de ese tipo de dispositivos. La función de ''compartir'' también opera en dispositivos móviles incorporando las acciones estandar de compartir (vía Whatsapp, Instagram, etc).</li>
</ul>
<figure><img src="/media/pages/wp_c55142e3c930.jpg" alt=""></figure>
<ul>
<li><strong>Delimitaciones</strong>. Las delimitaciones (ej. municipios, barrios, regiones sanitarias) incorporan en sus metadatos una ruta estable y un ark, con una página de inicio propia, para facilitar su citabilidad y recuperación.</li>
<li><strong>Administración de datos</strong>. Simplificación de la administración de cartografías, con nuevas funciones de búsqueda entre cartografías y organización de datasets.</li>
</ul>
<figure><img src="/media/pages/wp_de4e1f0de3f8.png" alt=""></figure>
<ul>
<li><strong>Búsqueda mejorada</strong>. La búsqueda ofrece mejor coincidencias, considerando las etiquetas de variables y los tipos de delimitación entre las coincidencias, e incorporando palabras clave para los indicadores públicos. De esta forma, ''hospitales'' por ejemplo ofrece ''centros de salud con interación''. El panel ofrece los accesos a la información recientemente consultada, para facilitar su reutilización.</li>
</ul>
<figure><img src="/media/pages/wp_601e4577f58b.png" alt=""></figure>
<ul>
<li><strong>Mejoras en comparación</strong>. Se permite la comparación de indicadores en capas de puntos y polígonos que definan un identificador para sus elementos. Se ofrece en el panel de estadísticas la métrica de Diferencia porcentual para indicadores no normalizados (cantidades).</li>
<li><strong>Mapas de puntos</strong>. Se agrega la forma de hexágono a las capas de puntos, y para los puntos en forma de círculo, cuadrado y hexágono se permite tamaño en cantidad fija de metros.</li>
</ul>
<figure><img src="/media/pages/wp_aa7aa9bee4f0.png" alt=""></figure>
<ul>
<li><strong>Actualización de las guías de uso</strong>. La guía para la consulta de información (<a href="https://poblaciones.org/guias/guia-para-la-consulta-de-informacion.pdf">link</a>) y la guía para la creación de mapas (<a href="https://poblaciones.org/guias/guia-para-la-creacion-de-mapas.pdf">link</a>) fueron actualizadas a los cambios de interfaz y completadas en secciones previamente no documentadas.</li>
<li><strong>Delimitaciones</strong>. Las delimitaciones (ej. municipios, barrios, regiones sanitarias) incorporan en sus metadatos una ruta estable y un ark, con una página de inicio propia, para facilitar su citabilidad y recuperación.</li>
<li><strong>Administración de datos</strong>. Simplificación de la administración de cartografías, con nuevas funciones de búsqueda entre cartografías y organización de datasets.</li>
</ul>
<figure><img src="/media/pages/wp_de4e1f0de3f8.png" alt=""></figure>
<ul>
<li><strong>Calculadora de columnas</strong>. La administración de datasets permite calcular y aplicar valores para las columnas de los datasets, incluyendo fórmulas, condiciones y referencias entre columnas, tanto para columna numéricas como de texto.</li>
</ul>
<figure><img src="/media/pages/wp_434a153b2539.png" alt=""></figure>
<p>La lista histórica completa de mejoras, puede consultarse en: <br><a href="https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md">https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md</a>.</p>
<p>Para hacer comentarios sobre estas u otras opciones de la plataforma, puede utilizar nuestro formulario de contacto: <br><a href="https://poblaciones.org/contacto">https://poblaciones.org/contacto</a>.</p>', 'pages/wp_d31b47ff9151.jpg', 'P', '2026-12-02', NULL, '2026-12-02 17:24:15');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('2026/12/02/nuevas-funciones-disponibles-en-poblaciones-v5-7', '/content/novedades/nuevas-funciones-disponibles-en-poblaciones-v5-7');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3401, 'works/wp_e10f897e8a33.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3501, 'works/wp_fa2f5ddbb359.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3601, 'works/wp_fa3988dafa36.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3701, 'works/wp_85d4c878a974.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3801, 'works/wp_fa840b063f90.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (3901, 'works/wp_9f5c2a29aad8.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (4001, 'works/wp_8189bd80a753.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (4601, 'works/wp_600fab719dd5.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (6001, 'works/wp_34a0d833d84a.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (6301, 'works/wp_8eada799a891.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (6701, 'works/wp_2bcbb26df840.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (7001, 'works/wp_2d9d3c2841fb.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (7101, 'works/wp_0bea86a21cfd.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (7201, 'works/wp_2ee487e3bee2.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (8401, 'works/wp_c8a81d4545ac.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (8501, 'works/wp_bf7d37590c58.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (9801, 'works/wp_ed3f047ef7eb.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (17901, 'works/wp_4511293c1c00.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (19501, 'works/wp_a2173755effe.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (29101, 'works/wp_6e08f2d474f4.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (35301, 'works/wp_eeade1c8b5f2.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (42901, 'works/wp_1fc9b30327ec.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (43301, 'works/wp_3f7cb71dd414.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (56201, 'works/wp_2c5cc4b91983.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (63701, 'works/wp_8c6d81be5bd5.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (67001, 'works/wp_80d3d0640921.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (69101, 'works/wp_4cf4812266db.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (70301, 'works/wp_364e74af5c59.jpeg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (77801, 'works/wp_fa840b063f90.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (81801, 'works/wp_b7f48a6ef45d.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (83301, 'works/wp_4dfb3aeb7693.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (83401, 'works/wp_85d4c878a974.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (84601, 'works/wp_110e6cf66be1.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (97801, 'works/wp_a0bd44057bdb.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (130201, 'works/wp_cdec22871342.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (145401, 'works/wp_77ba9493eb83.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (147401, 'works/wp_8189bd80a753.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (151701, 'works/wp_30d66b640aac.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (160301, 'works/wp_90dc83461deb.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (165201, 'works/wp_b536167628f9.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (166101, 'works/wp_b5718b8b2fb2.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (166501, 'works/wp_106873838065.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (167401, 'works/wp_7428a0af878b.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (173401, 'works/wp_25272848980b.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (173801, 'works/wp_0a0595959527.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (174601, 'works/wp_c3a3caf2e4c8.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (191801, 'works/wp_53a03a9d676a.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (221701, 'works/wp_6655b5cc2549.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (225201, 'works/wp_25ca4e7fee4f.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (228501, 'works/wp_d090b4c6e5bf.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (229201, 'works/wp_a13732c87fb3.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (229301, 'works/wp_f218be7674c3.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (229401, 'works/wp_e86dfd6ca9c3.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (263401, 'works/wp_106873838065.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (274101, 'works/wp_bfd220f9ee8f.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (275701, 'works/wp_3f7cb71dd414.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (276501, 'works/wp_8a5235bb52e9.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (286401, 'works/wp_cb009780222a.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (297701, 'works/wp_5d4cdb0b8c6a.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (311101, 'works/wp_8189bd80a753.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (324001, 'works/wp_44a0afbe3427.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (341001, 'works/wp_8c27dd8b00aa.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (341301, 'works/wp_30caa80dc65a.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (352001, 'works/wp_5696e45e22ad.jpg');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (353101, 'works/wp_39dd4833884a.png');
INSERT IGNORE INTO content_work_image (cwi_work_id, cwi_path) VALUES (361401, 'works/wp_5bd428d8d5be.png');
UPDATE version SET ver_value = '171' WHERE ver_name = 'DB';

-- ============ 173 - content_etapa5_claves.sql
-- Claves foráneas e índices de las tablas del sitio. Se ejecuta una sola vez, después de las anteriores.
-- Antes, borra o anula las referencias a filas que ya no existen: conviene respaldar las tablas content_*.
--
-- Los datos publicados (work, metric, variable) se borran y vuelven a crear en cada publicación, así que no
-- admiten claves foráneas. Cada referencia a ellos se controla contra el borrador, que es estable, con una
-- columna calculada: id publicado = id del borrador * 100 + shard.

SET NAMES utf8mb4;

ALTER TABLE content_measure MODIFY cme_metric_id int(11) NULL
	COMMENT 'Indicador del que sale (id publicado). Nulo: el indicador se borró';
ALTER TABLE content_history MODIFY chi_user_id int(11) NULL
	COMMENT 'Usuario que hizo el cambio. Nulo: el usuario se borró';

-- Referencias huérfanas
DELETE FROM content_video_source WHERE cvw_work_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_work WHERE wrk_id = cvw_work_id DIV 100);
UPDATE content_page SET cpa_work_id = NULL WHERE cpa_work_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_work WHERE wrk_id = cpa_work_id DIV 100);
DELETE FROM content_work_image WHERE cwi_work_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_work WHERE wrk_id = cwi_work_id DIV 100);
DELETE FROM content_calculation WHERE cca_work_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_work WHERE wrk_id = cca_work_id DIV 100);
DELETE FROM content_calculation WHERE cca_metric_version_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric_version WHERE mvr_id = cca_metric_version_id DIV 100);
UPDATE content_measure SET cme_metric_id = NULL WHERE cme_metric_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric WHERE mtr_id = cme_metric_id DIV 100);
DELETE FROM content_measure_category_source WHERE cms_metric_version_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric_version WHERE mvr_id = cms_metric_version_id DIV 100);
DELETE FROM content_measure_category_source WHERE cms_metric_version_level_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric_version_level WHERE mvl_id = cms_metric_version_level_id DIV 100);
DELETE FROM content_measure_category_source WHERE cms_variable_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_variable WHERE mvv_id = cms_variable_id DIV 100);
DELETE FROM content_measure_category_source WHERE cms_value_label_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_variable_value_label WHERE vvl_id = cms_value_label_id DIV 100);
DELETE FROM content_variable_text WHERE cvx_variable_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_variable WHERE mvv_id = cvx_variable_id DIV 100);
DELETE FROM content_slide WHERE csl_work_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_work WHERE wrk_id = csl_work_id DIV 100);
DELETE FROM content_slide WHERE csl_metric_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric WHERE mtr_id = csl_metric_id DIV 100);
DELETE FROM content_slide WHERE csl_metric_version_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric_version WHERE mvr_id = csl_metric_version_id DIV 100);
DELETE FROM content_slide WHERE csl_metric_version_level_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_metric_version_level WHERE mvl_id = csl_metric_version_level_id DIV 100);
DELETE FROM content_slide WHERE csl_variable_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM draft_variable WHERE mvv_id = csl_variable_id DIV 100);
UPDATE content_video SET cvi_user_id = NULL WHERE cvi_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM user WHERE usr_id = cvi_user_id);
UPDATE content_page SET cpa_user_id = NULL WHERE cpa_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM user WHERE usr_id = cpa_user_id);
UPDATE content_page SET cpa_boundary_id = NULL WHERE cpa_boundary_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM boundary WHERE bou_id = cpa_boundary_id);
DELETE FROM content_slide WHERE csl_boundary_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM boundary WHERE bou_id = csl_boundary_id);
UPDATE content_slide SET csl_status_user_id = NULL WHERE csl_status_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM user WHERE usr_id = csl_status_user_id);
DELETE FROM content_user_view WHERE cvu_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM user WHERE usr_id = cvu_user_id);
UPDATE content_history SET chi_user_id = NULL WHERE chi_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM user WHERE usr_id = chi_user_id);
DELETE FROM content_place WHERE cpc_clipping_region_item_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM clipping_region_item WHERE cli_id = cpc_clipping_region_item_id);
DELETE FROM content_place_level_exception WHERE cpx_clipping_region_item_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM clipping_region_item WHERE cli_id = cpx_clipping_region_item_id);
DELETE FROM content_place_level_videography WHERE vpl_exception_clipping_region_item_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM clipping_region_item WHERE cli_id = vpl_exception_clipping_region_item_id);

-- Índices
ALTER TABLE content_page ADD KEY cpa_work_idx (cpa_work_id);
ALTER TABLE content_calculation ADD KEY cca_work_idx (cca_work_id);
ALTER TABLE content_measure ADD KEY cme_metric_idx (cme_metric_id);
ALTER TABLE content_slide ADD KEY csl_metric_idx (csl_metric_id);

-- Referencias a datos publicados
ALTER TABLE content_video_source
	ADD COLUMN cvw_draft_work_id int(11) AS (cvw_work_id DIV 100) STORED COMMENT 'Borrador de cvw_work_id',
	ADD CONSTRAINT fk_content_video_source_work FOREIGN KEY (cvw_draft_work_id) REFERENCES draft_work (wrk_id) ON DELETE CASCADE;
ALTER TABLE content_page
	ADD COLUMN cpa_draft_work_id int(11) AS (cpa_work_id DIV 100) STORED COMMENT 'Borrador de cpa_work_id',
	ADD CONSTRAINT fk_content_page_work FOREIGN KEY (cpa_draft_work_id) REFERENCES draft_work (wrk_id);
ALTER TABLE content_work_image
	ADD COLUMN cwi_draft_work_id int(11) AS (cwi_work_id DIV 100) STORED COMMENT 'Borrador de cwi_work_id',
	ADD CONSTRAINT fk_content_work_image_work FOREIGN KEY (cwi_draft_work_id) REFERENCES draft_work (wrk_id) ON DELETE CASCADE;
ALTER TABLE content_calculation
	ADD COLUMN cca_draft_work_id int(11) AS (cca_work_id DIV 100) STORED COMMENT 'Borrador de cca_work_id',
	ADD CONSTRAINT fk_content_calculation_work FOREIGN KEY (cca_draft_work_id) REFERENCES draft_work (wrk_id) ON DELETE CASCADE;
ALTER TABLE content_calculation
	ADD COLUMN cca_draft_metric_version_id int(11) AS (cca_metric_version_id DIV 100) STORED COMMENT 'Borrador de cca_metric_version_id',
	ADD CONSTRAINT fk_content_calculation_metric_version FOREIGN KEY (cca_draft_metric_version_id) REFERENCES draft_metric_version (mvr_id) ON DELETE CASCADE;
ALTER TABLE content_measure
	ADD COLUMN cme_draft_metric_id int(11) AS (cme_metric_id DIV 100) STORED COMMENT 'Borrador de cme_metric_id',
	ADD CONSTRAINT fk_content_measure_metric FOREIGN KEY (cme_draft_metric_id) REFERENCES draft_metric (mtr_id);
ALTER TABLE content_measure_category_source
	ADD COLUMN cms_draft_metric_version_id int(11) AS (cms_metric_version_id DIV 100) STORED COMMENT 'Borrador de cms_metric_version_id',
	ADD CONSTRAINT fk_content_measure_category_source_metric_version FOREIGN KEY (cms_draft_metric_version_id) REFERENCES draft_metric_version (mvr_id) ON DELETE CASCADE;
ALTER TABLE content_measure_category_source
	ADD COLUMN cms_draft_metric_version_level_id int(11) AS (cms_metric_version_level_id DIV 100) STORED COMMENT 'Borrador de cms_metric_version_level_id',
	ADD CONSTRAINT fk_content_measure_category_source_level FOREIGN KEY (cms_draft_metric_version_level_id) REFERENCES draft_metric_version_level (mvl_id) ON DELETE CASCADE;
ALTER TABLE content_measure_category_source
	ADD COLUMN cms_draft_variable_id int(11) AS (cms_variable_id DIV 100) STORED COMMENT 'Borrador de cms_variable_id',
	ADD CONSTRAINT fk_content_measure_category_source_variable FOREIGN KEY (cms_draft_variable_id) REFERENCES draft_variable (mvv_id) ON DELETE CASCADE;
ALTER TABLE content_measure_category_source
	ADD COLUMN cms_draft_value_label_id int(11) AS (cms_value_label_id DIV 100) STORED COMMENT 'Borrador de cms_value_label_id',
	ADD CONSTRAINT fk_content_measure_category_source_value_label FOREIGN KEY (cms_draft_value_label_id) REFERENCES draft_variable_value_label (vvl_id) ON DELETE CASCADE;
ALTER TABLE content_variable_text
	ADD COLUMN cvx_draft_variable_id int(11) AS (cvx_variable_id DIV 100) STORED COMMENT 'Borrador de cvx_variable_id',
	ADD CONSTRAINT fk_content_variable_text_variable FOREIGN KEY (cvx_draft_variable_id) REFERENCES draft_variable (mvv_id) ON DELETE CASCADE;
ALTER TABLE content_slide
	ADD COLUMN csl_draft_work_id int(11) AS (csl_work_id DIV 100) STORED COMMENT 'Borrador de csl_work_id',
	ADD CONSTRAINT fk_content_slide_work FOREIGN KEY (csl_draft_work_id) REFERENCES draft_work (wrk_id) ON DELETE CASCADE;
ALTER TABLE content_slide
	ADD COLUMN csl_draft_metric_id int(11) AS (csl_metric_id DIV 100) STORED COMMENT 'Borrador de csl_metric_id',
	ADD CONSTRAINT fk_content_slide_metric FOREIGN KEY (csl_draft_metric_id) REFERENCES draft_metric (mtr_id) ON DELETE CASCADE;
ALTER TABLE content_slide
	ADD COLUMN csl_draft_metric_version_id int(11) AS (csl_metric_version_id DIV 100) STORED COMMENT 'Borrador de csl_metric_version_id',
	ADD CONSTRAINT fk_content_slide_metric_version FOREIGN KEY (csl_draft_metric_version_id) REFERENCES draft_metric_version (mvr_id) ON DELETE CASCADE;
ALTER TABLE content_slide
	ADD COLUMN csl_draft_metric_version_level_id int(11) AS (csl_metric_version_level_id DIV 100) STORED COMMENT 'Borrador de csl_metric_version_level_id',
	ADD CONSTRAINT fk_content_slide_level FOREIGN KEY (csl_draft_metric_version_level_id) REFERENCES draft_metric_version_level (mvl_id) ON DELETE CASCADE;
ALTER TABLE content_slide
	ADD COLUMN csl_draft_variable_id int(11) AS (csl_variable_id DIV 100) STORED COMMENT 'Borrador de csl_variable_id',
	ADD CONSTRAINT fk_content_slide_variable FOREIGN KEY (csl_draft_variable_id) REFERENCES draft_variable (mvv_id) ON DELETE CASCADE;

-- Referencias a tablas estables
ALTER TABLE content_video ADD CONSTRAINT fk_content_video_user
	FOREIGN KEY (cvi_user_id) REFERENCES user (usr_id) ON DELETE SET NULL;
ALTER TABLE content_page ADD CONSTRAINT fk_content_page_user
	FOREIGN KEY (cpa_user_id) REFERENCES user (usr_id) ON DELETE SET NULL;
ALTER TABLE content_page ADD CONSTRAINT fk_content_page_boundary
	FOREIGN KEY (cpa_boundary_id) REFERENCES boundary (bou_id) ON DELETE SET NULL;
ALTER TABLE content_slide ADD CONSTRAINT fk_content_slide_boundary
	FOREIGN KEY (csl_boundary_id) REFERENCES boundary (bou_id) ON DELETE CASCADE;
ALTER TABLE content_slide ADD CONSTRAINT fk_content_slide_user
	FOREIGN KEY (csl_status_user_id) REFERENCES user (usr_id) ON DELETE SET NULL;
ALTER TABLE content_user_view ADD CONSTRAINT fk_content_user_view_user
	FOREIGN KEY (cvu_user_id) REFERENCES user (usr_id) ON DELETE CASCADE;
ALTER TABLE content_history ADD CONSTRAINT fk_content_history_user
	FOREIGN KEY (chi_user_id) REFERENCES user (usr_id) ON DELETE SET NULL;
ALTER TABLE content_place_level ADD CONSTRAINT fk_content_place_level_boundary
	FOREIGN KEY (cpl_boundary_id) REFERENCES boundary (bou_id);
ALTER TABLE content_place ADD CONSTRAINT fk_content_place_item
	FOREIGN KEY (cpc_clipping_region_item_id) REFERENCES clipping_region_item (cli_id) ON DELETE CASCADE;
ALTER TABLE content_place_level_exception ADD CONSTRAINT fk_content_place_level_exception_item
	FOREIGN KEY (cpx_clipping_region_item_id) REFERENCES clipping_region_item (cli_id) ON DELETE CASCADE;
ALTER TABLE content_place_level_videography ADD CONSTRAINT fk_content_place_level_videography_item
	FOREIGN KEY (vpl_exception_clipping_region_item_id) REFERENCES clipping_region_item (cli_id) ON DELETE CASCADE;

UPDATE version SET ver_value = '173' WHERE ver_name = 'DB';

-- ============ content_novedades_sin_ver_mapa.sql
SET NAMES utf8mb4;
-- Quita el botón «Ver mapa» importado: el sitio ya ofrece «Abrir en el mapa».
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3701">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'censo-2010' AND cpa_work_id = 3701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3801">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mapa-educativo-2018' AND cpa_work_id = 3801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/6701">VER MAPA</a> </p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'elecciones-presidenciales-2015' AND cpa_work_id = 6701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'asentamientos-informales-2018' AND cpa_work_id = 3401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3501">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'censo-nacional-de-poblacion-y-vivienda-1991' AND cpa_work_id = 3501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3601">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'censo-nacional-de-poblacion-hogares-y-viviendas-2001' AND cpa_work_id = 3601;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/3901"><strong>VER MAPA</strong></a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'centros-clandestinos-de-detencion' AND cpa_work_id = 3901;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/4001">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'establecimientos-de-salud' AND cpa_work_id = 4001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/4601">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'infraestructura-agentes-y-actividades-culturales' AND cpa_work_id = 4601;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/6001">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'relevamiento-de-asentamientos-informales-techo-2013-2016' AND cpa_work_id = 6001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/6301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'puntos-de-openstreetmap' AND cpa_work_id = 6301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/7001">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'urbanizaciones-cerradas' AND cpa_work_id = 7001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="http://mapa.poblaciones.org/map/7101">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estratificacion-y-desigualdad-social' AND cpa_work_id = 7101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="http://mapa.poblaciones.org/map/7201">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'riesgo-de-inseguridad-alimentaria' AND cpa_work_id = 7201;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="http://mapa.poblaciones.org/map/8401">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'riesgo-de-exclusion-social' AND cpa_work_id = 8401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="http://mapa.poblaciones.org/map/8501">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'informalidad-urbana' AND cpa_work_id = 8501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/9801">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'deficit-habitacional' AND cpa_work_id = 9801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/35301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estimaciones-de-poblacion' AND cpa_work_id = 35301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/43301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mortalidad-infantil' AND cpa_work_id = 43301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/17901">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estadisticas-vitales-2005-2018' AND cpa_work_id = 17901;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/19501">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'vulnerabilidad-sanitaria' AND cpa_work_id = 19501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/29101">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estaciones-ecobici-y-red-de-ciclo-vias-2010-2019' AND cpa_work_id = 29101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/67001">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'precenso-de-viviendas-2020' AND cpa_work_id = 67001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/63701">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'territorios-en-accion-2020' AND cpa_work_id = 63701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/69101">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'indice-de-calidad-de-vida-a-escala-departamental-1991-2001-2010' AND cpa_work_id = 69101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/83301">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'entorno-urbano-2001-2010' AND cpa_work_id = 83301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/77801">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mapa-educativo-2021' AND cpa_work_id = 77801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/83401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'cuestionario-ampliado-del-censo-nacional-de-poblacion-hogares-y-viviendas-2010' AND cpa_work_id = 83401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/84601">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'malnutricion-infantil-en-comedores-comunitarios-2021' AND cpa_work_id = 84601;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/70301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'despliegue-territorial-de-caritas-argentina-2022' AND cpa_work_id = 70301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/97801">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estratificacion-y-desigualdad-social-total-pais' AND cpa_work_id = 97801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/147401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'actualizacion-establecimientos-de-salud' AND cpa_work_id = 147401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><strong><a href="https://mapa.poblaciones.org/map/151701">VER MAPA</a></strong></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'resultados-provisionales-del-censo-de-poblacion-2022' AND cpa_work_id = 151701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/166101">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'establecimientos-para-actividades-deportivas-2023' AND cpa_work_id = 166101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/145401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'actualizacion-de-infraestructura-agentes-y-actividades-culturales' AND cpa_work_id = 145401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/167401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'elevacion-precipitaciones-y-temperaturas' AND cpa_work_id = 167401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/173801">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'registro-nacional-de-comedores-y-merenderos-comunitarios-renacom' AND cpa_work_id = 173801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/160301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'zonas-inundables' AND cpa_work_id = 160301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/130201">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'redes-de-transporte-publico' AND cpa_work_id = 130201;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/174601">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'comedores-y-merenderos-comunitarios-libres-del-sur' AND cpa_work_id = 174601;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/191801">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'registro-nacional-de-barrios-populares-renabap-2023' AND cpa_work_id = 191801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/173401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'relevamiento-de-organizaciones-sociales-de-la-red-argentina-de-bancos-de-alimentos-2021' AND cpa_work_id = 173401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/166501">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'elecciones-presidenciales-2019' AND cpa_work_id = 166501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@229401">VER MAPA</a></p><p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'poblacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND cpa_work_id = 229401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@228501">VER MAPA</a></p><p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'educacion-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND cpa_work_id = 228501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@229301">VER MAPA</a></p><p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'habitat-y-servicios-en-el-censo-nacional-de-poblacion-hogares-y-viviendas-2022' AND cpa_work_id = 229301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/225201">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mapa-educativo-2024' AND cpa_work_id = 225201;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/274101">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estadisticas-vitales-2021' AND cpa_work_id = 274101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/229201">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'indicadores-censales-de-fecundidad-1991-2022' AND cpa_work_id = 229201;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/276501">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'parques-nacionales-de-argentina' AND cpa_work_id = 276501;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@81801">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mapa-de-pueblos-indigenas-lenguas-y-educacion-intercultural-en-argentina' AND cpa_work_id = 81801;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@275701">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mortalidad-infantil-2021' AND cpa_work_id = 275701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/263401">Ver Mapa</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'elecciones-presidenciales-2023' AND cpa_work_id = 263401;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@297701">Ver Mapa</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'dispositivos-de-la-red-sedronar' AND cpa_work_id = 297701;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@311101">Ver Mapa</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'actualizacion-establecimientos-de-salud-2025' AND cpa_work_id = 311101;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@341001">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'estadisticas-vitales-2024' AND cpa_work_id = 341001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@341301">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mapa-de-inquilinizacion-en-argentina-1991-2022' AND cpa_work_id = 341301;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://mapa.poblaciones.org/map/352001">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'mortalidad-infantil-2024' AND cpa_work_id = 352001;
UPDATE content_page SET cpa_body = REPLACE(cpa_body, '<p><a href="https://poblaciones.org/@361401">VER MAPA</a></p>', ''), cpa_update = cpa_update WHERE cpa_type = 'N' AND cpa_slug = 'puntos-de-openstreetmap-2026' AND cpa_work_id = 361401;

-- ============ 174 - content_etapa5_sitio.sql
-- Etapa 5: direcciones de WordPress que faltaban y enlace al historial de cambios. Se puede repetir.
SET NAMES utf8mb4;

INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('guias-de-uso', '/content/guias-de-uso');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('objetos', '/content/objetivos');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('como-se-usa', '/ayuda');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('suscribirse', '/content/suscribirse');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('comunidad', '/content/suscribirse');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('novedades', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('blog', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('cartografias', '/content/catalogo');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('datasets', '/content/catalogo');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('school-home', '/content');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('inicio-probando', '/content');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('feed', '/content/novedades/rss');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('category/novedades', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('category/otros', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('category/cartografias', '/content/catalogo');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/1869', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/asentamientos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/asistencia-social', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/barrios-cerrados', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/barrios-populares', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/bungeyborn', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/caritas', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/caritasorganizaciones-sociales', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/cedlas-unlp', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/censos-historicos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/censoshistoricos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/cippec', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/ciudad-de-buenos-aires', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/colaboracion', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/comunicacion', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/datos-censales', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/datos-publicos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/delimitaciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/demografia', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/desigualdad', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/desmonte', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/educ', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/educacion', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/elecciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/electorales', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/equipamiento-publico', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/estimaciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/fractal', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/gobiernos-locales', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/iglesia-catolica', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/indec', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/infancias', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/justicia-ddhh', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/mapeos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/mejoras', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/movilidad', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/novedades', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/odsa', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/openstreetmap', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/organizaciones-sociales', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/poblacion', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/pobreza', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/poryecciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/proyecciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/prpyecciones', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/puntos', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/salud', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/sedronar', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/sedronarp', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/servicios', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/talleres', '/content/novedades');
INSERT IGNORE INTO content_redirect (crd_source, crd_target) VALUES ('tag/vulnerabilidad', '/content/novedades');

INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order)
SELECT 'footer_site', 'Historial de cambios', 'https://github.com/poblaciones/poblaciones/blob/master/CHANGELOG.md', NULL, 3 FROM DUAL
WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Historial de cambios');

UPDATE version SET ver_value = '174' WHERE ver_name = 'DB';

-- ============ 175 - content_hogares_respaldo.sql
SET NAMES utf8mb4;
-- Respaldo para bases sin la cartografía «Total de hogares»: suma las siete categorías de «Tipo de hogar» (494601).
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1086601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086601) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1086701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086701) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1086801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086801) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1086901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1086901) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1087001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087001) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1087101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087101) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582401, 620501, 1087201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582401 AND mvl_id = 620501 AND mvv_id = 1087201) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1085901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1085901) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086001) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086101, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086101) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086201) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086301) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086401) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582301, 620401, 1086501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582301 AND mvl_id = 620401 AND mvv_id = 1086501) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085201, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085201) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085301, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085301) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085401) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085501) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085601) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085701) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582201, 620301, 1085801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582201 AND mvl_id = 620301 AND mvv_id = 1085801) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078401, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078401) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078501, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078501) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078601, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078601) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078701, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078701) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078801, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078801) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1078901, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1078901) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
INSERT IGNORE INTO content_measure_category_source (cms_measure_category_id, cms_metric_version_id, cms_metric_version_level_id, cms_variable_id, cms_factor, cms_is_complement, cms_is_excluded, cms_status) SELECT cmc_id, 582001, 619701, 1079001, 1, 0, 0, 'C' FROM content_measure_category JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND cmc_caption = '' AND EXISTS (SELECT 1 FROM metric_version JOIN metric_version_level ON mvl_metric_version_id = mvr_id JOIN variable ON mvv_metric_version_level_id = mvl_id WHERE mvr_id = 582001 AND mvl_id = 619701 AND mvv_id = 1079001) AND NOT EXISTS (SELECT 1 FROM content_measure_category_source JOIN metric_version ON mvr_id = cms_metric_version_id WHERE cms_measure_category_id = cmc_id AND mvr_metric_id <> 494601);
-- Cuando están las fuentes propias, el respaldo se quita para no contar dos veces.
DELETE fallback FROM content_measure_category_source AS fallback JOIN metric_version AS fallback_version ON fallback_version.mvr_id = fallback.cms_metric_version_id JOIN content_measure_category_source AS own ON own.cms_measure_category_id = fallback.cms_measure_category_id JOIN metric_version AS own_version ON own_version.mvr_id = own.cms_metric_version_id JOIN content_measure_category ON cmc_id = fallback.cms_measure_category_id JOIN content_measure ON cme_id = cmc_measure_id WHERE cme_key = 'hogares' AND fallback_version.mvr_metric_id = 494601 AND own_version.mvr_metric_id <> 494601;

UPDATE version SET ver_value = '175' WHERE ver_name = 'DB';

-- ============ Resumen de lo vinculado: la misma consulta en la base local permite comparar.
SELECT COUNT(cpa_work_id) AS novedades_con_cartografia,
	(SELECT COUNT(*) FROM content_work_image) AS miniaturas,
	(SELECT COUNT(*) FROM content_video_source) AS vinculos_de_videos,
	(SELECT COUNT(*) FROM content_measure_category_source) AS fuentes_de_medidas
	FROM content_page WHERE cpa_type = 'N';


UPDATE version SET ver_value = '159' WHERE ver_name = 'DB';