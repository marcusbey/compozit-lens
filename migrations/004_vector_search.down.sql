-- Drop vector search tables and functions

DROP TRIGGER IF EXISTS trigger_search_embeddings_usage ON search_embeddings;
DROP TRIGGER IF EXISTS trigger_user_search_preferences_updated_at ON user_search_preferences;
DROP TRIGGER IF EXISTS trigger_property_embeddings_updated_at ON property_embeddings;

DROP FUNCTION IF EXISTS update_search_embedding_usage();

DROP TABLE IF EXISTS search_metrics;
DROP TABLE IF EXISTS user_search_preferences;
DROP TABLE IF EXISTS property_similarities;
DROP TABLE IF EXISTS search_embeddings;
DROP TABLE IF EXISTS property_embeddings;

-- Note: We don't drop the vector extension as other tables might use it
-- DROP EXTENSION IF EXISTS vector;