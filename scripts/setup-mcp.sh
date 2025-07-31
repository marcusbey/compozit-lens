#!/bin/bash

echo "🔌 Setting up MCP Integration for Compozit Spot"
echo "=============================================="

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${BLUE}This will connect Claude Desktop to your Supabase database${NC}"
echo -e "${YELLOW}You'll need:${NC}"
echo "1. Supabase Project URL (https://xxx.supabase.co)"
echo "2. Supabase Personal Access Token"
echo "3. Database Password"
echo ""

# Get Supabase credentials
read -p "Enter your Supabase Project URL: " SUPABASE_URL
read -p "Enter your Supabase Personal Access Token: " SUPABASE_TOKEN
read -s -p "Enter your Database Password: " DB_PASSWORD
echo ""

# Validate inputs
if [[ -z "$SUPABASE_URL" || -z "$SUPABASE_TOKEN" || -z "$DB_PASSWORD" ]]; then
    echo -e "${RED}❌ All credentials are required${NC}"
    exit 1
fi

# Extract project reference from URL
PROJECT_REF=$(echo $SUPABASE_URL | sed 's/https:\/\/\([^.]*\).supabase.co.*/\1/')

if [[ -z "$PROJECT_REF" ]]; then
    echo -e "${RED}❌ Could not extract project reference from URL${NC}"
    echo "Make sure your URL is in format: https://xxx.supabase.co"
    exit 1
fi

echo -e "${GREEN}✅ Project Reference: $PROJECT_REF${NC}"

# Test MCP servers availability
echo -e "\n${BLUE}Testing MCP servers...${NC}"

echo "Testing Supabase MCP server..."
if npx -y @supabase/mcp-server-supabase@latest --help >/dev/null 2>&1; then
    echo -e "${GREEN}✅ Supabase MCP server is available${NC}"
else
    echo -e "${YELLOW}⚠️  Supabase MCP server test failed, but will try to use it anyway${NC}"
fi

echo "Testing PostgreSQL MCP server..."
if npx -y @henkey/postgres-mcp-server --help >/dev/null 2>&1; then
    echo -e "${GREEN}✅ PostgreSQL MCP server is available${NC}"
else
    echo -e "${YELLOW}⚠️  PostgreSQL MCP server not available, installing...${NC}"
    npm install -g @henkey/postgres-mcp-server
fi

# Determine Claude Desktop config directory
CLAUDE_CONFIG_DIR=""
if [[ "$OSTYPE" == "darwin"* ]]; then
    CLAUDE_CONFIG_DIR="$HOME/Library/Application Support/Claude"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    CLAUDE_CONFIG_DIR="$HOME/.config/claude"
else
    # Windows or other
    CLAUDE_CONFIG_DIR="$HOME/.claude"
fi

echo -e "\n${BLUE}Creating Claude Desktop configuration...${NC}"
mkdir -p "$CLAUDE_CONFIG_DIR"

# Backup existing config if it exists
if [[ -f "$CLAUDE_CONFIG_DIR/claude_desktop_config.json" ]]; then
    cp "$CLAUDE_CONFIG_DIR/claude_desktop_config.json" "$CLAUDE_CONFIG_DIR/claude_desktop_config.json.backup"
    echo -e "${YELLOW}📋 Backed up existing config to claude_desktop_config.json.backup${NC}"
fi

# Create Claude Desktop configuration with both servers
cat > "$CLAUDE_CONFIG_DIR/claude_desktop_config.json" << EOF
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": [
        "-y",
        "@supabase/mcp-server-supabase@latest",
        "--read-only",
        "--project-ref=$PROJECT_REF"
      ],
      "env": {
        "SUPABASE_ACCESS_TOKEN": "$SUPABASE_TOKEN"
      }
    },
    "postgres-compozit": {
      "command": "npx",
      "args": ["-y", "@henkey/postgres-mcp-server"],
      "env": {
        "DATABASE_URL": "postgresql://postgres:$DB_PASSWORD@db.$PROJECT_REF.supabase.co:5432/postgres?sslmode=require"
      }
    }
  }
}
EOF

echo -e "${GREEN}✅ Claude Desktop configuration created at:${NC}"
echo "   $CLAUDE_CONFIG_DIR/claude_desktop_config.json"

# Create test queries file
cat > compozit-mcp-test-queries.md << 'EOF'
# 🧪 Test Queries for Claude Desktop + Supabase MCP

Once you restart Claude Desktop, try these queries:

## Basic Database Tests

**Test 1: Schema Inspection**
```
Show me the schema of the properties table
```

**Test 2: Simple Query** 
```
Query the properties table and show me the first 5 available properties
```

**Test 3: Count Properties**
```
How many properties do we have in total? Group by status
```

## Geospatial Queries

**Test 4: Location-based Search**
```
Find all properties within 10km of Montreal (45.5017, -73.5673) using PostGIS
```

**Test 5: Properties by City**
```
Show me the count of properties by city, ordered by count
```

## Advanced Queries

**Test 6: Price Analysis**
```
What's the average, min, and max price of available properties by property type?
```

**Test 7: Recent Listings**
```
Show me properties listed in the last 30 days, ordered by listing_date
```

**Test 8: Environmental Data**
```
Show me properties with their environmental risk data (flood_risk, fire_risk)
```

## Vector Search (if embeddings are available)

**Test 9: Similar Properties**
```
If we have embeddings, find properties similar to a specific property ID
```

## Data Quality Checks

**Test 10: Data Quality**
```
Check for properties with missing essential data (price, location, address)
```
EOF

echo -e "${GREEN}✅ Created test queries file: compozit-mcp-test-queries.md${NC}"

echo -e "\n${YELLOW}🔄 Next Steps:${NC}"
echo "1. ${BLUE}Restart Claude Desktop completely${NC}"
echo "2. Look for MCP tools in the Claude interface"
echo "3. Try the test queries in compozit-mcp-test-queries.md"
echo "4. You should see database results directly in Claude!"

echo -e "\n${GREEN}🎉 MCP Setup Complete!${NC}"
echo -e "\n${BLUE}Configuration Details:${NC}"
echo "• Supabase URL: $SUPABASE_URL"  
echo "• Project Ref: $PROJECT_REF"
echo "• Config Location: $CLAUDE_CONFIG_DIR"
echo "• Servers: Supabase MCP + PostgreSQL MCP"

echo -e "\n${YELLOW}💡 Pro Tip:${NC}"
echo "Once connected, you can ask Claude to:"
echo "• Analyze your property data"
echo "• Write complex SQL queries"
echo "• Generate database insights"
echo "• Create data reports"
echo "• Debug database issues"

echo -e "\n${GREEN}Happy querying! 🚀${NC}"