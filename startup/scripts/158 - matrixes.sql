ALTER TABLE draft_dataset MODIFY dat_multilevel_matrix VARCHAR(50) ;
ALTER TABLE dataset MODIFY dat_multilevel_matrix VARCHAR(50) ;

-- Actualiza el comentario de la columna vsy_pattern (trama de relleno) en draft_symbology y symbology.
--
-- Solo cambia el comentario: el tipo, la nulidad y el valor por omisión se leen de information_schema y se
-- repiten tal cual. Las claves se verificaron contra PatternMaker.js y el selector de estilo del backoffice;
-- el comentario anterior invertía 9 y 10 y no incluía el semáforo ni la densidad.
--
-- Claves: 0 pleno; 1 contorno; 2 semáforo; 3 a 5 cañerías (agua, cloaca, gas); 6 reservada (tendido eléctrico);
-- 7 diagonal; 8 horizontal; 9 diagonal invertida; 10 vertical; 11 puntos; 12 reservada; 13 densidad.

SET @comentario = 'Trama de relleno. Valores posibles: 0 pleno; 1 contorno; 2 semáforo; 3 a 5 cañerías (agua, cloaca, gas); 6 reservado (tendido eléctrico); 7 diagonal; 8 horizontal; 9 diagonal invertida; 10 vertical; 11 puntos; 12 reservado; 13 densidad (solo variables normalizadas).';

SET @sentencia = (
	SELECT CONCAT('ALTER TABLE `draft_symbology` MODIFY COLUMN `vsy_pattern` ', COLUMN_TYPE,
		IF(IS_NULLABLE = 'NO', ' NOT NULL', ' NULL'),
		IF(COLUMN_DEFAULT IS NULL, '', CONCAT(' DEFAULT ', QUOTE(COLUMN_DEFAULT))),
		' COMMENT ', QUOTE(@comentario))
	FROM information_schema.COLUMNS
	WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'draft_symbology' AND COLUMN_NAME = 'vsy_pattern');
PREPARE ejecutar FROM @sentencia;
EXECUTE ejecutar;
DEALLOCATE PREPARE ejecutar;

SET @sentencia = (
	SELECT CONCAT('ALTER TABLE `symbology` MODIFY COLUMN `vsy_pattern` ', COLUMN_TYPE,
		IF(IS_NULLABLE = 'NO', ' NOT NULL', ' NULL'),
		IF(COLUMN_DEFAULT IS NULL, '', CONCAT(' DEFAULT ', QUOTE(COLUMN_DEFAULT))),
		' COMMENT ', QUOTE(@comentario))
	FROM information_schema.COLUMNS
	WHERE TABLE_SCHEMA = DATABASE() AND TABLE_NAME = 'symbology' AND COLUMN_NAME = 'vsy_pattern');
PREPARE ejecutar FROM @sentencia;
EXECUTE ejecutar;
DEALLOCATE PREPARE ejecutar;

UPDATE version SET ver_value = '158' WHERE ver_name = 'DB';