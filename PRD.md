# Product Requirements Document (PRD)
## Compozit Spot - AI-Powered Property Development Discovery Platform

### Company Overview
**Compozit** revolutionizes property development through AI-powered design for a sustainable future. Our mission is to empower property developers to create sustainable, profitable projects through AI-driven insights and design automation across North America.

### Executive Summary
Compozit Spot is the consumer-facing discovery platform that feeds into Compozit's comprehensive property development ecosystem. It helps users find viable land and properties through natural language conversations, serving as the first touchpoint in our AI-powered development pipeline that reduces project costs by up to 30% while promoting sustainable urban development.

### Market Context
- **Total Available Market (TAM)**: $200B by 2029 in North America
- **Served Available Market (SAM)**: $75B by 2029 (major urban centers)
- **Competitive Advantage**: Unlike TestFit.io, Archistar, or Spacemaker, we provide end-to-end North American market expertise with comprehensive data analysis, generative design, and regulatory compliance

### Vision
Create an intuitive, conversational interface for property discovery that combines AI intelligence with visual map exploration, serving as the entry point to Compozit's full development platform ecosystem.

### Core Features (MVP)

#### 1. Conversational AI Interface
- **Chat-based interaction** for property search queries
- **Natural language processing** to understand user requirements
- **Context-aware responses** that remember conversation history
- **Multi-criteria search** (price, location, size, zoning, environmental factors)

#### 2. Intelligent Property Matching
- **AI agent system** that searches through aggregated property data
- **Ranking algorithm** based on user preferences and requirements
- **Automatic filtering** based on environmental risks, zoning, and regulations
- **Personalized recommendations** improving over time

#### 3. Real-time Map Visualization
- **Automatic map positioning** when AI finds matching properties
- **Property markers** with key information overlays
- **Environmental layers** (flood zones, fire risk areas)
- **3D terrain view** for land topology understanding
- **Street view integration** for property surroundings

#### 4. Data Aggregation Pipeline
- **Multi-source integration**: DuProprio, Centris, FSBO sites
- **Data normalization** into unified property schema
- **Regular synchronization** to ensure current listings
- **Deduplication** across different sources

### Technical Architecture

#### Infrastructure Stack
**Compute/Hosting:**
- **API Layer**: Railway/Fly.io/Render (containerized Go/FastAPI)
- **Frontend**: Vercel (serverless SvelteKit deployment)
- **Database**: Supabase (managed PostgreSQL with integrated Auth)
- **Vector Search**: Qdrant/Weaviate/pgvector for semantic search
- **Object Storage**: Supabase Storage/AWS S3 for images and documents
- **Background Jobs**: GitHub Actions/Cloud Functions for scrapers

**Security & Networking:**
- API Gateway with rate limiting and key enforcement
- HTTPS/TLS everywhere with row-level security
- User authentication via Supabase Auth
- Audit logging for scraper and agent actions

#### Agent Orchestration
**LangChain/LlamaIndex Framework:**
- **Conversational Broker Agent**: Real-time intent extraction and context management
- **Scraper/Fetcher Agent**: Scheduled jobs for listing updates (2x daily)
- **Parser Agent**: HTML→JSON extraction with multilingual normalization (EN/FR)
- **RAG System**: Vector embeddings for semantic search + SQL for structured queries

#### Backend (Golang)
- **Gin/Fiber** web framework for high performance
- **gRPC** for inter-service communication
- **PostgreSQL** with PostGIS for geospatial queries
- **Qdrant/pgvector** for vector similarity search
- **WebSocket** for real-time map updates

#### Frontend (SvelteKit)
- **SvelteKit** for optimal performance with 3D/maps
- **Mapbox GL JS** for 2D mapping
- **Three.js/Threlte** for 3D visualization
- **Socket.io client** for real-time updates
- **Tailwind CSS** for responsive design

#### AI Services
- **Claude (Anthropic)** for natural language understanding and conversation
- **Claude Embeddings** for semantic property search
- **CLIP** for image analysis and search
- **Streaming responses** for better UX via SSE

### User Journey (MVP)

1. **Initial Query**
   - User types: "I'm looking for a 2-acre lot near Montreal under $200k with no flood risk"
   - AI processes request and understands criteria

2. **AI Processing**
   - System searches through normalized property database
   - Filters by location, price, size, environmental factors
   - Ranks results by match quality

3. **Response Delivery**
   - Chat displays summary: "I found 5 properties matching your criteria"
   - Map automatically pans/zooms to show results
   - Property markers appear with basic info

4. **Exploration**
   - User clicks markers for detailed information
   - Can ask follow-up questions: "Which one has the best mountain view?"
   - AI provides additional insights

5. **Refinement**
   - User can modify search: "Show me only properties with road access"
   - Results update in real-time on map
   - Conversation context maintained

### RAG System Structure & Data Flow

#### Data Storage Strategy
| Component | Role |
|-----------|------|
| **Relational DB (Supabase)** | Structured listing data with full field indexing (location, zoning, price, user actions) |
| **Vector DB (Qdrant/pgvector)** | Dense embeddings of listing text, images, and metadata for semantic search |
| **Knowledge Graph (Future)** | Advanced neighborhood/facility relations and zoning insights |

#### Retrieval Pipeline
```
User Query → LLM Intent Parsing → Search Filters + Semantic Embedding
    ↓
Hard Filter: SQL on Relational DB (price, area, zoning criteria)
    ↓
Soft Filter: Semantic search over Vector DB (nuanced preferences)
    ↓
Joint Results: Merge/weight by relevance → Deduplicate → Return
    ↓
Map + Chat UI render with geo-coordinates and actionable insights
```

#### Scraper & Ingestion Pipeline
**Scraper Agent (Puppeteer/Playwright):**
- Browser-level scraping for complex real estate sites
- Robust HTML parsing with Cheerio/BeautifulSoup
- Bilingual field normalization (EN/FR support)
- Deduplication and change detection
- Scheduled 2x daily with error alerting

**ETL/RAG Ingestion Flow:**
```
Successful Scrape → Structured Data (Supabase) + Embeddings Generation
    ↓
Text Embeddings (Claude/Anthropic) + Image Embeddings (CLIP)
    ↓
Vector Storage (Qdrant/Weaviate) + Audit Logging
```

### Data Schema

```go
type Property struct {
    ID              string          `json:"id"`
    Source          string          `json:"source"` // duproprio, centris, etc
    Type            string          `json:"type"`   // land, house, condo
    Location        PostGISPoint    `json:"location"`
    Address         Address         `json:"address"`
    Price           float64         `json:"price"`
    Size            PropertySize    `json:"size"`
    Zoning          string          `json:"zoning"`
    Environmental   EnvData         `json:"environmental"`
    Features        []string        `json:"features"`
    Images          []string        `json:"images"`
    Description     string          `json:"description"`
    DescriptionFR   string          `json:"description_fr"` // Bilingual support
    ListingDate     time.Time       `json:"listing_date"`
    LastUpdated     time.Time       `json:"last_updated"`
    Embedding       []float32       `json:"embedding"`      // Vector embedding
    SustainabilityScore float64     `json:"sustainability_score"` // Future feature
}

type SearchCriteria struct {
    Query           string          `json:"query"`
    PriceRange      PriceRange      `json:"price_range"`
    LocationBounds  GeoBounds       `json:"location_bounds"`
    PropertyTypes   []string        `json:"property_types"`
    MinSize         float64         `json:"min_size"`
    MaxSize         float64         `json:"max_size"`
    Features        []string        `json:"features"`
    ExcludeRisks    []string        `json:"exclude_risks"`
    Language        string          `json:"language"`       // EN/FR support
}

type ConversationContext struct {
    UserID          string          `json:"user_id"`
    SessionID       string          `json:"session_id"`
    History         []ChatMessage   `json:"history"`
    SearchHistory   []SearchCriteria `json:"search_history"`
    Preferences     UserPreferences `json:"preferences"`
}
```

### API Endpoints (MVP)

```
POST   /api/v1/chat              - Process chat message
GET    /api/v1/ws                - WebSocket for real-time updates
GET    /api/v1/properties/:id    - Get property details
POST   /api/v1/search            - Direct property search
GET    /api/v1/map/tiles/:z/:x/:y - Map tile server
GET    /api/v1/environmental/:lat/:lng - Environmental data
```

### Success Metrics

- **User Engagement**: Average session duration > 10 minutes
- **Search Success**: 70% of searches result in property views
- **Conversion**: 20% of users save/share properties
- **Performance**: Map loads < 2s, chat responses < 1s
- **Data Coverage**: 95% of active listings indexed

### Development Phases

#### Phase 1: Foundation (Week 1-2)
- Set up Golang backend with basic API structure
- Implement SvelteKit frontend with Mapbox integration
- Create data ingestion pipeline for one source (DuProprio)
- Basic chat interface without AI

#### Phase 2: AI Integration (Week 3-4)
- Integrate OpenAI for natural language processing
- Implement property search and ranking
- Connect chat responses to map updates
- Add WebSocket for real-time updates

#### Phase 3: Data Expansion (Week 5-6)
- Add multiple data sources
- Implement deduplication and normalization
- Add environmental data layers
- Optimize search performance

#### Phase 4: 3D and Polish (Week 7-8)
- Add 3D terrain visualization
- Implement advanced filtering options
- Add user preferences and history
- Performance optimization and testing

### Security Considerations

- API rate limiting and authentication
- Secure handling of API keys (OpenAI, Mapbox)
- Data privacy compliance (user searches)
- XSS and injection prevention
- HTTPS everywhere

### Business Model Integration

#### Revenue Streams
- **Base fee per square foot** of project analyzed
- **Credit-based system** for additional features and analyses
- **Enterprise plans** for large-scale developers
- **API access** for third-party integrations

#### Go-to-Market Strategy
**Target Market:**
- Property developers and real estate investors in major North American cities
- Urban planning firms and architectural consultancies
- Real estate investment trusts (REITs)

**Marketing Approach:**
- Partnerships with leading architecture and urban planning schools
- Presence at major PropTech and real estate conferences
- Targeted digital marketing and thought leadership content

**Sales Strategy:**
- Direct sales team focused on top 100 property developers in North America
- Strategic partnerships with real estate consultancies
- Freemium model for individual users leading to enterprise conversion

### Scalability & Future Roadmap

#### Technical Scalability
- **Microservices architecture**: Independent scaling of chat, scraper, and search services
- **Asynchronous ingestion**: Event-driven pipelines for real-time data updates
- **Horizontal scaling**: Vector DB and API layers scale with demand
- **Global expansion**: Multi-region deployment for Canadian and US markets

#### Product Roadmap (2024-2025)
- **Q4 2024**: AI-powered sustainability optimization features
- **Q1 2025**: Full platform launch across major North American markets
- **Q2 2025**: Introduction of VR/AR visualization tools
- **Q3 2025**: Expansion to mid-size markets and specialized property types
- **Q4 2025**: Launch of Compozit API for third-party integrations

### Future Enhancements (Post-MVP)

#### Core Platform Extensions
- **Mobile applications** (iOS/Android) with native map performance
- **Virtual property tours** with 3D modeling integration
- **Advanced zoning analysis** with regulatory compliance scoring
- **Sustainability metrics** and environmental impact assessment
- **Market trend analysis** with predictive modeling

#### Enterprise Features
- **Agent/seller messaging system** for direct communication
- **Portfolio management** for investment tracking
- **Custom reporting** and analytics dashboards
- **White-label solutions** for real estate companies
- **Integration with BIM and project management software**

#### Bilingual & Localization
- **French-first localization** for Quebec market
- **Regional customization** for different North American markets
- **Local regulation databases** and compliance checking
- **Currency and measurement unit localization**