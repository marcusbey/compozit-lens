# Extracted APIs and Reusable Components

## API Endpoints

### Backend Base URLs
- Development: `https://dev.api.compozit.ca`
- Local: `http://localhost:8000`

### Core API Routes

#### AI Processing
- `POST /ai/process_query` - Process AI queries with Mistral/Ollama
  ```json
  {
    "query": "string",
    "parameters": {}
  }
  ```

#### Map Data
- `GET /map/zones` - Quebec zones (GeoJSON)
- `GET /map/parcels?latitude=<lat>&longitude=<lng>` - Parcels around point
- `GET /map/quebecZoneData/<zone_id>` - Zone details
- `GET /map/lots_for_sale` - All lots for sale
- `GET /map/lots_for_sale/<mrc_id>` - Lots by MRC
- `GET /map/provinces` - Canadian provinces
- `GET /map/states` - USA states
- `GET /map/mrc` - MRC boundaries
- `GET /map/lot_details/<lot_id>` - DuProprio lot details

#### Environmental Data
- `GET /environmental/dataset?latitude=<lat>&longitude=<lng>` - Flood zones
- `GET /environmental/fireRisk/<mrc_id>` - Fire risk data
- `GET /environmental/floodRisk/<mrc_id>` - Flood risk data

## External Services

### Mapbox
- **Access Token**: `pk.eyJ1IjoiaW9hbi1zIiwiYSI6ImNsc25meXZobzAzd3Myam5zajRlbW10bGIifQ.TC2Aj-5rd5Fc0GCvoiEQmQ`
- **Style URL**: `mapbox://styles/ioan-s/clucpkpbw00eg01pehbnpcm9s`
- **Geocoding**: `https://api.mapbox.com/geocoding/v5/mapbox.places/${lng},${lat}.json`

### AI Services
- **Claude (Anthropic)**: API key in env variable `ANTHROPIC_API_KEY`
- **Claude API Base**: `https://api.anthropic.com/v1/messages`
- **Mistral/Ollama**: `http://99.73.253.187:11434/api/generate` (legacy)

### Real Estate Data
- **DuProprio Search**: `https://duproprio.com/fr/api-proxy/map-search`
- **DuProprio Details**: `https://duproprio.com/listing/<lot_id>`
- **Quebec City Parcels**: `https://carte.ville.quebec.qc.ca/ArcGIS/rest/services/CIMobile/Proprietes/MapServer/0/query`

### Environmental Services
- **SOPFEU Fire Risk**: `https://cartes.sopfeu.qc.ca/risk-zones`

## WebSocket Events
- `connect` - Connection established
- `message` - AI streaming responses
- `user_message` - User chat messages
- `ai_response` - AI responses
- `map_update` - Map state changes

## Data Formats

### GeoJSON Structure
```javascript
{
  "type": "FeatureCollection",
  "features": [{
    "type": "Feature",
    "geometry": {
      "type": "Point|Polygon|MultiPolygon",
      "coordinates": []
    },
    "properties": {}
  }]
}
```

### Property Data Model
```javascript
{
  "id": "string",
  "zpid": "string",
  "address": "string",
  "location": { "lat": 0, "lng": 0 },
  "price": 0,
  "priceLabel": "string",
  "isForSale": true,
  "dimensions": {},
  "CUQ_IDF_ID": "string"
}
```

## Environment Variables
```bash
# API Configuration
ANTHROPIC_API_KEY=<key>
MAPBOX_ACCESS_TOKEN=<token>

# Backend
PORT=8000
FLASK_ENV=development|production

# Frontend
VITE_BACKEND_API=https://dev.api.compozit.ca
VITE_SOCKET_URL=wss://dev.api.compozit.ca
```

## Static Data Files
- `/assets/map/QuebecZones.json`
- `/assets/map/QuebecZonesDataMore.json`
- `/assets/map/canada_provinces.json`
- `/assets/map/USA_states.json`
- `/assets/map/MRCList.json`
- `/assets/environmental/zonesInondable.json`