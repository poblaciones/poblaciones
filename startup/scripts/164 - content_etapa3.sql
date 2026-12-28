-- Etapa 3 (láminas y lo visto). Se ejecuta una vez, después de content_etapa2.sql.
SET NAMES utf8mb4;

ALTER TABLE content_slide_day
	ADD COLUMN csd_round int(11) NOT NULL DEFAULT 1 COMMENT 'Vuelta del sorteo: todas las cartografías salen una vez antes de repetir' AFTER csd_is_fixed,
	ADD KEY csd_round_idx (csd_round);
UPDATE version SET ver_value = '164' WHERE ver_name = 'DB';