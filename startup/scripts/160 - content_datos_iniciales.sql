-- Datos iniciales de /content. Se ejecuta una vez, después de content_etapa1.sql.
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

-- ---------------------------------------------------------------- Enlaces
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Institucional', 'institucional', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Institucional');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Novedades', 'novedades', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Novedades');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Contacto', 'contacto', NULL, 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Contacto');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_site', 'Suscribirse', 'suscribirse', NULL, 3 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_site' AND clk_caption = 'Suscribirse');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_data', 'Catálogo', 'catalogo', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_data' AND clk_caption = 'Catálogo');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_data', 'Ayuda', '/ayuda', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_data' AND clk_caption = 'Ayuda');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'YouTube', 'https://youtube.com/c/poblaciones', NULL, 0 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'YouTube');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'Instagram', 'https://instagram.com/poblacionesar', NULL, 1 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'Instagram');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'Facebook', 'https://facebook.com/poblacionesar', NULL, 2 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'Facebook');
INSERT INTO content_link (clk_block, clk_caption, clk_url, clk_icon, clk_order) SELECT 'footer_social', 'X', 'https://x.com/poblacionesar', NULL, 3 FROM DUAL WHERE NOT EXISTS (SELECT 1 FROM content_link WHERE clk_block = 'footer_social' AND clk_caption = 'X');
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


UPDATE version SET ver_value = '160' WHERE ver_name = 'DB';