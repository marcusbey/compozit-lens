# 🔌 Supabase + MCP Integration Guide

## 🎯 Can You Use Supabase as Your Complete Database? **YES!**

Supabase is perfect for Compozit Spot because it provides:
- ✅ **PostgreSQL + PostGIS** (geospatial data)
- ✅ **pgvector** (AI embeddings)
- ✅ **Real-time subscriptions** (chat/map updates)
- ✅ **Built-in auth** (user management)
- ✅ **Edge functions** (for scraping)
- ✅ **Storage** (property images)
- ✅ **Auto-generated APIs** (REST + GraphQL)

## 🔗 MCP (Model Context Protocol) Connection Options

### Option 1: Direct Supabase MCP Integration ✅ **RECOMMENDED**

There are official and community MCP servers for Supabase:

#### **A. Official Supabase MCP Server**
```bash
# Install Supabase MCP server
npm install -g @supabase/mcp-server

# Or use with Claude Desktop
npx @supabase/mcp-server
```

**Configuration in Claude Desktop:**
```json
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": ["@supabase/mcp-server"],
      "env": {
        "SUPABASE_URL": "https://your-project.supabase.co",
        "SUPABASE_SERVICE_KEY": "your-service-key"
      }
    }
  }
}
```

#### **B. PostgreSQL MCP Server (Works with Supabase)**
```bash
# Install PostgreSQL MCP server
npm install -g @modelcontextprotocol/server-postgres

# Configuration
{
  "mcpServers": {
    "postgres": {
      "command": "npx",
      "args": ["@modelcontextprotocol/server-postgres"],
      "env": {
        "POSTGRES_CONNECTION_STRING": "postgresql://postgres:password@db.your-project.supabase.co:5432/postgres"
      }
    }
  }
}
```

### Option 2: Custom MCP Server for Compozit ✨ **POWERFUL**

Create a custom MCP server specifically for your real estate data:

```typescript
// mcp-server-compozit.ts
import { Server } from '@modelcontextprotocol/sdk/server/index.js';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { createClient } from '@supabase/supabase-js';

const supabase = createClient(
  process.env.SUPABASE_URL!,
  process.env.SUPABASE_SERVICE_KEY!
);

const server = new Server({
  name: 'compozit-property-server',
  version: '1.0.0',
}, {
  capabilities: {
    resources: {},
    tools: {},
  },
});

// Tool: Search properties with natural language
server.setRequestHandler('tools/call', async (request) => {
  const { name, arguments: args } = request.params;
  
  if (name === 'search_properties') {
    const { query, location, priceRange, propertyTypes } = args;
    
    let supabaseQuery = supabase
      .from('properties')
      .select('*');
    
    // Apply filters
    if (location) {
      // Use PostGIS for location search
      supabaseQuery = supabaseQuery.rpc('search_near_location', {
        search_location: location,
        radius_km: 10
      });
    }
    
    if (priceRange) {
      supabaseQuery = supabaseQuery
        .gte('price', priceRange.min || 0)
        .lte('price', priceRange.max || 999999999);
    }
    
    if (propertyTypes?.length) {
      supabaseQuery = supabaseQuery.in('type', propertyTypes);
    }
    
    const { data, error } = await supabaseQuery.limit(50);
    
    if (error) throw error;
    
    return {
      content: [{
        type: 'text',
        text: `Found ${data.length} properties matching your criteria:\n${
          data.map(p => `• ${p.address} - $${p.price?.toLocaleString()} - ${p.type}`).join('\n')
        }`
      }]
    };
  }
  
  if (name === 'get_property_insights') {
    const { propertyId } = args;
    
    // Get property with environmental data
    const { data: property } = await supabase
      .from('properties')
      .select(`
        *,
        environmental_data(*)
      `)
      .eq('id', propertyId)
      .single();
    
    if (!property) throw new Error('Property not found');
    
    return {
      content: [{
        type: 'text',
        text: `Property Analysis for ${property.address}:
        
**Basic Info:**
- Price: $${property.price?.toLocaleString()}
- Size: ${property.size} ${property.size_unit}
- Type: ${property.type}
- Status: ${property.status}

**Location Analysis:**
- Coordinates: ${property.latitude}, ${property.longitude}
- City: ${property.city}, ${property.province}

**Environmental Factors:**
- Flood Risk: ${property.environmental_data?.[0]?.flood_risk || 'Unknown'}
- Fire Risk: ${property.environmental_data?.[0]?.fire_risk || 'Unknown'}
- Air Quality: ${property.environmental_data?.[0]?.air_quality || 'Unknown'}

**Investment Potential:**
${property.sustainability_score ? `- Sustainability Score: ${property.sustainability_score}/10` : ''}
- Listing Age: ${Math.floor((Date.now() - new Date(property.listing_date).getTime()) / (1000 * 60 * 60 * 24))} days`
      }]
    };
  }
  
  throw new Error(`Unknown tool: ${name}`);
});

// Tool: Vector similarity search
server.setRequestHandler('tools/call', async (request) => {
  if (request.params.name === 'find_similar_properties') {
    const { propertyId, limit = 5 } = request.params.arguments;
    
    // Use vector similarity search
    const { data } = await supabase.rpc('find_similar_properties', {
      target_property_id: propertyId,
      similarity_threshold: 0.7,
      max_results: limit
    });
    
    return {
      content: [{
        type: 'text',
        text: `Similar properties found:\n${
          data?.map(p => `• ${p.address} (${Math.round(p.similarity * 100)}% similar)`).join('\n')
        }`
      }]
    };
  }
});

// Start server
const transport = new StdioServerTransport();
server.connect(transport);
```

## 🏗️ Complete Supabase Setup for Compozit

### Step 1: Create Supabase Project
```bash
# Use the migration script I created
./scripts/migrate-to-supabase.sh
```

### Step 2: Enable Required Extensions
```sql
-- In Supabase SQL Editor
CREATE EXTENSION IF NOT EXISTS postgis;
CREATE EXTENSION IF NOT EXISTS vector;
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
```

### Step 3: Apply All Migrations
```bash
# Copy all migrations to Supabase format
supabase db push
```

### Step 4: Set Up MCP Integration

**Option A: Use Official MCP Servers**
```json
// Claude Desktop configuration
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": ["@supabase/mcp-server"],
      "env": {
        "SUPABASE_URL": "https://your-project.supabase.co",
        "SUPABASE_SERVICE_KEY": "your-service-key"
      }
    }
  }
}
```

**Option B: Custom Compozit MCP Server**
```bash
# Create custom MCP server
npm init -y
npm install @modelcontextprotocol/sdk @supabase/supabase-js
# Add the TypeScript code above
npx tsx mcp-server-compozit.ts
```

## 🎯 Benefits of Supabase + MCP

### **Direct Database Access Through Claude**
- 🔍 **Query properties**: "Show me all available lots under $200k in Montreal"
- 📊 **Get analytics**: "What's the average price of properties in this area?"
- 🗺️ **Spatial queries**: "Find properties within 5km of this location"
- 🧠 **Vector search**: "Find properties similar to this one"

### **Real-time Capabilities**
- ⚡ **Live updates**: Properties update in real-time across all clients
- 💬 **Chat sync**: Conversations sync across devices
- 🗺️ **Map updates**: New properties appear instantly

### **Built-in Features**
- 🔐 **Authentication**: User login/signup handled
- 📁 **File Storage**: Property images stored automatically  
- 🔌 **APIs**: REST and GraphQL APIs auto-generated
- 📱 **Mobile Ready**: Works with React Native

## 🚀 Implementation Steps

### Step 1: Set Up Supabase (30 minutes)
```bash
# Run migration script
./scripts/migrate-to-supabase.sh

# Update your .env files with Supabase credentials
```

### Step 2: Configure MCP (15 minutes)
```bash
# Install MCP server
npm install -g @supabase/mcp-server

# Add to Claude Desktop config
```

### Step 3: Test Integration (15 minutes)
```bash
# Test in Claude Desktop:
# "Show me properties in Montreal under $300k"
# "Find waterfront properties"
# "Get environmental data for property XYZ"
```

## 🌟 **Why This is Powerful for Compozit**

1. **🧠 AI-Native Database**: Claude can directly query your property data
2. **🔄 Real-time Everything**: Chat, maps, properties all update live
3. **📈 Scalable**: Handles millions of properties + embeddings
4. **🛡️ Secure**: Row-level security built-in
5. **💰 Cost-Effective**: $25/month vs. $100s for equivalent setup
6. **🚀 Fast Development**: No complex database setup needed

## 🎯 **Recommendation**

**Yes, absolutely use Supabase as your complete database solution!** Here's why:

✅ **All-in-One**: Database + Real-time + Auth + Storage + APIs
✅ **MCP Ready**: Direct integration with Claude Desktop
✅ **Production Ready**: Used by 1000s of companies
✅ **Developer Friendly**: Amazing dashboard and tools
✅ **Cost Effective**: Everything included for $25/month

**Next Steps:**
1. Run `./scripts/migrate-to-supabase.sh`
2. Set up MCP integration
3. Start building your scraping agents
4. You'll have a production-ready system in days, not weeks!

Would you like me to help you set up the Supabase migration right now?