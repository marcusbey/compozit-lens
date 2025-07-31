# 🔌 Working MCP Setup for Supabase + Compozit

## ✅ **Available MCP Servers (Actually Working)**

### Option 1: Official Supabase MCP Server ⭐ **RECOMMENDED**

```bash
# This one actually exists and works!
npx -y @supabase/mcp-server-supabase@latest
```

### Option 2: PostgreSQL MCP Server (Works with Supabase DB)

```bash
# Advanced PostgreSQL server with 17 tools
npm install -g @henkey/postgres-mcp-server
```

### Option 3: Multi-Database MCP Server

```bash
# Supports PostgreSQL, MySQL, SQLite, SQL Server
npx -y @executeautomation/database-server
```

## 🚀 **Quick Setup: Supabase MCP Integration**

### Step 1: Install the Correct Supabase MCP Server

```bash
# This is the real one that works
npx -y @supabase/mcp-server-supabase@latest --help
```

### Step 2: Get Your Supabase Credentials

You need:
1. **Project Reference ID**: From your Supabase URL (`https://abc123.supabase.co` → `abc123`)
2. **Personal Access Token**: From Supabase Dashboard → Settings → Access Tokens

### Step 3: Configure Claude Desktop

Create/edit your Claude Desktop configuration:

**macOS**: `~/Library/Application Support/Claude/claude_desktop_config.json`
**Windows**: `%APPDATA%\Claude\claude_desktop_config.json`

```json
{
  "mcpServers": {
    "supabase": {
      "command": "npx",
      "args": [
        "-y",
        "@supabase/mcp-server-supabase@latest",
        "--read-only",
        "--project-ref=YOUR-PROJECT-REF"
      ],
      "env": {
        "SUPABASE_ACCESS_TOKEN": "YOUR-PERSONAL-ACCESS-TOKEN"
      }
    }
  }
}
```

### Step 4: Alternative - PostgreSQL Direct Connection

If you want direct database connection instead:

```json
{
  "mcpServers": {
    "postgres": {
      "command": "npx",
      "args": ["-y", "@henkey/postgres-mcp-server"],
      "env": {
        "DATABASE_URL": "postgresql://postgres:password@db.your-project.supabase.co:5432/postgres"
      }
    }
  }
}
```

## 🎯 **Complete Working Setup Script**

Let me create a working setup script:

```bash
#!/bin/bash

echo "🔌 Setting up MCP Integration for Compozit Spot"

# Check if we have the required info
echo "You'll need:"
echo "1. Supabase Project URL"
echo "2. Supabase Personal Access Token"
echo "3. Database Password"

read -p "Enter your Supabase Project URL (https://xxx.supabase.co): " SUPABASE_URL
read -p "Enter your Supabase Personal Access Token: " SUPABASE_TOKEN
read -s -p "Enter your Database Password: " DB_PASSWORD
echo

# Extract project ID
PROJECT_REF=$(echo $SUPABASE_URL | sed 's/https:\/\/\([^.]*\).supabase.co/\1/')

echo "Project Reference: $PROJECT_REF"

# Test the Supabase MCP server
echo "Testing Supabase MCP server..."
npx -y @supabase/mcp-server-supabase@latest --help

# Create Claude Desktop config directory
CLAUDE_CONFIG_DIR=""
if [[ "$OSTYPE" == "darwin"* ]]; then
    CLAUDE_CONFIG_DIR="$HOME/Library/Application Support/Claude"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    CLAUDE_CONFIG_DIR="$HOME/.config/claude"
else
    CLAUDE_CONFIG_DIR="$HOME/.claude"
fi

mkdir -p "$CLAUDE_CONFIG_DIR"

# Create Claude Desktop configuration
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
    "postgres": {
      "command": "npx",
      "args": ["-y", "@henkey/postgres-mcp-server"],
      "env": {
        "DATABASE_URL": "postgresql://postgres:$DB_PASSWORD@db.$PROJECT_REF.supabase.co:5432/postgres"
      }
    }
  }
}
EOF

echo "✅ Claude Desktop configuration created at: $CLAUDE_CONFIG_DIR/claude_desktop_config.json"
echo ""
echo "🔄 Next steps:"
echo "1. Restart Claude Desktop"
echo "2. You should see MCP tools available in Claude"
echo "3. Try asking: 'Show me the properties table schema'"
echo "4. Or: 'Query the first 5 properties from the database'"
```

## 🧪 **Testing Your MCP Connection**

Once configured, test in Claude Desktop:

### Test 1: Basic Database Query
```
"Show me the schema of the properties table"
```

### Test 2: Property Search
```
"Query the properties table and show me all available properties under $300,000"
```

### Test 3: Geospatial Query
```
"Find all properties within 10km of Montreal using PostGIS functions"
```

### Test 4: Vector Search (if embeddings are set up)
```
"Show me properties similar to property ID xyz using vector similarity"
```

## 🎯 **What This Gives You**

With MCP connected to Supabase, Claude can:

✅ **Direct Database Access**: Query your properties without going through your API
✅ **Schema Analysis**: Understand your database structure
✅ **Complex Queries**: Perform JOIN operations across tables
✅ **Geospatial Queries**: Use PostGIS functions directly
✅ **Vector Similarity**: Search using embeddings
✅ **Data Analytics**: Generate insights from your property data

## 🚨 **Security Best Practices**

1. **Use Read-Only Access**: The `--read-only` flag prevents data modification
2. **Personal Access Token**: Don't use your service key for MCP
3. **Limit Scope**: Create tokens with minimal required permissions
4. **Environment Variables**: Keep credentials in env vars, not config files

## 🎉 **Benefits for Compozit Development**

1. **Rapid Prototyping**: Query your data directly through Claude
2. **Data Analysis**: Get insights without writing SQL
3. **Debug Help**: Claude can analyze your database structure
4. **Query Optimization**: Get suggestions for better queries
5. **Documentation**: Generate automatic schema documentation

## 🚀 **Ready to Set Up?**

Save the script above as `setup-mcp.sh` and run:

```bash
chmod +x setup-mcp.sh
./setup-mcp.sh
```

This will configure Claude Desktop to connect directly to your Supabase database! 🎯