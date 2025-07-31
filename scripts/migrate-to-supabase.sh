#!/bin/bash

# Migrate to Supabase Script
# This script helps migrate from local PostgreSQL to Supabase

set -e

echo "🚀 Compozit Spot - Supabase Migration"
echo "====================================="

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Check if Supabase CLI is installed
if ! command -v supabase &> /dev/null; then
    echo -e "${YELLOW}Installing Supabase CLI...${NC}"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        brew install supabase/tap/supabase
    else
        npm install -g supabase
    fi
fi

echo -e "\n${BLUE}Step 1: Supabase Project Setup${NC}"
echo "Please provide your Supabase project details:"

read -p "Enter your Supabase Project URL (https://xxx.supabase.co): " SUPABASE_URL
read -p "Enter your Supabase Anon Key: " SUPABASE_ANON_KEY
read -s -p "Enter your Supabase Service Role Key: " SUPABASE_SERVICE_KEY
echo

# Validate inputs
if [[ -z "$SUPABASE_URL" || -z "$SUPABASE_ANON_KEY" || -z "$SUPABASE_SERVICE_KEY" ]]; then
    echo -e "${RED}❌ All Supabase credentials are required${NC}"
    exit 1
fi

# Extract project ID from URL
PROJECT_ID=$(echo $SUPABASE_URL | sed 's/https:\/\/\([^.]*\).supabase.co/\1/')

echo -e "\n${BLUE}Step 2: Update Environment Configuration${NC}"

# Update backend .env
cat > .env << EOF
# Environment Configuration
ENVIRONMENT=development
PORT=8080

# Supabase Database Configuration
DATABASE_URL=postgresql://postgres:[YOUR-PASSWORD]@db.${PROJECT_ID}.supabase.co:5432/postgres?sslmode=require
SUPABASE_URL=${SUPABASE_URL}
SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}
SUPABASE_SERVICE_KEY=${SUPABASE_SERVICE_KEY}

# Redis Configuration (we'll use Upstash)
REDIS_URL=redis://localhost:6379

# AI Configuration
ANTHROPIC_API_KEY=your_anthropic_api_key_here

# Map Configuration  
MAPBOX_ACCESS_TOKEN=pk.eyJ1IjoiaW9hbi1zIiwiYSI6ImNsc25meXZobzAzd3Myam5zajRlbW10bGIifQ.TC2Aj-5rd5Fc0GCvoiEQmQ

# Security
JWT_SECRET=your_jwt_secret_here

# Logging
LOG_LEVEL=info

# Performance
MAX_DB_CONNECTIONS=10
ENABLE_TLS=true
EOF

# Update frontend .env
cat > web/.env << EOF
# Supabase Configuration
VITE_SUPABASE_URL=${SUPABASE_URL}
VITE_SUPABASE_ANON_KEY=${SUPABASE_ANON_KEY}

# API Configuration
VITE_API_BASE_URL=http://localhost:8080
VITE_WS_URL=ws://localhost:8080

# Map Configuration
VITE_MAPBOX_ACCESS_TOKEN=pk.eyJ1IjoiaW9hbi1zIiwiYSI6ImNsc25meXZobzAzd3Myam5zajRlbW10bGIifQ.TC2Aj-5rd5Fc0GCvoiEQmQ

# Environment
VITE_ENVIRONMENT=development
EOF

echo -e "${GREEN}✅ Environment files updated${NC}"

echo -e "\n${BLUE}Step 3: Initialize Supabase Project${NC}"

# Login to Supabase (if not already logged in)
supabase login || true

# Link to existing project
supabase link --project-ref $PROJECT_ID

echo -e "\n${BLUE}Step 4: Enable Required Extensions${NC}"

# Create SQL file for extensions
cat > supabase/migrations/000_enable_extensions.sql << 'EOF'
-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS vector;

-- Grant permissions
GRANT USAGE ON SCHEMA public TO postgres, anon, authenticated, service_role;
GRANT ALL ON ALL TABLES IN SCHEMA public TO postgres, anon, authenticated, service_role;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO postgres, anon, authenticated, service_role;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO postgres, anon, authenticated, service_role;

-- Enable Row Level Security
ALTER TABLE IF EXISTS users ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS properties ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS chat_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS chat_messages ENABLE ROW LEVEL SECURITY;

-- Basic RLS policies (you can customize these)
CREATE POLICY "Users can view their own data" ON users
    FOR ALL USING (auth.uid() = id);

CREATE POLICY "Properties are publicly readable" ON properties
    FOR SELECT USING (true);

CREATE POLICY "Users can manage their chat sessions" ON chat_sessions
    FOR ALL USING (auth.uid() = user_id);

CREATE POLICY "Users can manage their chat messages" ON chat_messages
    FOR ALL USING (
        auth.uid() IN (
            SELECT user_id FROM chat_sessions WHERE id = chat_messages.session_id
        )
    );
EOF

echo -e "\n${BLUE}Step 5: Run Migrations${NC}"

# Copy existing migrations to Supabase format
mkdir -p supabase/migrations

# Convert existing migrations
cp migrations/001_initial_schema.up.sql supabase/migrations/001_initial_schema.sql
cp migrations/002_sample_data.up.sql supabase/migrations/002_sample_data.sql
cp migrations/003_scraping_tables.up.sql supabase/migrations/003_scraping_tables.sql
cp migrations/004_vector_search.up.sql supabase/migrations/004_vector_search.sql
cp migrations/005_tile_optimization.up.sql supabase/migrations/005_tile_optimization.sql

# Push migrations to Supabase
supabase db push

echo -e "${GREEN}✅ Migrations applied to Supabase${NC}"

echo -e "\n${BLUE}Step 6: Set up Redis (Upstash)${NC}"
echo "For production Redis, we recommend Upstash:"
echo "1. Go to https://upstash.com/"
echo "2. Create a Redis database"
echo "3. Copy the Redis URL"
echo "4. Update REDIS_URL in your .env file"

echo -e "\n${BLUE}Step 7: Update Go Application${NC}"

# Create Supabase Go client setup
cat > internal/database/supabase.go << 'EOF'
package database

import (
    "database/sql"
    "fmt"
    "os"
    
    _ "github.com/lib/pq"
)

// ConnectSupabase establishes connection to Supabase PostgreSQL
func ConnectSupabase() (*sql.DB, error) {
    databaseURL := os.Getenv("DATABASE_URL")
    if databaseURL == "" {
        return nil, fmt.Errorf("DATABASE_URL environment variable is required")
    }
    
    db, err := sql.Open("postgres", databaseURL)
    if err != nil {
        return nil, fmt.Errorf("failed to open database: %w", err)
    }
    
    // Test the connection
    if err := db.Ping(); err != nil {
        return nil, fmt.Errorf("failed to ping database: %w", err)
    }
    
    // Set connection pool settings for Supabase
    db.SetMaxOpenConns(10)
    db.SetMaxIdleConns(5)
    
    return db, nil
}
EOF

echo -e "${GREEN}✅ Supabase client created${NC}"

echo -e "\n${BLUE}Step 8: Update Frontend for Supabase${NC}"

# Add Supabase client to frontend
cd web
npm install @supabase/supabase-js
cd ..

# Create Supabase client
cat > web/src/lib/supabase.ts << 'EOF'
import { createClient } from '@supabase/supabase-js'

const supabaseUrl = import.meta.env.VITE_SUPABASE_URL
const supabaseAnonKey = import.meta.env.VITE_SUPABASE_ANON_KEY

if (!supabaseUrl || !supabaseAnonKey) {
    throw new Error('Missing Supabase environment variables')
}

export const supabase = createClient(supabaseUrl, supabaseAnonKey)

// Helper functions for common operations
export const auth = supabase.auth
export const storage = supabase.storage
export const realtime = supabase.realtime
EOF

echo -e "${GREEN}✅ Supabase frontend client created${NC}"

echo -e "\n${GREEN}🎉 Migration to Supabase Complete!${NC}"
echo -e "\n${YELLOW}Next Steps:${NC}"
echo "1. Get your database password from Supabase dashboard"
echo "2. Update the DATABASE_URL in .env with your actual password"
echo "3. Set up Upstash Redis and update REDIS_URL"
echo "4. Test the application:"
echo "   - Backend: ./run-backend.sh"
echo "   - Frontend: ./run-frontend.sh"
echo ""
echo -e "${BLUE}Supabase Dashboard:${NC} ${SUPABASE_URL}"
echo -e "${BLUE}Your Project ID:${NC} ${PROJECT_ID}"
echo ""
echo -e "${GREEN}Benefits of Supabase:${NC}"
echo "✅ Built-in authentication"
echo "✅ Real-time subscriptions"
echo "✅ Vector search with pgvector"
echo "✅ Automatic API generation"
echo "✅ Built-in storage for images"
echo "✅ Edge functions for scraping"
echo ""
echo "Happy coding! 🚀"
EOF

chmod +x scripts/migrate-to-supabase.sh
EOF