-- Miniaturas de las cartografías. La completa «content_novedades_wp.sql», que genera «migrar_wordpress.py».
-- Se ejecuta una sola vez, antes de publicar el código que la consulta.

CREATE TABLE content_work_image (
	cwi_work_id int(11) NOT NULL COMMENT 'Cartografía publicada',
	cwi_path varchar(255) NOT NULL COMMENT 'Archivo en la carpeta de medios: works/...',
	PRIMARY KEY (cwi_work_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
UPDATE version SET ver_value = '170' WHERE ver_name = 'DB';
