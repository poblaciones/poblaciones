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