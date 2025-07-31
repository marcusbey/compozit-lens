-- Scraping and data pipeline tables

-- Track scraping jobs
CREATE TABLE scraping_jobs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    source VARCHAR(50) NOT NULL,          -- duproprio, centris, mls, etc.
    status VARCHAR(20) DEFAULT 'pending', -- pending, running, completed, failed
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    properties_found INTEGER DEFAULT 0,
    properties_new INTEGER DEFAULT 0,
    properties_updated INTEGER DEFAULT 0,
    properties_removed INTEGER DEFAULT 0,
    error_message TEXT,
    metadata JSONB DEFAULT '{}',          -- Additional job info
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Store raw scraped data before processing
CREATE TABLE raw_listings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    job_id UUID REFERENCES scraping_jobs(id) ON DELETE CASCADE,
    source VARCHAR(50) NOT NULL,
    external_id VARCHAR(255) NOT NULL,
    url TEXT,                             -- Original listing URL
    raw_data JSONB NOT NULL,              -- Full scraped HTML/JSON
    processed BOOLEAN DEFAULT FALSE,
    processing_errors TEXT[],             -- Array of processing errors
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    processed_at TIMESTAMP WITH TIME ZONE,
    
    UNIQUE(source, external_id)
);

-- Track data quality and validation
CREATE TABLE data_quality_checks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    property_id UUID REFERENCES properties(id) ON DELETE CASCADE,
    raw_listing_id UUID REFERENCES raw_listings(id) ON DELETE SET NULL,
    check_type VARCHAR(50) NOT NULL,      -- address_validation, price_validation, etc.
    status VARCHAR(20) NOT NULL,          -- passed, failed, warning
    score DECIMAL(3,2),                   -- Quality score 0.00-1.00
    details JSONB DEFAULT '{}',           -- Detailed check results
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Store scraped images metadata
CREATE TABLE property_images (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    property_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    url TEXT NOT NULL,
    local_path TEXT,                      -- If we store locally
    image_type VARCHAR(20) DEFAULT 'photo', -- photo, floorplan, map, etc.
    title TEXT,
    description TEXT,
    sort_order INTEGER DEFAULT 0,
    file_size INTEGER,                    -- In bytes
    width INTEGER,
    height INTEGER,
    format VARCHAR(10),                   -- jpg, png, webp
    is_primary BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Track source configurations and status
CREATE TABLE scraping_sources (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    name VARCHAR(50) UNIQUE NOT NULL,     -- duproprio, centris, etc.
    base_url TEXT NOT NULL,
    is_active BOOLEAN DEFAULT TRUE,
    last_successful_scrape TIMESTAMP WITH TIME ZONE,
    scrape_frequency INTERVAL DEFAULT '24 hours',
    max_pages INTEGER DEFAULT 100,
    rate_limit_ms INTEGER DEFAULT 1000,   -- Delay between requests
    user_agent TEXT,
    configuration JSONB DEFAULT '{}',     -- Source-specific config
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Indexes for performance
CREATE INDEX idx_scraping_jobs_source_status ON scraping_jobs(source, status);
CREATE INDEX idx_scraping_jobs_created ON scraping_jobs(created_at DESC);

CREATE INDEX idx_raw_listings_source_external ON raw_listings(source, external_id);
CREATE INDEX idx_raw_listings_job ON raw_listings(job_id);
CREATE INDEX idx_raw_listings_processed ON raw_listings(processed, created_at);

CREATE INDEX idx_data_quality_property ON data_quality_checks(property_id);
CREATE INDEX idx_data_quality_type_status ON data_quality_checks(check_type, status);

CREATE INDEX idx_property_images_property ON property_images(property_id, sort_order);
CREATE INDEX idx_property_images_primary ON property_images(property_id) WHERE is_primary = TRUE;

CREATE INDEX idx_scraping_sources_active ON scraping_sources(is_active, last_successful_scrape);

-- Update triggers
CREATE TRIGGER trigger_scraping_sources_updated_at
    BEFORE UPDATE ON scraping_sources
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();