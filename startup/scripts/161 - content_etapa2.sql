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