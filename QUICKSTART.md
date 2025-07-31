# 🚀 Compozit Spot - Quick Start Guide

## 📊 Application Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        USER BROWSER                             │
│  ┌─────────────────────────┐    ┌─────────────────────────┐   │
│  │     SvelteKit App       │    │      Chat Interface     │   │
│  │   localhost:5173        │    │    (Socket.io Client)   │   │
│  │                         │    │                         │   │
│  │  ┌─────────────────┐   │    │  User: "Find 2-acre    │   │
│  │  │   Mapbox Map    │   │    │   lot near Montreal"   │   │
│  │  │                 │   │    └────────────┬────────────┘   │
│  │  │  🏠 🏠 🏠      │   │                 │                 │
│  │  │    🏠 🏠        │   │                 │ WebSocket       │
│  │  └─────────────────┘   │                 ↓                 │
│  └─────────────────────────┘                                   │
└─────────────────────────────────────────────┼───────────────────┘
                                              │
                    HTTP/WebSocket            │
                    ══════════════════════════╪═══════════════════
                                              │
┌─────────────────────────────────────────────┼───────────────────┐
│                   GO BACKEND SERVER          ↓                   │
│                    localhost:8080                                │
│                                                                  │
│  ┌──────────────┐     ┌──────────────┐    ┌──────────────┐    │
│  │   Gin HTTP   │────▶│ Chat Service │───▶│ Search Agent │    │
│  │   Router     │     └──────────────┘    └──────┬───────┘    │
│  └──────────────┘                                 │            │
│         │                                         │ Claude AI   │
│         │              ┌──────────────┐          ↓            │
│         └─────────────▶│   Property   │    ┌──────────────┐   │
│                       │   Service     │    │  Parse to    │   │
│                       └──────┬───────┘    │  Structured  │   │
│                              │             │    Query     │   │
│                              ↓             └──────┬───────┘   │
└──────────────────────────────┼────────────────────┼────────────┘
                               │                    │
                               ↓                    ↓
┌─────────────────────────────────────────────────────────────────┐
│                     PostgreSQL + PostGIS                         │
│  ┌────────────────────────────────────────────────────────┐    │
│  │ properties table:                                       │    │
│  │ - location (GEOMETRY)                                   │    │
│  │ - price, size, status                                   │    │
│  │ - ST_DWithin() spatial queries                         │    │
│  └────────────────────────────────────────────────────────┘    │
└─────────────────────────────────────────────────────────────────┘
```

## 🎯 Step-by-Step Setup

### 1️⃣ **Quick Automatic Setup** (Recommended)

```bash
cd /Users/marcusbey/Desktop/02-CS/05-Startup/compozit/app/compozit-spot
./scripts/setup-dev.sh
```

This script will:
- ✅ Check all prerequisites
- ✅ Create database and enable PostGIS
- ✅ Run migrations
- ✅ Install all dependencies
- ✅ Create run scripts

### 2️⃣ **Get Your Claude API Key**

1. Go to https://console.anthropic.com/
2. Create an API key
3. Add it to your `.env` file:
   ```bash
   ANTHROPIC_API_KEY=sk-ant-api03-xxxxx
   ```

### 3️⃣ **Run the Application**

**Option A: Run Both Services (Recommended)**
```bash
./run-dev.sh
```
This opens two terminal windows automatically!

**Option B: Run Manually**
```bash
# Terminal 1 - Backend
./run-backend.sh

# Terminal 2 - Frontend
./run-frontend.sh
```

### 4️⃣ **Test the Application**

1. Open http://localhost:5173 in your browser
2. You should see:
   - 🗺️ A map centered on Montreal
   - 💬 A chat button (bottom right)
   - 🔍 Filter options (top left)

## 🧪 Testing the Data Flow

### Test 1: Chat Query
1. Click the chat button (blue circle, bottom right)
2. Type: "I'm looking for a 2-acre lot near Montreal under $200k"
3. Watch as:
   - Message goes to backend via WebSocket
   - Claude AI processes your query
   - Map automatically shows matching properties
   - Chat shows AI response

### Test 2: Map Interaction
1. Zoom in/out on the map
2. Notice how:
   - Zoom < 14: Shows clusters
   - Zoom 14-16: Shows individual points
   - Zoom > 16: Shows property boundaries
3. Hover over properties to see details
4. Click properties for full information

### Test 3: Filters
1. Click the filter button (top left)
2. Try changing:
   - Status (available, sold, pending)
   - Price range
   - Property type
3. Map updates in real-time

## 🔍 Understanding the Code Flow

### When you send a chat message:

1. **Frontend** (`web/src/lib/components/ChatInterface.svelte`)
   ```javascript
   chatStore.sendMessage("Find 2-acre lot...")
   ```

2. **WebSocket** (`web/src/lib/stores/chatStore.ts`)
   ```javascript
   socket.emit('chat', { message, language: 'en' })
   ```

3. **Backend Handler** (`internal/handlers/chat_handler.go`)
   ```go
   func WebSocketHandler() {
     // Receives message
     // Forwards to ChatService
   }
   ```

4. **Search Agent** (`internal/agents/search_agent.go`)
   ```go
   // Claude AI converts:
   "Find 2-acre lot near Montreal under $200k"
   // To structured query:
   {
     "location": {"city": "Montreal"},
     "size_range": {"min": 2, "unit": "acres"},
     "price_range": {"max": 200000}
   }
   ```

5. **Database Query** (PostgreSQL)
   ```sql
   SELECT * FROM properties 
   WHERE price <= 200000 
   AND size >= 87120  -- 2 acres in sqft
   AND ST_DWithin(location, montreal_point, radius)
   ```

6. **Response Flow**
   - Properties → WebSocket → Frontend
   - Map updates automatically
   - Chat shows results

## 🛠️ Common Issues & Solutions

### Issue: "Cannot connect to database"
```bash
# Make sure PostgreSQL is running
brew services start postgresql  # macOS
sudo systemctl start postgresql # Linux

# Create the database
createdb compozit_spot_dev
```

### Issue: "Redis connection refused"
```bash
# Start Redis
brew services start redis  # macOS
sudo systemctl start redis # Linux
```

### Issue: "ANTHROPIC_API_KEY not set"
```bash
# Edit .env file
echo "ANTHROPIC_API_KEY=your-key-here" >> .env
```

### Issue: "Port already in use"
```bash
# Kill processes on ports
lsof -ti:8080 | xargs kill -9  # Backend port
lsof -ti:5173 | xargs kill -9  # Frontend port
```

## 📝 Quick Development Tips

### Backend Development
```bash
# Watch for changes (install air first)
go install github.com/cosmtrek/air@latest
air

# Run tests
go test ./...
```

### Frontend Development
```bash
cd web
npm run dev  # Already has hot reload

# Type checking
npm run check
```

### Database Queries
```bash
# Connect to database
psql -U postgres compozit_spot_dev

# Useful queries
\dt                          -- List tables
SELECT * FROM properties;    -- View properties
\d properties               -- Show table structure
```

## 🎯 What's Working Now

✅ **Natural Language Search**: Ask for properties in plain English/French
✅ **Map Visualization**: Landerz-style property display
✅ **Real-time Updates**: WebSocket for instant responses
✅ **Clustering**: Performance optimized for many properties
✅ **Filtering**: By status, price, size, type
✅ **Bilingual**: Switch between EN/FR

## 🚧 What's Next

The foundation is complete! Next features:
- 🤖 Property Agent (enhanced search)
- 🗺️ Map Agent (advanced geospatial)
- 💡 Insight Agent (property analysis)
- 🔐 User authentication
- 📊 Advanced analytics

## Need Help?

Check these files:
- `DATAFLOW.md` - Detailed architecture
- `README.md` - Full documentation
- `PROGRESS.md` - Development status
- `PRD.md` - Product requirements

Happy coding! 🎉