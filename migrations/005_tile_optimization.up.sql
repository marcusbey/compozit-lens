-- Map tile optimization and caching

-- Pre-computed tile data for performance
CREATE TABLE map_tiles_cache (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    z INTEGER NOT NULL,                   -- Zoom level (0-20)
    x INTEGER NOT NULL,                   -- Tile X coordinate
    y INTEGER NOT NULL,                   -- Tile Y coordinate
    layer_name VARCHAR(50) NOT NULL,      -- properties, environmental, boundaries
    tile_data BYTEA,                      -- Cached vector tile data (MVT format)
    properties_count INTEGER DEFAULT 0,   -- Number of properties in tile
    geom_complexity INTEGER DEFAULT 0,    -- Complexity score for the tile
    data_hash VARCHAR(64),                -- Hash of source data for invalidation
    expires_at TIMESTAMP WITH TIME ZONE,  -- Cache expiration
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_accessed TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    access_count INTEGER DEFAULT 1,
    
    UNIQUE(z, x, y, layer_name)
);

-- Store tile generation statistics
CREATE TABLE tile_statistics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    layer_name VARCHAR(50) NOT NULL,
    zoom_level INTEGER NOT NULL,
    tiles_generated INTEGER NOT NULL,
    avg_generation_time_ms INTEGER,
    avg_tile_size_bytes INTEGER,
    total_properties INTEGER,
    generation_date DATE DEFAULT CURRENT_DATE,
    
    UNIQUE(layer_name, zoom_level, generation_date)
);

-- Materialized views for different zoom levels (pre-aggregated data)
-- Zoom level 0-8: Country/province level clusters
CREATE MATERIALIZED VIEW property_clusters_z8 AS
SELECT 
    ST_SnapToGrid(location, 0.1) as grid_location,
    COUNT(*) as property_count,
    AVG(price) as avg_price,
    MIN(price) as min_price,
    MAX(price) as max_price,
    array_agg(DISTINCT status) as statuses,
    array_agg(DISTINCT type) as types,
    ST_Centroid(ST_Collect(location)) as centroid
FROM properties 
WHERE status = 'available'
GROUP BY ST_SnapToGrid(location, 0.1)
HAVING COUNT(*) > 0;

-- Zoom level 9-12: City/region level clusters  
CREATE MATERIALIZED VIEW property_clusters_z12 AS
SELECT 
    ST_SnapToGrid(location, 0.01) as grid_location,
    COUNT(*) as property_count,
    AVG(price) as avg_price,
    MIN(price) as min_price,
    MAX(price) as max_price,
    array_agg(DISTINCT status) as statuses,
    array_agg(DISTINCT type) as types,
    array_agg(DISTINCT city) as cities,
    ST_Centroid(ST_Collect(location)) as centroid
FROM properties 
WHERE status = 'available'
GROUP BY ST_SnapToGrid(location, 0.01)
HAVING COUNT(*) > 0;

-- Zoom level 13-15: Neighborhood level clusters
CREATE MATERIALIZED VIEW property_clusters_z15 AS
SELECT 
    ST_SnapToGrid(location, 0.001) as grid_location,
    COUNT(*) as property_count,
    AVG(price) as avg_price,
    MIN(price) as min_price,
    MAX(price) as max_price,
    array_agg(DISTINCT status) as statuses,
    array_agg(DISTINCT type) as types,
    array_agg(DISTINCT city) as cities,
    array_agg(id) as property_ids,
    ST_Centroid(ST_Collect(location)) as centroid
FROM properties 
WHERE status = 'available'
GROUP BY ST_SnapToGrid(location, 0.001)
HAVING COUNT(*) > 0;

-- Spatial indexes for tile generation at different zoom levels
CREATE INDEX idx_properties_tile_z8 ON properties USING GIST(ST_SnapToGrid(location, 0.1));
CREATE INDEX idx_properties_tile_z12 ON properties USING GIST(ST_SnapToGrid(location, 0.01));
CREATE INDEX idx_properties_tile_z15 ON properties USING GIST(ST_SnapToGrid(location, 0.001));

-- Indexes for materialized views
CREATE INDEX idx_property_clusters_z8_grid ON property_clusters_z8 USING GIST(grid_location);
CREATE INDEX idx_property_clusters_z8_count ON property_clusters_z8(property_count DESC);

CREATE INDEX idx_property_clusters_z12_grid ON property_clusters_z12 USING GIST(grid_location);
CREATE INDEX idx_property_clusters_z12_count ON property_clusters_z12(property_count DESC);

CREATE INDEX idx_property_clusters_z15_grid ON property_clusters_z15 USING GIST(grid_location);
CREATE INDEX idx_property_clusters_z15_count ON property_clusters_z15(property_count DESC);

-- Tile cache indexes
CREATE INDEX idx_map_tiles_cache_zxy ON map_tiles_cache(z, x, y, layer_name);
CREATE INDEX idx_map_tiles_cache_layer_expires ON map_tiles_cache(layer_name, expires_at);
CREATE INDEX idx_map_tiles_cache_accessed ON map_tiles_cache(last_accessed DESC);
CREATE INDEX idx_map_tiles_cache_access_count ON map_tiles_cache(access_count DESC);

-- Tile statistics indexes
CREATE INDEX idx_tile_statistics_layer_zoom ON tile_statistics(layer_name, zoom_level);
CREATE INDEX idx_tile_statistics_date ON tile_statistics(generation_date DESC);

-- Function to refresh materialized views
CREATE OR REPLACE FUNCTION refresh_property_clusters()
RETURNS void AS $$
BEGIN
    REFRESH MATERIALIZED VIEW CONCURRENTLY property_clusters_z8;
    REFRESH MATERIALIZED VIEW CONCURRENTLY property_clusters_z12;
    REFRESH MATERIALIZED VIEW CONCURRENTLY property_clusters_z15;
END;
$$ LANGUAGE plpgsql;

-- Function to invalidate tile cache for a specific area
CREATE OR REPLACE FUNCTION invalidate_tiles_for_area(
    center_lat DOUBLE PRECISION,
    center_lng DOUBLE PRECISION,
    radius_km DOUBLE PRECISION DEFAULT 1.0
)
RETURNS INTEGER AS $$
DECLARE
    tiles_deleted INTEGER;
    tile_bounds RECORD;
BEGIN
    -- Calculate approximate tile bounds for the area
    -- This is a simplified calculation - in production you'd want more precise tile math
    
    DELETE FROM map_tiles_cache 
    WHERE ST_DWithin(
        ST_SetSRID(ST_MakePoint(
            ((x::DOUBLE PRECISION / (2^z)) * 360.0) - 180.0,  -- Convert tile x to longitude
            90.0 - ((y::DOUBLE PRECISION / (2^z)) * 180.0)     -- Convert tile y to latitude (simplified)
        ), 4326),
        ST_SetSRID(ST_MakePoint(center_lng, center_lat), 4326),
        radius_km * 1000  -- Convert km to meters
    );
    
    GET DIAGNOSTICS tiles_deleted = ROW_COUNT;
    RETURN tiles_deleted;
END;
$$ LANGUAGE plpgsql;

-- Function to clean up expired tiles
CREATE OR REPLACE FUNCTION cleanup_expired_tiles()
RETURNS INTEGER AS $$
DECLARE
    tiles_deleted INTEGER;
BEGIN
    DELETE FROM map_tiles_cache 
    WHERE expires_at < NOW();
    
    GET DIAGNOSTICS tiles_deleted = ROW_COUNT;
    RETURN tiles_deleted;
END;
$$ LANGUAGE plpgsql;

-- Trigger to invalidate tiles when properties change
CREATE OR REPLACE FUNCTION invalidate_property_tiles()
RETURNS TRIGGER AS $$
BEGIN
    -- Invalidate tiles around the property location
    IF TG_OP = 'DELETE' THEN
        PERFORM invalidate_tiles_for_area(OLD.latitude, OLD.longitude, 2.0);
        RETURN OLD;
    ELSE
        PERFORM invalidate_tiles_for_area(NEW.latitude, NEW.longitude, 2.0);
        -- If location changed, also invalidate old location
        IF TG_OP = 'UPDATE' AND (OLD.latitude != NEW.latitude OR OLD.longitude != NEW.longitude) THEN
            PERFORM invalidate_tiles_for_area(OLD.latitude, OLD.longitude, 2.0);
        END IF;
        RETURN NEW;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Create trigger for tile invalidation
CREATE TRIGGER trigger_invalidate_property_tiles
    AFTER INSERT OR UPDATE OR DELETE ON properties
    FOR EACH ROW
    EXECUTE FUNCTION invalidate_property_tiles();