-- Drop scraping tables in reverse order

DROP TRIGGER IF EXISTS trigger_scraping_sources_updated_at ON scraping_sources;

DROP TABLE IF EXISTS scraping_sources;
DROP TABLE IF EXISTS property_images;
DROP TABLE IF EXISTS data_quality_checks;
DROP TABLE IF EXISTS raw_listings;
DROP TABLE IF EXISTS scraping_jobs;