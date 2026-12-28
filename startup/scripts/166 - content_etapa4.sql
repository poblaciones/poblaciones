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