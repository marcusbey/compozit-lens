-- Vector search and semantic capabilities

-- Enable vector extension (pgvector)
CREATE EXTENSION IF NOT EXISTS vector;

-- Store embeddings separately for performance
CREATE TABLE property_embeddings (
    property_id UUID PRIMARY KEY REFERENCES properties(id) ON DELETE CASCADE,
    description_embedding VECTOR(1536),   -- Claude/OpenAI embeddings (1536 dimensions)
    description_fr_embedding VECTOR(1536), -- French embeddings
    features_embedding VECTOR(384),       -- Smaller embedding for features (sentence-transformers)
    combined_embedding VECTOR(1536),      -- All text combined
    address_embedding VECTOR(384),        -- Address/location embedding
    embedding_model VARCHAR(50) DEFAULT 'claude-3-haiku',
    embedding_version INTEGER DEFAULT 1,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Store search query embeddings for caching
CREATE TABLE search_embeddings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    query_text TEXT NOT NULL,
    query_hash VARCHAR(64) NOT NULL,      -- SHA256 hash for quick lookup
    language VARCHAR(2) DEFAULT 'en',
    embedding VECTOR(1536),
    model_used VARCHAR(50),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_used TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    use_count INTEGER DEFAULT 1,
    
    UNIQUE(query_hash, language)
);

-- Store similar property relationships (computed periodically)
CREATE TABLE property_similarities (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    property_a_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    property_b_id UUID NOT NULL REFERENCES properties(id) ON DELETE CASCADE,
    similarity_score DECIMAL(5,4) NOT NULL, -- 0.0000 to 1.0000
    similarity_type VARCHAR(20) DEFAULT 'semantic', -- semantic, location, features
    computed_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(property_a_id, property_b_id, similarity_type),
    CHECK (property_a_id != property_b_id),
    CHECK (similarity_score >= 0 AND similarity_score <= 1)
);

-- Store user search preferences learned from interactions
CREATE TABLE user_search_preferences (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    user_id UUID REFERENCES users(id) ON DELETE CASCADE,
    preference_type VARCHAR(50) NOT NULL, -- price_range, location, features, etc.
    preference_value JSONB NOT NULL,
    confidence_score DECIMAL(3,2) DEFAULT 0.5, -- How confident we are in this preference
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    last_reinforced TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(user_id, preference_type)
);

-- Track semantic search performance metrics
CREATE TABLE search_metrics (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    query_text TEXT NOT NULL,
    language VARCHAR(2) DEFAULT 'en',
    results_count INTEGER NOT NULL,
    response_time_ms INTEGER NOT NULL,
    user_clicked_result BOOLEAN DEFAULT FALSE,
    clicked_result_rank INTEGER,           -- Which result was clicked (1-based)
    user_satisfied BOOLEAN,                -- Did user continue searching?
    embedding_time_ms INTEGER,             -- Time to generate embedding
    search_time_ms INTEGER,                -- Time for vector search
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Vector similarity indexes (HNSW is better for high-dimensional vectors)
CREATE INDEX idx_property_embeddings_description 
    ON property_embeddings USING hnsw (description_embedding vector_cosine_ops);

CREATE INDEX idx_property_embeddings_description_fr 
    ON property_embeddings USING hnsw (description_fr_embedding vector_cosine_ops);

CREATE INDEX idx_property_embeddings_combined 
    ON property_embeddings USING hnsw (combined_embedding vector_cosine_ops);

CREATE INDEX idx_property_embeddings_features 
    ON property_embeddings USING hnsw (features_embedding vector_cosine_ops);

CREATE INDEX idx_property_embeddings_address 
    ON property_embeddings USING hnsw (address_embedding vector_cosine_ops);

-- Search embeddings indexes
CREATE INDEX idx_search_embeddings_hash ON search_embeddings(query_hash, language);
CREATE INDEX idx_search_embeddings_created ON search_embeddings(created_at DESC);
CREATE INDEX idx_search_embeddings_usage ON search_embeddings(use_count DESC, last_used DESC);

-- Property similarities indexes
CREATE INDEX idx_property_similarities_a ON property_similarities(property_a_id, similarity_score DESC);
CREATE INDEX idx_property_similarities_b ON property_similarities(property_b_id, similarity_score DESC);
CREATE INDEX idx_property_similarities_score ON property_similarities(similarity_score DESC, similarity_type);

-- User preferences indexes
CREATE INDEX idx_user_search_preferences_user ON user_search_preferences(user_id, preference_type);
CREATE INDEX idx_user_search_preferences_confidence ON user_search_preferences(confidence_score DESC);

-- Search metrics indexes
CREATE INDEX idx_search_metrics_created ON search_metrics(created_at DESC);
CREATE INDEX idx_search_metrics_performance ON search_metrics(response_time_ms, results_count);
CREATE INDEX idx_search_metrics_satisfaction ON search_metrics(user_satisfied, user_clicked_result);

-- Update triggers
CREATE TRIGGER trigger_property_embeddings_updated_at
    BEFORE UPDATE ON property_embeddings
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();

CREATE TRIGGER trigger_user_search_preferences_updated_at
    BEFORE UPDATE ON user_search_preferences
    FOR EACH ROW
    EXECUTE FUNCTION update_updated_at();

-- Function to update search embedding usage
CREATE OR REPLACE FUNCTION update_search_embedding_usage()
RETURNS TRIGGER AS $$
BEGIN
    NEW.last_used = NOW();
    NEW.use_count = OLD.use_count + 1;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Trigger to track search embedding usage
CREATE TRIGGER trigger_search_embeddings_usage
    BEFORE UPDATE ON search_embeddings
    FOR EACH ROW
    WHEN (OLD.query_hash = NEW.query_hash)
    EXECUTE FUNCTION update_search_embedding_usage();