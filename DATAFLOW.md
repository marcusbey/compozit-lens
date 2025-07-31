# Compozit Spot - Data Flow Architecture

## 🎯 Overview

The application follows a client-server architecture with real-time capabilities:
- **Frontend**: SvelteKit app (runs on port 5173)
- **Backend**: Go API server (runs on port 8080)
- **Database**: PostgreSQL with PostGIS
- **Cache**: Redis
- **AI**: Claude (Anthropic)

## 🔄 Complete Data Flow

### 1. User Interaction Flow

```
User Types in Chat → Frontend (SvelteKit) → WebSocket → Backend (Go) → Claude AI
                                                    ↓
                                             Search Agent
                                                    ↓
                                           Parse Query to JSON
                                                    ↓
                                            Database Query
                                                    ↓
                                           Return Properties
                                                    ↓
User ← Map Updates ← WebSocket Response ← Format Results
```

### 2. Detailed Flow Sequence

#### A. Chat Message Processing

1. **User Input** (Frontend - `ChatInterface.svelte`)
   ```javascript
   // User types: "I'm looking for a 2-acre lot near Montreal under $200k"
   chatStore.sendMessage(content)
   ```

2. **WebSocket Emission** (`chatStore.ts`)
   ```javascript
   socket.emit('chat', {
     type: 'chat',
     session_id: sessionId,
     message: content,
     language: 'en'
   })
   ```

3. **Backend Reception** (`chat_handler.go`)
   ```go
   func (h *Handlers) WebSocketHandler(c *gin.Context) {
     // Receives WebSocket message
     // Forwards to Chat Service
   }
   ```

4. **Search Agent Processing** (`search_agent.go`)
   ```go
   // Claude AI parses natural language into structured query:
   {
     "location": {"city": "Montreal"},
     "property_types": ["land"],
     "size_range": {"min": 2, "unit": "acres"},
     "price_range": {"max": 200000}
   }
   ```

5. **Database Query** (PostgreSQL with PostGIS)
   ```sql
   SELECT * FROM properties 
   WHERE ST_DWithin(location, point, radius)
   AND price <= 200000
   AND size >= 2 * 43560 -- acres to sqft
   ```

6. **Response Flow Back**
   - Properties found → WebSocket → Frontend
   - Map automatically updates with results
   - Chat shows AI response

#### B. Map Interaction Flow

1. **Map View Change** (`PropertyMap.svelte`)
   ```javascript
   map.on('moveend', handleViewportChange)
   // Triggers API call for visible area
   ```

2. **Viewport API Call**
   ```javascript
   POST /api/v1/properties/viewport
   {
     bounds: { north, south, east, west },
     zoom: 14,
     filters: { status: ['available'] }
   }
   ```

3. **Backend Processing**
   - Query properties within bounds
   - Apply filters
   - Return clustered or individual properties based on zoom

4. **Map Update**
   - Update property markers/clusters
   - Show hover popups
   - Handle click events

### 3. Entry Points

#### Frontend Entry (`web/src/routes/+page.svelte`)
- Main page with map and chat toggle
- Initializes map and chat stores
- Manages split view layout

#### Backend Entry (`cmd/server/main.go`)
- Starts HTTP server on :8080
- Initializes all services
- Sets up WebSocket handlers
- Connects to database and Redis

## 🏗️ Architecture Components

### Frontend Architecture
```
+page.svelte (Entry)
    ├── PropertyMap.svelte
    │   ├── MapControls.svelte
    │   ├── PropertyFilters.svelte
    │   └── Mapbox GL instance
    └── ChatInterface.svelte
        └── Socket.io connection
```

### Backend Architecture
```
main.go (Entry)
    ├── HTTP Router (Gin)
    ├── Services Layer
    │   ├── ChatService → Search Agent
    │   ├── PropertyService → Database
    │   └── MapService → Geospatial ops
    └── WebSocket Handler
```

### Database Schema
```
properties
    ├── id, source, type, status
    ├── location (PostGIS POINT)
    ├── price, size, features
    └── embeddings (for semantic search)

chat_sessions & chat_messages
    └── Conversation history

environmental_data
    └── Risk assessments
```

## 🔌 API Endpoints

### REST API
- `GET /health` - Health check
- `POST /api/v1/chat` - Process chat (HTTP)
- `POST /api/v1/properties/search` - Search properties
- `POST /api/v1/properties/viewport` - Get properties in map view
- `GET /api/v1/properties/:id` - Property details

### WebSocket
- `GET /api/v1/ws` - Real-time chat connection
- Events: `chat`, `response`, `error`, `property:selected`

## 🎮 User Interactions

1. **Chat Query**
   - Type natural language query
   - AI processes and searches
   - Map auto-positions to results
   - Properties highlighted

2. **Map Browse**
   - Pan/zoom map
   - Properties load dynamically
   - Click for details
   - Filter by status/price/size

3. **Property Selection**
   - Hover for quick info
   - Click for full details
   - AI can provide insights

## 🔧 Development Flow

1. **Start Backend**
   ```bash
   cd compozit-spot
   go run cmd/server/main.go
   ```

2. **Start Frontend**
   ```bash
   cd web
   npm run dev
   ```

3. **User visits** http://localhost:5173
4. **Frontend connects** to backend via WebSocket
5. **Ready for interaction!**