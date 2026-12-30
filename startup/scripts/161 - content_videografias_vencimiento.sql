-- Las videografías guardadas pasan a actualizarse al pedirlas, cuando cambian las cifras o los textos.
-- Quedan en 0 (vencidas): cada una se vuelve a componer, con sus mismas elecciones, en el primer pedido.
ALTER TABLE content_place_videography ADD vsc_data_version int(11) NOT NULL DEFAULT 0
	COMMENT 'Versión de CONTENT_VIDEOGRAPHIES con la que se compuso o se verificó' AFTER vsc_data_date;

-- Confirmación pendiente que dejaba la publicación, que ya no recompone videografías
DELETE FROM content_calculation WHERE cca_kind = 'videographies';

update content_work_image set cwi_path = replace(cwi_path, ".png", ".jpg");

update content_page set cpa_image = replace(cpa_image, ".png", ".jpg");

UPDATE version SET ver_value = '161' WHERE ver_name = 'DB';