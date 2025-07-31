# CLAUDE.md

This file provides guidance to Claude Code when working with the Compozit Spot codebase.

## Project Overview

Compozit Spot is the consumer-facing discovery platform for Compozit's AI-powered property development ecosystem. Built with Golang backend and SvelteKit frontend, it serves as the entry point where users chat with AI agents to find viable properties for development, which are automatically visualized on an interactive 3D map.

**Company Mission**: Revolutionize property development through AI-powered design for sustainable urban development across North America, reducing project costs by up to 30%.

**Market Position**: Unlike competitors (TestFit.io, Archistar, Spacemaker), we provide end-to-end North American market expertise with comprehensive data analysis, generative design, and regulatory compliance.

## Technology Stack

### Infrastructure (Production-Ready)
- **API Layer**: Railway/Fly.io/Render (containerized Go applications)
- **Frontend**: Vercel (serverless SvelteKit deployment)
- **Database**: Supabase (managed PostgreSQL with integrated Auth)
- **Vector Search**: Qdrant/Weaviate/pgvector for semantic search
- **Object Storage**: Supabase Storage/AWS S3 for images and documents
- **Background Jobs**: GitHub Actions/Cloud Functions for scrapers
- **Security**: API Gateway with rate limiting, HTTPS/TLS, row-level security

### Backend (Golang)
- **Framework**: Gin/Fiber for HTTP server
- **Database**: PostgreSQL with PostGIS for geospatial data  
- **Vector DB**: Qdrant/pgvector for semantic search
- **Cache**: Redis for sessions and caching
- **AI Orchestration**: LangChain/LlamaIndex integration
- **WebSocket**: Gorilla WebSocket for real-time updates
- **Scraping**: Puppeteer/Playwright for data collection

### Frontend (SvelteKit)
- **Framework**: SvelteKit for optimal performance with 3D/maps
- **Maps**: Mapbox GL JS for 2D mapping
- **3D**: Three.js/Threlte for 3D visualization
- **Styling**: Tailwind CSS
- **Real-time**: Socket.io client
- **Auth**: Supabase Auth integration

### AI & ML Services
- **LLM**: Claude (Anthropic) for natural language understanding and conversation
- **Embeddings**: Claude Embeddings API for semantic search
- **Image Analysis**: CLIP for image embeddings and search
- **Agent Framework**: LangChain/LlamaIndex for agent orchestration
- **Bilingual Support**: EN/FR language models and embeddings

## Development Commands

### Backend Development
```bash
# Install dependencies
go mod download

# Run development server with hot reload
air

# Run tests
go test ./...

# Run specific test
go test ./internal/handlers -v

# Build for production
CGO_ENABLED=0 GOOS=linux go build -o bin/compozit-spot ./cmd/server

# Database migrations
migrate -path ./migrations -database "postgres://..." up
```

### Frontend Development
```bash
# Install dependencies
npm install

# Development server
npm run dev

# Build for production
npm run build

# Preview production build
npm run preview

# Run tests
npm run test

# Type checking
npm run check

# Linting
npm run lint
```

### Database Commands
```bash
# Create new migration
migrate create -ext sql -dir migrations -seq <migration_name>

# Run migrations
migrate -path ./migrations -database $DATABASE_URL up

# Rollback migration
migrate -path ./migrations -database $DATABASE_URL down 1
```

## Project Structure

```
compozit-spot/
├── cmd/
│   └── server/          # Main application entry point
├── internal/
│   ├── handlers/        # HTTP request handlers
│   ├── services/        # Business logic
│   ├── agents/          # AI agent implementations
│   ├── models/          # Data models
│   ├── database/        # Database connections and queries
│   └── config/          # Configuration management
├── pkg/
│   ├── mapbox/          # Mapbox integration utilities
│   ├── openai/          # OpenAI client wrapper
│   └── utils/           # Shared utilities
├── web/                 # SvelteKit frontend
├── migrations/          # Database migrations
├── docker/              # Docker configurations
└── scripts/             # Development scripts
```

## Development Principles

### Code Quality
- **Unit tests required** for all business logic (minimum 80% coverage)
- **Integration tests** for API endpoints and database operations
- **Type safety first** - use Go's type system and Svelte's TypeScript
- **Error handling** - wrap errors with context, never ignore errors
- **Logging** - structured logging with appropriate levels

### Performance
- **Database queries** - use prepared statements, proper indexing
- **Caching strategy** - Redis for frequently accessed data
- **WebSocket optimization** - batch updates, debounce map events
- **Frontend bundles** - code splitting, lazy loading for map components
- **Image optimization** - WebP format, responsive images

### Security
- **Input validation** on all endpoints using Go validators
- **SQL injection prevention** - always use parameterized queries
- **Rate limiting** - implement per-user and per-IP limits
- **API key management** - never commit keys, use environment variables
- **CORS configuration** - restrictive settings for production

### Git Workflow
- **Feature branches** - `feature/agent-name/description`
- **Conventional commits** - use semantic commit messages
- **Pull request templates** - require description, testing notes
- **Code review required** - minimum one approval before merge
- **CI/CD pipeline** - tests must pass, build must succeed

## Agent Development Structure

### Primary Agents

#### 1. Search Agent (`internal/agents/search/`)
**Responsibility**: Process natural language queries into structured search criteria
**Branch Pattern**: `feature/search-agent/*`
**Files**:
- `search_agent.go` - Main agent logic
- `query_parser.go` - Natural language parsing
- `search_criteria.go` - Search criteria models
- `search_agent_test.go` - Unit tests

#### 2. Property Agent (`internal/agents/property/`)
**Responsibility**: Fetch, rank, and filter properties based on search criteria
**Branch Pattern**: `feature/property-agent/*`
**Files**:
- `property_agent.go` - Main agent logic
- `ranking.go` - Property ranking algorithms
- `filters.go` - Property filtering logic
- `data_sources.go` - External data source integrations

#### 3. Map Agent (`internal/agents/map/`)
**Responsibility**: Generate map visualizations and handle geospatial operations
**Branch Pattern**: `feature/map-agent/*`
**Files**:
- `map_agent.go` - Main agent logic
- `bounds_calculator.go` - Calculate optimal map bounds
- `marker_generator.go` - Generate map markers
- `layer_manager.go` - Manage map layers

#### 4. Insight Agent (`internal/agents/insight/`)
**Responsibility**: Generate property insights and recommendations
**Branch Pattern**: `feature/insight-agent/*`
**Files**:
- `insight_agent.go` - Main agent logic
- `environmental_insights.go` - Environmental risk analysis
- `market_insights.go` - Market trend analysis
- `recommendation_engine.go` - Property recommendations

#### 5. Code Review Agent
**Responsibility**: Automated code review and PR integration
**Tools**: GitHub Actions, golangci-lint, SvelteKit type checking
**Files**: `.github/workflows/code-review.yml`

### RAG System Architecture

#### Data Storage Strategy
| Component | Role | Implementation |
|-----------|------|----------------|
| **Relational DB** | Structured listing data with full field indexing | Supabase PostgreSQL with PostGIS |
| **Vector DB** | Dense embeddings for semantic search | Qdrant/pgvector |
| **Knowledge Graph** | Advanced relations (future) | Neo4j/Custom |

#### Data Flow Architecture
```
[User Query] → [Conversational Broker Agent]
    ↓
[Intent Parsing] → [Search Filters + Semantic Embedding]
    ↓
[Hard Filter: SQL] + [Soft Filter: Vector Search]
    ↓
[Result Merging] → [Ranking] → [Deduplication]
    ↓
[Map Visualization] + [Chat Response]

[Scraper Agent] (2x daily)
    ↓
[Multi-Source Data] → [HTML Parsing] → [Normalization]
    ↓
[Relational Storage] + [Embedding Generation]
    ↓
[Vector Storage] + [Audit Logging]
```

#### Scraper & Ingestion Pipeline
**Data Sources**: DuProprio, Centris, MLS, FSBO sites
**Technology**: Puppeteer/Playwright for browser-level scraping
**Processing**: 
- HTML→JSON extraction with Cheerio/BeautifulSoup
- Bilingual field normalization (EN/FR)
- Deduplication and change detection
- Real-time embedding generation

### Agent Communication Pattern

```go
type AgentMessage struct {
    Type      string                 `json:"type"`
    AgentID   string                 `json:"agent_id"`
    RequestID string                 `json:"request_id"`
    Payload   map[string]interface{} `json:"payload"`
    Timestamp time.Time              `json:"timestamp"`
    Language  string                 `json:"language"` // EN/FR support
}

type AgentBus interface {
    Publish(msg AgentMessage) error
    Subscribe(agentID string, handler func(AgentMessage)) error
    Request(targetAgent string, payload interface{}) (interface{}, error)
    RequestWithContext(ctx context.Context, targetAgent string, payload interface{}) (interface{}, error)
}

type ConversationContext struct {
    UserID        string              `json:"user_id"`
    SessionID     string              `json:"session_id"`
    Language      string              `json:"language"`
    SearchHistory []SearchCriteria    `json:"search_history"`
    Preferences   UserPreferences     `json:"preferences"`
    ChatHistory   []ChatMessage       `json:"chat_history"`
}
```

## Testing Strategy

### Unit Tests
```bash
# Test specific agent
go test ./internal/agents/search -v

# Test with coverage
go test ./... -coverprofile=coverage.out
go tool cover -html=coverage.out
```

### Integration Tests
```bash
# Database integration tests
go test ./internal/database -tags=integration

# API integration tests
go test ./internal/handlers -tags=integration
```

### Frontend Tests
```bash
# Component tests
npm run test:unit

# E2E tests with Playwright
npm run test:e2e
```

## Environment Configuration

### Development
```bash
# Database
DATABASE_URL=postgres://user:password@localhost:5432/compozit_spot_dev
REDIS_URL=redis://localhost:6379

# API Keys
OPENAI_API_KEY=sk-...
MAPBOX_ACCESS_TOKEN=pk...

# Server
PORT=8080
GIN_MODE=debug
LOG_LEVEL=debug

# Frontend
VITE_API_BASE_URL=http://localhost:8080
VITE_MAPBOX_TOKEN=pk...
```

### Production
```bash
# Database
DATABASE_URL=postgres://...
REDIS_URL=redis://...

# Server
PORT=8080
GIN_MODE=release
LOG_LEVEL=info

# Security
JWT_SECRET=...
API_RATE_LIMIT=100
```

## API Design Patterns

### Request/Response Structure
```go
type APIResponse struct {
    Success bool        `json:"success"`
    Data    interface{} `json:"data,omitempty"`
    Error   *APIError   `json:"error,omitempty"`
    Meta    *Meta       `json:"meta,omitempty"`
}

type APIError struct {
    Code    string `json:"code"`
    Message string `json:"message"`
    Details string `json:"details,omitempty"`
}
```

### WebSocket Message Format
```go
type WSMessage struct {
    Type      string      `json:"type"`
    RequestID string      `json:"request_id"`
    Data      interface{} `json:"data"`
}
```

## Deployment

### Docker Development
```bash
# Build and run all services
docker-compose up --build

# Run only database services
docker-compose up postgres redis elasticsearch
```

### Production Deployment
```bash
# Build production image
docker build -f docker/Dockerfile.prod -t compozit-spot:latest .

# Deploy with docker-compose
docker-compose -f docker-compose.prod.yml up -d
```

## Monitoring and Observability

- **Metrics**: Prometheus metrics for API performance
- **Logging**: Structured logging with log levels
- **Tracing**: OpenTelemetry for distributed tracing
- **Health checks**: `/health` endpoint for service monitoring
- **Database**: Connection pool monitoring, query performance

## Scalability & Performance Considerations

### Data Architecture Scalability
1. **Microservices Architecture**: Services loosely coupled for independent scaling
   - Chat service (user interactions)
   - Scraper service (data ingestion) 
   - Search service (RAG queries)
   - Map service (geospatial operations)

2. **Asynchronous Processing**: Event-driven pipelines for real-time updates
   - Message queues for scraper jobs
   - WebSocket event broadcasting
   - Background embedding generation

3. **Database Optimization**:
   - PostGIS spatial indexes for geospatial queries
   - Vector DB sharding for semantic search scaling
   - Connection pooling for all database services
   - Read replicas for query-heavy operations

### Bilingual Architecture (EN/FR)
1. **Data Layer**: Parallel text fields for all user-facing content
   ```go
   type Property struct {
       Description   string `json:"description"`
       DescriptionFR string `json:"description_fr"`
       Embedding     []float32 `json:"embedding"`
       EmbeddingFR   []float32 `json:"embedding_fr"`
   }
   ```

2. **Search Layer**: Language-specific embeddings and retrieval
3. **LLM Integration**: Context switching based on user language preference
4. **UI Layer**: i18n keys with language detection and switching

### Performance Optimization
1. **Frontend Performance**:
   - Lazy load map components to reduce initial bundle
   - Code splitting by route and feature
   - WebP image optimization
   - Service worker for offline property data

2. **Backend Performance**:
   - Redis caching for frequent queries
   - Database query optimization with prepared statements
   - Rate limiting with exponential backoff for AI APIs
   - Connection pooling for all external services

3. **Real-time Updates**:
   - Debounce map updates to prevent excessive WebSocket traffic
   - Batch property updates for efficient rendering
   - Optimistic UI updates with rollback on failure

## Important Considerations

1. **Data Freshness**: Scraper synchronization every 12 hours with change detection
2. **AI Rate Limits**: Implement circuit breakers and exponential backoff for Claude API calls
3. **Geospatial Accuracy**: Use proper coordinate systems and spatial indexes
4. **Memory Management**: Vector embeddings require careful memory optimization
5. **Security**: Row-level security for all user data, API key rotation
6. **Monitoring**: Comprehensive logging for agent interactions and data pipeline health
7. **Compliance**: GDPR/PIPEDA compliance for user data and search history
8. **Extensibility**: Plugin architecture for future sustainability and zoning features