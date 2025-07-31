# Landerz-Style Mapbox Implementation Guide

Based on reverse engineering Landerz's property mapping interface, this guide provides technical specifications for replicating their lot visualization system using Mapbox GL JS.

## Visual Analysis from Screenshots

### Key Visual Patterns Observed
1. **Property Lot Rendering**: Polygon-based lot boundaries with distinct colors
2. **Clustering**: Properties grouped at lower zoom levels for performance
3. **Color Coding**: Status-based color system (available, sold, pending)
4. **Map Controls**: Layer switching, zoom controls, search functionality
5. **Density Management**: Intelligent handling of high-density property areas
6. **Interactive Elements**: Hover states, selection feedback, property details

## Technical Implementation

### 1. Mapbox Setup and Configuration

```javascript
// mapbox-config.js
import mapboxgl from 'mapbox-gl';

export const MAPBOX_CONFIG = {
  accessToken: process.env.MAPBOX_ACCESS_TOKEN,
  styles: {
    streets: 'mapbox://styles/mapbox/streets-v12',
    satellite: 'mapbox://styles/mapbox/satellite-streets-v12',
    outdoors: 'mapbox://styles/mapbox/outdoors-v12',
    light: 'mapbox://styles/mapbox/light-v11',
    dark: 'mapbox://styles/mapbox/dark-v11'
  },
  defaultCenter: [-73.59416, 45.52139], // Montreal
  defaultZoom: 14.11
};

export const initializeMap = (container) => {
  return new mapboxgl.Map({
    container,
    style: MAPBOX_CONFIG.styles.streets,
    center: MAPBOX_CONFIG.defaultCenter,
    zoom: MAPBOX_CONFIG.defaultZoom,
    antialias: true,
    optimizeForTerrain: true
  });
};
```

### 2. Property Data Layer Management

```javascript
// property-layers.js
export const PROPERTY_LAYERS = {
  // Cluster layer for zoom levels < 14
  clusters: {
    id: 'property-clusters',
    type: 'circle',
    source: 'properties',
    filter: ['has', 'point_count'],
    paint: {
      'circle-color': [
        'step',
        ['get', 'point_count'],
        '#51bbd6', 50,
        '#f1f075', 100,
        '#f28cb1'
      ],
      'circle-radius': [
        'step',
        ['get', 'point_count'],
        20, 50,
        30, 100,
        40
      ],
      'circle-stroke-width': 2,
      'circle-stroke-color': '#fff'
    }
  },

  // Individual property points for zoom 14-16
  propertyPoints: {
    id: 'property-points',
    type: 'circle',
    source: 'properties',
    filter: ['!', ['has', 'point_count']],
    paint: {
      'circle-color': [
        'case',
        ['==', ['get', 'status'], 'available'], '#4CAF50',
        ['==', ['get', 'status'], 'sold'], '#F44336',
        ['==', ['get', 'status'], 'pending'], '#FF9800',
        ['==', ['get', 'status'], 'reserved'], '#9C27B0',
        '#9E9E9E'
      ],
      'circle-radius': [
        'interpolate',
        ['linear'],
        ['zoom'],
        10, 4,
        14, 8,
        18, 12
      ],
      'circle-stroke-width': 2,
      'circle-stroke-color': '#ffffff',
      'circle-opacity': 0.8
    }
  },

  // Detailed lot polygons for zoom > 16
  propertyPolygons: {
    id: 'property-polygons',
    type: 'fill',
    source: 'property-boundaries',
    paint: {
      'fill-color': [
        'case',
        ['==', ['get', 'status'], 'available'], '#4CAF50',
        ['==', ['get', 'status'], 'sold'], '#F44336',
        ['==', ['get', 'status'], 'pending'], '#FF9800',
        ['==', ['get', 'status'], 'reserved'], '#9C27B0',
        '#9E9E9E'
      ],
      'fill-opacity': [
        'case',
        ['boolean', ['feature-state', 'hover'], false], 0.8,
        0.6
      ]
    }
  },

  // Polygon borders
  propertyBorders: {
    id: 'property-borders',
    type: 'line',
    source: 'property-boundaries',
    paint: {
      'line-color': '#ffffff',
      'line-width': [
        'interpolate',
        ['linear'],
        ['zoom'],
        14, 1,
        18, 2
      ],
      'line-opacity': 0.9
    }
  }
};
```

### 3. Data Source Configuration

```javascript
// data-sources.js
export const configurePropertySources = (map) => {
  // Clustered points source
  map.addSource('properties', {
    type: 'geojson',
    data: {
      type: 'FeatureCollection',
      features: []
    },
    cluster: true,
    clusterMaxZoom: 14,
    clusterRadius: 50,
    clusterProperties: {
      'available_count': ['+', ['case', ['==', ['get', 'status'], 'available'], 1, 0]],
      'sold_count': ['+', ['case', ['==', ['get', 'status'], 'sold'], 1, 0]],
      'pending_count': ['+', ['case', ['==', ['get', 'status'], 'pending'], 1, 0]]
    }
  });

  // Detailed boundaries source
  map.addSource('property-boundaries', {
    type: 'geojson',
    data: {
      type: 'FeatureCollection',
      features: []
    },
    generateId: true // Enable feature-state
  });
};
```

### 4. Dynamic Layer Management

```javascript
// layer-manager.js
export class PropertyLayerManager {
  constructor(map) {
    this.map = map;
    this.currentZoom = map.getZoom();
    this.visibleLayers = new Set();
    
    this.setupZoomHandling();
  }

  setupZoomHandling() {
    this.map.on('zoom', () => {
      const newZoom = this.map.getZoom();
      this.updateLayersForZoom(newZoom);
      this.currentZoom = newZoom;
    });
  }

  updateLayersForZoom(zoom) {
    // Show clusters for zoom < 14
    if (zoom < 14) {
      this.showLayer('property-clusters');
      this.hideLayer('property-points');
      this.hideLayer('property-polygons');
      this.hideLayer('property-borders');
    }
    // Show points for zoom 14-16
    else if (zoom < 16) {
      this.hideLayer('property-clusters');
      this.showLayer('property-points');
      this.hideLayer('property-polygons');
      this.hideLayer('property-borders');
    }
    // Show polygons for zoom > 16
    else {
      this.hideLayer('property-clusters');
      this.hideLayer('property-points');
      this.showLayer('property-polygons');
      this.showLayer('property-borders');
    }
  }

  showLayer(layerId) {
    if (!this.visibleLayers.has(layerId)) {
      this.map.setLayoutProperty(layerId, 'visibility', 'visible');
      this.visibleLayers.add(layerId);
    }
  }

  hideLayer(layerId) {
    if (this.visibleLayers.has(layerId)) {
      this.map.setLayoutProperty(layerId, 'visibility', 'none');
      this.visibleLayers.delete(layerId);
    }
  }
}
```

### 5. Property Data Fetching and Updates

```javascript
// property-data-manager.js
export class PropertyDataManager {
  constructor(map, apiBaseUrl) {
    this.map = map;
    this.apiBaseUrl = apiBaseUrl;
    this.currentBounds = null;
    this.filters = {};
    
    this.setupViewportTracking();
  }

  setupViewportTracking() {
    let timeoutId;
    
    this.map.on('moveend', () => {
      clearTimeout(timeoutId);
      timeoutId = setTimeout(() => {
        this.loadPropertiesInViewport();
      }, 300); // Debounce API calls
    });
  }

  async loadPropertiesInViewport() {
    const bounds = this.map.getBounds();
    const zoom = this.map.getZoom();
    
    try {
      const response = await fetch(`${this.apiBaseUrl}/properties/viewport`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          bounds: {
            north: bounds.getNorth(),
            south: bounds.getSouth(),
            east: bounds.getEast(),
            west: bounds.getWest()
          },
          zoom,
          filters: this.filters
        })
      });

      const data = await response.json();
      this.updateMapData(data);
    } catch (error) {
      console.error('Failed to load properties:', error);
    }
  }

  updateMapData(data) {
    // Update point data
    this.map.getSource('properties').setData({
      type: 'FeatureCollection',
      features: data.points || []
    });

    // Update polygon data if available
    if (data.polygons) {
      this.map.getSource('property-boundaries').setData({
        type: 'FeatureCollection',
        features: data.polygons
      });
    }
  }

  applyFilters(newFilters) {
    this.filters = { ...this.filters, ...newFilters };
    this.loadPropertiesInViewport();
  }
}
```

### 6. Interactive Features

```javascript
// interactions.js
export class PropertyInteractions {
  constructor(map) {
    this.map = map;
    this.hoveredFeature = null;
    this.selectedFeature = null;
    
    this.setupInteractions();
  }

  setupInteractions() {
    // Hover effects
    ['property-points', 'property-polygons'].forEach(layer => {
      this.map.on('mouseenter', layer, (e) => this.handleHover(e, true));
      this.map.on('mouseleave', layer, (e) => this.handleHover(e, false));
    });

    // Click events
    ['property-points', 'property-polygons', 'property-clusters'].forEach(layer => {
      this.map.on('click', layer, (e) => this.handleClick(e));
    });

    // Cursor styling
    ['property-points', 'property-polygons', 'property-clusters'].forEach(layer => {
      this.map.on('mouseenter', layer, () => {
        this.map.getCanvas().style.cursor = 'pointer';
      });
      
      this.map.on('mouseleave', layer, () => {
        this.map.getCanvas().style.cursor = '';
      });
    });
  }

  handleHover(e, isEntering) {
    if (isEntering) {
      if (this.hoveredFeature) {
        this.map.setFeatureState(this.hoveredFeature, { hover: false });
      }
      
      this.hoveredFeature = e.features[0];
      this.map.setFeatureState(this.hoveredFeature, { hover: true });
      
      // Show popup with property info
      this.showPropertyPopup(e);
    } else {
      if (this.hoveredFeature) {
        this.map.setFeatureState(this.hoveredFeature, { hover: false });
        this.hoveredFeature = null;
      }
      
      // Hide popup
      this.hidePropertyPopup();
    }
  }

  handleClick(e) {
    const feature = e.features[0];
    
    if (feature.properties.cluster) {
      // Zoom to cluster
      const clusterId = feature.properties.cluster_id;
      const source = this.map.getSource('properties');
      
      source.getClusterExpansionZoom(clusterId, (err, zoom) => {
        if (!err) {
          this.map.easeTo({
            center: feature.geometry.coordinates,
            zoom: zoom + 1
          });
        }
      });
    } else {
      // Select property and show details
      this.selectProperty(feature);
    }
  }

  showPropertyPopup(e) {
    const feature = e.features[0];
    const popup = new mapboxgl.Popup({ closeButton: false })
      .setLngLat(e.lngLat)
      .setHTML(`
        <div class="property-popup">
          <h3>${feature.properties.address}</h3>
          <p class="price">$${feature.properties.price?.toLocaleString()}</p>
          <p class="status ${feature.properties.status}">${feature.properties.status}</p>
          <p class="size">${feature.properties.size} sq ft</p>
        </div>
      `)
      .addTo(this.map);
    
    this.currentPopup = popup;
  }

  hidePropertyPopup() {
    if (this.currentPopup) {
      this.currentPopup.remove();
      this.currentPopup = null;
    }
  }

  selectProperty(feature) {
    // Emit event for property selection
    this.map.fire('property:selected', { property: feature.properties });
    
    // Update visual selection
    if (this.selectedFeature) {
      this.map.setFeatureState(this.selectedFeature, { selected: false });
    }
    
    this.selectedFeature = feature;
    this.map.setFeatureState(feature, { selected: true });
  }
}
```

### 7. Performance Optimizations

```javascript
// performance-utils.js
export const PERFORMANCE_CONFIG = {
  // Viewport-based loading
  loadBuffer: 0.1, // Load 10% beyond viewport
  
  // Clustering settings
  clusterRadius: 50,
  clusterMaxZoom: 14,
  
  // Simplification levels
  simplifyTolerance: {
    10: 0.01,
    14: 0.005,
    16: 0.001,
    18: 0
  },
  
  // Update throttling
  updateDebounce: 300,
  
  // Feature limits per zoom level
  maxFeatures: {
    10: 1000,
    14: 5000,
    16: 10000,
    18: 20000
  }
};

export const optimizeFeatureData = (features, zoom) => {
  const maxFeatures = PERFORMANCE_CONFIG.maxFeatures[Math.floor(zoom)] || 20000;
  const tolerance = PERFORMANCE_CONFIG.simplifyTolerance[Math.floor(zoom)] || 0;
  
  // Limit feature count
  let optimizedFeatures = features.slice(0, maxFeatures);
  
  // Simplify geometries if needed
  if (tolerance > 0) {
    optimizedFeatures = optimizedFeatures.map(feature => ({
      ...feature,
      geometry: simplifyGeometry(feature.geometry, tolerance)
    }));
  }
  
  return optimizedFeatures;
};
```

### 8. CSS Styling

```css
/* mapbox-custom.css */
.property-popup {
  font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
  min-width: 200px;
  padding: 12px;
}

.property-popup h3 {
  margin: 0 0 8px 0;
  font-size: 14px;
  font-weight: 600;
  color: #333;
}

.property-popup .price {
  font-size: 16px;
  font-weight: 700;
  color: #2E7D32;
  margin: 4px 0;
}

.property-popup .status {
  font-size: 12px;
  padding: 2px 8px;
  border-radius: 12px;
  text-transform: uppercase;
  font-weight: 500;
  display: inline-block;
  margin: 4px 0;
}

.property-popup .status.available {
  background-color: #E8F5E8;
  color: #2E7D32;
}

.property-popup .status.sold {
  background-color: #FFEBEE;
  color: #C62828;
}

.property-popup .status.pending {
  background-color: #FFF3E0;
  color: #EF6C00;
}

.property-popup .size {
  font-size: 12px;
  color: #666;
  margin: 4px 0 0 0;
}

/* Map controls */
.map-controls {
  position: absolute;
  top: 10px;
  right: 10px;
  z-index: 1000;
}

.map-style-selector {
  background: white;
  border-radius: 4px;
  box-shadow: 0 2px 10px rgba(0,0,0,0.1);
  padding: 8px;
  margin-bottom: 8px;
}

.map-style-selector select {
  border: none;
  background: transparent;
  font-size: 14px;
  outline: none;
}

/* Property filters */
.property-filters {
  position: absolute;
  top: 10px;
  left: 10px;
  background: white;
  border-radius: 8px;
  box-shadow: 0 2px 10px rgba(0,0,0,0.1);
  padding: 16px;
  min-width: 250px;
  z-index: 1000;
}

.filter-group {
  margin-bottom: 16px;
}

.filter-group label {
  display: block;
  font-size: 12px;
  font-weight: 600;
  color: #666;
  margin-bottom: 4px;
  text-transform: uppercase;
}

.filter-group input,
.filter-group select {
  width: 100%;
  padding: 8px;
  border: 1px solid #ddd;
  border-radius: 4px;
  font-size: 14px;
}
```

## Integration with Your Existing Stack

### SvelteKit Component

```svelte
<!-- PropertyMap.svelte -->
<script>
  import { onMount, onDestroy } from 'svelte';
  import mapboxgl from 'mapbox-gl';
  import { MAPBOX_CONFIG, initializeMap } from './mapbox-config.js';
  import { PropertyLayerManager } from './layer-manager.js';
  import { PropertyDataManager } from './property-data-manager.js';
  import { PropertyInteractions } from './interactions.js';

  export let properties = [];
  export let filters = {};
  export let onPropertySelect = () => {};

  let mapContainer;
  let map;
  let layerManager;
  let dataManager;
  let interactions;

  onMount(() => {
    map = initializeMap(mapContainer);
    
    map.on('load', () => {
      layerManager = new PropertyLayerManager(map);
      dataManager = new PropertyDataManager(map, '/api');
      interactions = new PropertyInteractions(map);
      
      // Handle property selection
      map.on('property:selected', (e) => {
        onPropertySelect(e.property);
      });
      
      // Initial data load
      dataManager.loadPropertiesInViewport();
    });
  });

  onDestroy(() => {
    if (map) {
      map.remove();
    }
  });

  // Reactive updates
  $: if (dataManager && filters) {
    dataManager.applyFilters(filters);
  }
</script>

<div class="map-container">
  <div bind:this={mapContainer} class="map"></div>
  
  <div class="map-controls">
    <div class="map-style-selector">
      <select on:change={(e) => map?.setStyle(e.target.value)}>
        <option value={MAPBOX_CONFIG.styles.streets}>Streets</option>
        <option value={MAPBOX_CONFIG.styles.satellite}>Satellite</option>
        <option value={MAPBOX_CONFIG.styles.outdoors}>Outdoors</option>
      </select>
    </div>
  </div>
</div>

<style>
  .map-container {
    position: relative;
    width: 100%;
    height: 100%;
  }
  
  .map {
    width: 100%;
    height: 100%;
  }
</style>
```

This implementation provides a complete Landerz-style property mapping system with:
- **Zoom-based layer switching** (clusters → points → polygons)
- **Status-based color coding** for property visualization
- **Performance optimization** with viewport-based loading
- **Interactive features** including hover, selection, and clustering
- **Responsive design** that works across devices
- **Modular architecture** for easy maintenance and extension