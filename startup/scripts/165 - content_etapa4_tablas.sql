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