-- Drop tile optimization tables and functions

DROP TRIGGER IF EXISTS trigger_invalidate_property_tiles ON properties;

DROP FUNCTION IF EXISTS invalidate_property_tiles();
DROP FUNCTION IF EXISTS cleanup_expired_tiles();
DROP FUNCTION IF EXISTS invalidate_tiles_for_area(DOUBLE PRECISION, DOUBLE PRECISION, DOUBLE PRECISION);
DROP FUNCTION IF EXISTS refresh_property_clusters();

DROP MATERIALIZED VIEW IF EXISTS property_clusters_z15;
DROP MATERIALIZED VIEW IF EXISTS property_clusters_z12;
DROP MATERIALIZED VIEW IF EXISTS property_clusters_z8;

DROP TABLE IF EXISTS tile_statistics;
DROP TABLE IF EXISTS map_tiles_cache;