# Compozit Spot

AI-powered real estate discovery platform built with Golang backend and SvelteKit frontend.

## 🚀 Quick Start

### Prerequisites

- Go 1.21+
- Node.js 18+
- PostgreSQL 14+ with PostGIS extension
- Redis
- Claude API key from Anthropic
- Mapbox access token

### Backend Setup

1. **Environment Configuration**
   ```bash
   cp .env.example .env
   # Edit .env with your configuration
   ```

2. **Database Setup**
   ```bash
   # Create database
   createdb compozit_spot_dev
   
   # Run migrations
   migrate -path ./migrations -database "postgres://user:password@localhost:5432/compozit_spot_dev?sslmode=disable" up
   ```

3. **Install Dependencies & Run**
   ```bash
   go mod download
   go run cmd/server/main.go
   ```

### Frontend Setup

1. **Install Dependencies**
   ```bash
   cd web
   npm install
   ```

2. **Environment Configuration**
   ```bash
   cp .env.example .env
   # Add your Mapbox token
   ```

3. **Run Development Server**
   ```bash
   npm run dev
   ```

## 🏗️ Architecture

### Backend (Golang)
- **Framework**: Gin HTTP server
- **Database**: PostgreSQL with PostGIS
- **Cache**: Redis
- **AI**: Claude (Anthropic) with agent system
- **WebSocket**: Real-time chat and map updates

### Frontend (SvelteKit)
- **Framework**: SvelteKit with TypeScript
- **Maps**: Mapbox GL JS with Landerz-style visualization
- **3D**: Three.js/Threlte (planned)
- **Styling**: Tailwind CSS
- **Real-time**: Socket.io client

### Agent System
- **Search Agent**: Natural language query processing
- **Property Agent**: Data fetching and ranking (planned)
- **Map Agent**: Geospatial operations (planned)
- **Insight Agent**: Property analysis (planned)

## 🗺️ Map Features

- **Zoom-based Rendering**: Clusters → Points → Polygons
- **Status-based Colors**: Available (green), Sold (red), Pending (orange)
- **Interactive**: Hover effects, property selection, clustering
- **Performance**: Viewport-based loading with debouncing

## 💬 Chat Interface

- **Natural Language**: Claude-powered property search
- **Bilingual**: English and French support
- **Real-time**: WebSocket connections
- **Context Aware**: Maintains conversation history

## 🔧 Development

### Running Tests
```bash
# Backend
go test ./...

# Frontend
cd web && npm run test
```

### Database Migrations
```bash
# Up
migrate -path ./migrations -database $DATABASE_URL up

# Down
migrate -path ./migrations -database $DATABASE_URL down 1

# Create new migration
migrate create -ext sql -dir migrations -seq migration_name
```

### Building
```bash
# Backend
go build -o bin/compozit-spot ./cmd/server

# Frontend
cd web && npm run build
```

## 📝 API Endpoints

### Core Endpoints
- `GET /health` - Health check
- `POST /api/v1/chat` - Process chat messages
- `GET /api/v1/ws` - WebSocket connection
- `POST /api/v1/properties/search` - Property search
- `POST /api/v1/properties/viewport` - Viewport-based property loading
- `GET /api/v1/properties/:id` - Get property details
- `GET /api/v1/environmental/:lat/:lng` - Environmental data

## 🌍 Environment Variables

### Backend
```bash
ENVIRONMENT=development
PORT=8080
DATABASE_URL=postgres://user:password@localhost:5432/compozit_spot_dev?sslmode=disable
REDIS_URL=redis://localhost:6379
ANTHROPIC_API_KEY=your_claude_api_key
MAPBOX_ACCESS_TOKEN=your_mapbox_token
JWT_SECRET=your_jwt_secret
LOG_LEVEL=info
```

### Frontend
```bash
VITE_MAPBOX_ACCESS_TOKEN=your_mapbox_token
VITE_API_BASE_URL=http://localhost:8080
VITE_WS_URL=ws://localhost:8080
```

## 🎯 Features

### Current (MVP)
- ✅ Landerz-style property visualization
- ✅ Claude AI chat interface
- ✅ Search agent for query processing
- ✅ Real-time WebSocket updates
- ✅ Bilingual support (EN/FR)
- ✅ Interactive map with clustering
- ✅ Property filtering and search

### Planned
- 🔄 Property, Map, and Insight agents
- 🔄 3D terrain visualization
- 🔄 Advanced property analytics
- 🔄 User authentication and profiles
- 🔄 Saved searches and notifications
- 🔄 Mobile application
- 🔄 Enterprise features

## 📊 Project Status

See [PROGRESS.md](PROGRESS.md) for detailed development progress and milestones.

## 🏢 Business Context

Compozit Spot is the consumer-facing discovery platform for Compozit's AI-powered property development ecosystem. Part of a larger vision to revolutionize property development across North America with 30% cost reductions and sustainable urban development.

**Market**: $200B TAM by 2029 in North America
**Competition**: TestFit.io, Archistar, Spacemaker
**Advantage**: End-to-end North American expertise with comprehensive AI-driven workflow

## 📄 License

All rights reserved - Compozit Inc.