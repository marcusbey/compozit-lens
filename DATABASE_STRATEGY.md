# 🗄️ Compozit Spot - Complete Database Strategy

## 🎯 Current Database Requirements Analysis

### What We Need to Handle:
1. **Geospatial Data**: Property locations, boundaries, environmental layers
2. **Real Estate Listings**: Scraped from multiple sources daily
3. **Vector Embeddings**: For AI semantic search
4. **Tile Serving**: For fast map rendering (pg_tileserv)
5. **User Data**: Chat sessions, preferences, search history
6. **High Performance**: Sub-second search across millions of properties

## 🏗️ Database Architecture Strategy

### Current Schema (What We Have)
```sql
-- Core tables we created:
properties          -- Property listings with PostGIS location
users              -- User accounts and preferences
chat_sessions      -- Conversation history
chat_messages      -- Individual messages
environmental_data -- Risk assessments (flood, fire, etc.)
```

### What We Need to Add for Full Functionality

#### 1. **Scraping & Data Pipeline Tables**
```sql
-- Track scraping jobs
CREATE TABLE scraping_jobs (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    source VARCHAR(50) NOT NULL,          -- duproprio, centris, etc.
    status VARCHAR(20) DEFAULT 'pending', -- pending, running, completed, failed
    started_at TIMESTAMP WITH TIME ZONE,
    completed_at TIMESTAMP WITH TIME ZONE,
    properties_found INTEGER DEFAULT 0,
    properties_new INTEGER DEFAULT 0,
    properties_updated INTEGER DEFAULT 0,
    error_message TEXT,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Store raw scraped data before processing
CREATE TABLE raw_listings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    job_id UUID REFERENCES scraping_jobs(id),
    source VARCHAR(50) NOT NULL,
    external_id VARCHAR(255) NOT NULL,
    raw_data JSONB NOT NULL,              -- Full scraped HTML/JSON
    processed BOOLEAN DEFAULT FALSE,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(source, external_id)
);

-- Track data quality and validation
CREATE TABLE data_quality_checks (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    property_id UUID REFERENCES properties(id),
    check_type VARCHAR(50),               -- address_validation, price_validation, etc.
    status VARCHAR(20),                   -- passed, failed, warning
    details JSONB,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

#### 2. **Vector Search Tables**
```sql
-- Store embeddings separately for performance
CREATE TABLE property_embeddings (
    property_id UUID PRIMARY KEY REFERENCES properties(id) ON DELETE CASCADE,
    description_embedding VECTOR(1536),   -- Claude/OpenAI embeddings
    description_fr_embedding VECTOR(1536),
    features_embedding VECTOR(1536),      -- Embedded features array
    combined_embedding VECTOR(1536),      -- All text combined
    embedding_model VARCHAR(50) DEFAULT 'claude-3',
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- For semantic search queries
CREATE TABLE search_embeddings (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    query_text TEXT NOT NULL,
    language VARCHAR(2) DEFAULT 'en',
    embedding VECTOR(1536),
    created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- Create vector similarity index
CREATE INDEX ON property_embeddings USING ivfflat (description_embedding vector_cosine_ops);
CREATE INDEX ON property_embeddings USING ivfflat (combined_embedding vector_cosine_ops);
```

#### 3. **Map Tile Optimization Tables**
```sql
-- Pre-computed tile data for performance
CREATE TABLE map_tiles_cache (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    z INTEGER NOT NULL,                   -- Zoom level
    x INTEGER NOT NULL,                   -- Tile X
    y INTEGER NOT NULL,                   -- Tile Y  
    layer_name VARCHAR(50) NOT NULL,      -- properties, environmental, etc.
    tile_data BYTEA,                      -- Cached tile data
    properties_count INTEGER,
    last_updated TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
    
    UNIQUE(z, x, y, layer_name)
);

-- Spatial indexes for tile generation
CREATE INDEX idx_properties_tile_z10 ON properties USING GIST(ST_SnapToGrid(location, 0.01));
CREATE INDEX idx_properties_tile_z14 ON properties USING GIST(ST_SnapToGrid(location, 0.001));
```

## 🌐 Database Provider Comparison

### Option 1: Supabase (Recommended for MVP)

**✅ Pros:**
- Built-in PostGIS support
- Real-time subscriptions
- Built-in auth and API
- Vector similarity search (pgvector)
- Edge functions for scraping
- Built-in storage for images
- Generous free tier
- Excellent DX with dashboard

**❌ Cons:**
- Limited control over performance tuning
- Vendor lock-in
- pg_tileserv requires custom setup
- Limited connection pooling
- Scaling limitations on free tier

**Cost:** $25/month for production, includes:
- 8GB database
- 100GB bandwidth  
- 50GB storage
- Vector search included

### Option 2: Render PostgreSQL

**✅ Pros:**
- Full PostgreSQL control
- Can install pg_tileserv
- Good performance
- Automatic backups
- Simple pricing

**❌ Cons:**
- No built-in vector search (need pgvector extension)
- No real-time features
- Manual auth implementation
- Less integrated ecosystem

**Cost:** $25/month for 4GB RAM, 40GB storage

### Option 3: Railway

**✅ Pros:**
- Excellent developer experience
- Easy deployment
- Built-in Redis
- Good for full-stack apps

**❌ Cons:**
- More expensive for databases
- Limited PostgreSQL-specific features

### Option 4: Self-Hosted (DigitalOcean, AWS RDS)

**✅ Pros:**
- Full control
- Can optimize for performance
- Custom extensions
- Cost-effective at scale

**❌ Cons:**
- More maintenance
- Security responsibility
- Backup management
- DevOps complexity

## 🏆 **Recommended Strategy: Hybrid Approach**

### Phase 1: MVP (Supabase)
```
Supabase PostgreSQL + pgvector
├── Fast development
├── Built-in vector search
├── Real-time features
└── Easy scaling to 10K+ properties
```

### Phase 2: Scale (Self-hosted + CDN)
```
Primary: Self-hosted PostgreSQL cluster
├── Master-slave replication
├── pg_tileserv for map tiles
├── Dedicated vector search
└── Redis cluster for caching

CDN: CloudFlare for tile serving
├── Global edge caching
├── Automatic optimization
└── DDoS protection
```

## 📊 Data Flow Architecture

### 1. **Scraping Pipeline**
```
Daily Cron Jobs → Scraper Services → Raw Data → Processing → Clean Data → Embeddings
     ↓              ↓                    ↓            ↓           ↓           ↓
┌─────────────┐ ┌──────────┐ ┌─────────────┐ ┌──────────┐ ┌─────────┐ ┌──────────┐
│   Sources   │ │  Queue   │ │raw_listings │ │Validation│ │properties│ │embeddings│
│ DuProprio   │ │  Redis   │ │   Table     │ │  Logic   │ │  Table   │ │  Table   │
│  Centris    │ │Background│ │             │ │          │ │         │ │          │
│   MLS       │ │  Jobs    │ │             │ │          │ │         │ │          │
└─────────────┘ └──────────┘ └─────────────┘ └──────────┘ └─────────┘ └──────────┘
```

### 2. **Search Pipeline**
```
User Query → Claude AI → Search Embedding → Vector Similarity → Spatial Filter → Results
     ↓            ↓            ↓                    ↓                ↓           ↓
"2 acre lot  → Structure → [0.1,0.3,0.8...] → Cosine Distance → PostGIS → Properties
near Montreal   Query                                                        + Scores
under $200k"
```

### 3. **Map Tile Pipeline**
```
Zoom/Pan → Tile Request → Cache Check → Generate Tile → PostGIS Query → Vector Tile
    ↓           ↓            ↓              ↓              ↓              ↓
  User     /tiles/14/x/y → Redis/DB → pg_tileserv → SELECT geom → MVT Format
  Action                   Cache      OR Custom      FROM props   Return
```

## 🛠️ Implementation Steps

### Step 1: Enhance Current Schema (1 day)
```sql
-- Add vector support
CREATE EXTENSION IF NOT EXISTS vector;

-- Add scraping tables
\i migrations/003_scraping_tables.up.sql

-- Add vector tables  
\i migrations/004_vector_search.up.sql

-- Add tile optimization
\i migrations/005_tile_optimization.up.sql
```

### Step 2: Implement Scraping Agents (3-5 days)
```go
// Create scraping agents
internal/agents/scraper_agent.go      // Orchestrates scraping
internal/scrapers/duproprio.go        // DuProprio scraper
internal/scrapers/centris.go          // Centris scraper
internal/scrapers/mls.go              // MLS scraper (if accessible)

// Processing pipeline
internal/processors/data_cleaner.go   // Clean and validate
internal/processors/embedder.go       // Generate embeddings
internal/processors/geocoder.go       // Enhance location data
```

### Step 3: Vector Search Implementation (2-3 days)
```go
// Enhanced search with vectors
internal/services/vector_search.go    // Semantic search
internal/agents/property_agent.go     // Enhanced with vectors
```

### Step 4: Tile Server Setup (1-2 days)
```bash
# Option A: pg_tileserv (recommended)
docker run -p 7800:7800 -e DATABASE_URL=... pramsey/pg_tileserv

# Option B: Custom tile generation
internal/services/tile_service.go
```

## 📈 Performance Optimization Strategy

### Database Optimization
```sql
-- Spatial indexes for different zoom levels
CREATE INDEX idx_props_z10 ON properties USING GIST(ST_SnapToGrid(location, 0.01));
CREATE INDEX idx_props_z14 ON properties USING GIST(ST_SnapToGrid(location, 0.001));

-- Vector indexes
CREATE INDEX ON property_embeddings USING ivfflat (combined_embedding vector_cosine_ops)
WITH (lists = 100);

-- Composite indexes for common queries
CREATE INDEX idx_props_price_status ON properties(price, status) WHERE status = 'available';
CREATE INDEX idx_props_size_type ON properties(size, type);
```

### Caching Strategy
```
Level 1: Redis (Hot data - 1 hour TTL)
├── Recent search results
├── Popular property details
└── User session data

Level 2: Application Cache (Warm data - 24 hour TTL)  
├── Geocoding results
├── Environmental data
└── Tile cache

Level 3: CDN (Cold data - 7 day TTL)
├── Map tiles
├── Property images
└── Static assets
```

## 💰 Cost Analysis

### MVP Phase (Supabase)
```
Supabase Pro: $25/month
├── 8GB database
├── Vector search included
├── 100GB bandwidth
└── Real-time features

Additional services:
├── Redis (Upstash): $10/month
├── Image storage: $5/month
└── Total: ~$40/month
```

### Scale Phase (100k+ properties)
```
Database cluster: $200/month
├── Primary + replica
├── 32GB RAM, 500GB SSD
└── High performance

CDN + Caching: $50/month
├── CloudFlare Pro
├── Redis cluster
└── Image optimization

Total: ~$250/month for high-scale
```

## 🎯 Next Actions

1. **Migrate to Supabase** (recommended first step)
2. **Implement scraping pipeline** 
3. **Add vector search**
4. **Set up tile serving**
5. **Optimize performance**

Would you like me to start with any specific part of this implementation?