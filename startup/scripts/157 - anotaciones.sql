-- Anotaciones de usuarios y recepción de comentarios.
--
-- Las anotaciones dejan de formar parte del ciclo borrador/publicación: las listas pertenecen a una
-- cuenta y los elementos recibidos pertenecen a una cartografía. No hay datos previos que migrar.
--
-- Tipos de elemento (ani_type, rci_type): MARKER, LINE, POLYGON, COMMENT.
-- Tipos habilitados (anl_allowed_types, rcp_types): tipos separados por coma, en ese orden.
-- Nivel de acceso (anm_role): V consulta, E edita, A administra. Quien es dueño de la lista siempre administra.
-- Estado de un elemento recibido (rci_status): N nuevo, V visto, R resuelto.
--
-- Sin clave foránea hacia work: anl_work_id guarda el id con que el visor identifica a la cartografía
-- publicada, y publicar elimina y vuelve a copiar sus definiciones.

DROP TABLE IF EXISTS `draft_annotation_item`;
DROP TABLE IF EXISTS `draft_annotation`;

CREATE TABLE `annotation_list` (
	`anl_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la lista.',
	`anl_user_id` int(11) NOT NULL COMMENT 'Cuenta dueña de la lista.',
	`anl_caption` varchar(100) NOT NULL COMMENT 'Nombre de la lista.',
	`anl_work_id` int(11) DEFAULT NULL COMMENT 'Cartografía base, con el id que usa el visor (publicado). Nulo si la lista no tiene cartografía base.',
	`anl_allowed_types` varchar(40) NOT NULL COMMENT 'Tipos de elemento habilitados, separados por coma.',
	`anl_created` datetime NOT NULL COMMENT 'Fecha de creación.',
	`anl_updated` datetime NOT NULL COMMENT 'Fecha de la última modificación de la lista o de sus elementos.',
	PRIMARY KEY (`anl_id`),
	KEY `fk_annotation_list_user` (`anl_user_id`),
	CONSTRAINT `fk_annotation_list_user` FOREIGN KEY (`anl_user_id`) REFERENCES `user` (`usr_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Listas de anotaciones de usuarios.';

CREATE TABLE `annotation_list_member` (
	`anm_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del registro.',
	`anm_list_id` int(11) NOT NULL COMMENT 'Lista compartida.',
	`anm_user_id` int(11) NOT NULL COMMENT 'Cuenta con acceso a la lista.',
	`anm_role` char(1) NOT NULL COMMENT 'Nivel de acceso: V consulta, E edita, A administra.',
	PRIMARY KEY (`anm_id`),
	UNIQUE KEY `annotation_list_member_UNIQUE` (`anm_list_id`, `anm_user_id`),
	KEY `fk_annotation_list_member_user` (`anm_user_id`),
	CONSTRAINT `fk_annotation_list_member_list` FOREIGN KEY (`anm_list_id`) REFERENCES `annotation_list` (`anl_id`) ON DELETE CASCADE,
	CONSTRAINT `fk_annotation_list_member_user` FOREIGN KEY (`anm_user_id`) REFERENCES `user` (`usr_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Personas con acceso a una lista, además de su dueña.';

CREATE TABLE `annotation_item` (
	`ani_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del elemento.',
	`ani_list_id` int(11) NOT NULL COMMENT 'Lista a la que pertenece.',
	`ani_type` varchar(10) NOT NULL COMMENT 'MARKER, LINE, POLYGON o COMMENT.',
	`ani_caption` varchar(255) NOT NULL COMMENT 'Título del elemento.',
	`ani_description` text DEFAULT NULL COMMENT 'Comentario del elemento.',
	`ani_color` char(6) DEFAULT NULL COMMENT 'Color hexadecimal sin numeral.',
	`ani_geometry` geometry NOT NULL COMMENT 'Geometría (longitud, latitud).',
	`ani_centroid` point NOT NULL COMMENT 'Centroide de la geometría.',
	`ani_length_m` double DEFAULT NULL COMMENT 'Largo en metros (líneas).',
	`ani_area_m2` double DEFAULT NULL COMMENT 'Superficie en metros cuadrados (polígonos).',
	`ani_author_id` int(11) DEFAULT NULL COMMENT 'Cuenta que lo creó. Nulo si la cuenta se eliminó.',
	`ani_created` datetime NOT NULL COMMENT 'Fecha de creación.',
	`ani_updated` datetime NOT NULL COMMENT 'Fecha de la última modificación.',
	PRIMARY KEY (`ani_id`),
	KEY `fk_annotation_item_list` (`ani_list_id`),
	KEY `fk_annotation_item_author` (`ani_author_id`),
	CONSTRAINT `fk_annotation_item_list` FOREIGN KEY (`ani_list_id`) REFERENCES `annotation_list` (`anl_id`) ON DELETE CASCADE,
	CONSTRAINT `fk_annotation_item_author` FOREIGN KEY (`ani_author_id`) REFERENCES `user` (`usr_id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Elementos de las listas de anotaciones.';

-- Política de recepción de cada cartografía. Sin fila, la recepción está deshabilitada.
-- Se vincula al borrador de la cartografía, que persiste al publicar.
CREATE TABLE `work_reception` (
	`rcp_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador de la política de recepción.',
	`rcp_work_id` int(11) NOT NULL COMMENT 'Cartografía (borrador).',
	`rcp_enabled` tinyint(1) NOT NULL COMMENT 'Si es 1, los visitantes pueden enviar comentarios.',
	`rcp_types` varchar(40) NOT NULL COMMENT 'Tipos de elemento que se aceptan, separados por coma.',
	`rcp_notify_email` tinyint(1) NOT NULL COMMENT 'Si es 1, se envía un correo a quienes administran por cada elemento recibido.',
	PRIMARY KEY (`rcp_id`),
	UNIQUE KEY `uq_work_reception_work` (`rcp_work_id`),
	CONSTRAINT `fk_work_reception_work` FOREIGN KEY (`rcp_work_id`) REFERENCES `draft_work` (`wrk_id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Política de recepción de comentarios por cartografía.';

CREATE TABLE `received_item` (
	`rci_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del elemento recibido.',
	`rci_work_id` int(11) NOT NULL COMMENT 'Cartografía (borrador) que lo recibió.',
	`rci_type` varchar(10) NOT NULL COMMENT 'MARKER, LINE, POLYGON o COMMENT.',
	`rci_caption` varchar(255) NOT NULL COMMENT 'Título del elemento.',
	`rci_description` text DEFAULT NULL COMMENT 'Comentario del elemento.',
	`rci_color` char(6) DEFAULT NULL COMMENT 'Color hexadecimal sin numeral.',
	`rci_geometry` geometry NOT NULL COMMENT 'Geometría (longitud, latitud).',
	`rci_centroid` point NOT NULL COMMENT 'Centroide de la geometría.',
	`rci_length_m` double DEFAULT NULL COMMENT 'Largo en metros (líneas).',
	`rci_area_m2` double DEFAULT NULL COMMENT 'Superficie en metros cuadrados (polígonos).',
	`rci_status` char(1) NOT NULL DEFAULT 'N' COMMENT 'N nuevo, V visto, R resuelto.',
	`rci_author_id` int(11) DEFAULT NULL COMMENT 'Cuenta que lo envió. Nulo si se envió sin sesión o de forma anónima.',
	`rci_author_name` varchar(100) DEFAULT NULL COMMENT 'Nombre indicado por quien lo envió sin cuenta.',
	`rci_author_email` varchar(150) DEFAULT NULL COMMENT 'Correo indicado por quien lo envió sin cuenta.',
	`rci_sender_hash` char(64) NOT NULL COMMENT 'Hash SHA-256 de la dirección IP de origen, para limitar la frecuencia de envío.',
	`rci_created` datetime NOT NULL COMMENT 'Fecha de recepción.',
	`rci_updated` datetime NOT NULL COMMENT 'Fecha de la última modificación.',
	PRIMARY KEY (`rci_id`),
	KEY `received_item_work_status` (`rci_work_id`, `rci_status`),
	KEY `received_item_sender` (`rci_sender_hash`, `rci_created`),
	KEY `fk_received_item_author` (`rci_author_id`),
	CONSTRAINT `fk_received_item_work` FOREIGN KEY (`rci_work_id`) REFERENCES `draft_work` (`wrk_id`) ON DELETE CASCADE,
	CONSTRAINT `fk_received_item_author` FOREIGN KEY (`rci_author_id`) REFERENCES `user` (`usr_id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Elementos enviados por visitantes a una cartografía.';

ALTER TABLE `annotation_list`
	DROP COLUMN `anl_allowed_types`,
	ADD COLUMN `anl_type` varchar(10) NOT NULL COMMENT 'Tipo de elemento que admite la lista: MARKER, LINE, POLYGON o COMMENT.' AFTER `anl_work_id`,
	ADD COLUMN `anl_color` char(6) DEFAULT NULL COMMENT 'Color hexadecimal sin numeral. Nulo en las listas de comentarios, que usan un color fijo.' AFTER `anl_type`;

-- Cambios sobre una base que ya tiene aplicado anotaciones.sql en su versión anterior:
--   1. annotation_list_member pasa a llamarse annotation_list_permission (columnas anm_* a alp_*).
--   2. El texto de los comentarios pasa a la tabla annotation_item_block, un bloque por intervención.
-- Una base nueva usa directamente anotaciones.sql, que ya incluye ambos cambios.

-- 1. Renombre de la tabla de permisos.

ALTER TABLE `annotation_list_member`
	DROP FOREIGN KEY `fk_annotation_list_member_list`,
	DROP FOREIGN KEY `fk_annotation_list_member_user`;

ALTER TABLE `annotation_list_member`
	DROP INDEX `annotation_list_member_UNIQUE`,
	DROP INDEX `fk_annotation_list_member_user`,
	CHANGE COLUMN `anm_id` `alp_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del registro.',
	CHANGE COLUMN `anm_list_id` `alp_list_id` int(11) NOT NULL COMMENT 'Lista compartida.',
	CHANGE COLUMN `anm_user_id` `alp_user_id` int(11) NOT NULL COMMENT 'Cuenta con acceso a la lista.',
	CHANGE COLUMN `anm_role` `alp_role` char(1) NOT NULL COMMENT 'Nivel de acceso: V consulta, E edita, A administra.',
	ADD UNIQUE KEY `annotation_list_permission_UNIQUE` (`alp_list_id`, `alp_user_id`),
	ADD KEY `fk_annotation_list_permission_user` (`alp_user_id`);

ALTER TABLE `annotation_list_member`
	ADD CONSTRAINT `fk_annotation_list_permission_list` FOREIGN KEY (`alp_list_id`) REFERENCES `annotation_list` (`anl_id`) ON DELETE CASCADE,
	ADD CONSTRAINT `fk_annotation_list_permission_user` FOREIGN KEY (`alp_user_id`) REFERENCES `user` (`usr_id`) ON DELETE CASCADE;

ALTER TABLE `annotation_list_member` RENAME TO `annotation_list_permission`;

-- 2. Bloques de los comentarios.

CREATE TABLE `annotation_item_block` (
	`aib_id` int(11) NOT NULL AUTO_INCREMENT COMMENT 'Identificador del bloque.',
	`aib_item_id` int(11) NOT NULL COMMENT 'Comentario al que pertenece.',
	`aib_text` text NOT NULL COMMENT 'Texto del bloque.',
	`aib_author_id` int(11) DEFAULT NULL COMMENT 'Cuenta que lo escribió. Nulo si la cuenta se eliminó.',
	`aib_created` datetime NOT NULL COMMENT 'Fecha de creación.',
	`aib_updated` datetime NOT NULL COMMENT 'Fecha de la última modificación.',
	PRIMARY KEY (`aib_id`),
	KEY `fk_annotation_item_block_item` (`aib_item_id`),
	KEY `fk_annotation_item_block_author` (`aib_author_id`),
	CONSTRAINT `fk_annotation_item_block_item` FOREIGN KEY (`aib_item_id`) REFERENCES `annotation_item` (`ani_id`) ON DELETE CASCADE,
	CONSTRAINT `fk_annotation_item_block_author` FOREIGN KEY (`aib_author_id`) REFERENCES `user` (`usr_id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='Bloques de contenido de los comentarios. El primero se escribe al crear el comentario.';

-- Los comentarios existentes conservan su texto como primer bloque.
INSERT INTO `annotation_item_block` (`aib_item_id`, `aib_text`, `aib_author_id`, `aib_created`, `aib_updated`)
	SELECT `ani_id`, COALESCE(`ani_description`, ''), `ani_author_id`, `ani_created`, `ani_updated`
	FROM `annotation_item` WHERE `ani_type` = 'COMMENT';

UPDATE `annotation_item` SET `ani_description` = '' WHERE `ani_type` = 'COMMENT';

-- Vistas: elementos que guardan la dirección del visor en lugar de una geometría.
-- Para bases que ya tienen las tablas de anotaciones. Una instalación nueva usa anotaciones.sql.

ALTER TABLE `annotation_list`
	MODIFY COLUMN `anl_type` varchar(10) NOT NULL COMMENT 'Tipo de elemento que admite la lista: MARKER, LINE, POLYGON, COMMENT o VIEW.';

ALTER TABLE `annotation_item`
	MODIFY COLUMN `ani_type` varchar(10) NOT NULL COMMENT 'MARKER, LINE, POLYGON, COMMENT o VIEW.',
	ADD COLUMN `ani_url` text DEFAULT NULL COMMENT 'Dirección del visor (ruta, parámetros y fragmento, sin dominio). Solo en las vistas.' AFTER `ani_color`,
	MODIFY COLUMN `ani_geometry` geometry DEFAULT NULL COMMENT 'Geometría (longitud, latitud). Nula en las vistas.',
	MODIFY COLUMN `ani_centroid` point DEFAULT NULL COMMENT 'Centroide de la geometría. Nulo en las vistas.';


UPDATE version SET ver_value = '157' WHERE ver_name = 'DB';