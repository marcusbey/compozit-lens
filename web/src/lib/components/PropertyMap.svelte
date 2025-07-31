<script lang="ts">
	import { onMount, onDestroy } from 'svelte';
	import mapboxgl from 'mapbox-gl';
	import { mapStore, type Property } from '$lib/stores/mapStore';
	import PropertyFilters from './PropertyFilters.svelte';
	import MapControls from './MapControls.svelte';

	export let mapContainer: HTMLDivElement;

	let map: mapboxgl.Map;
	let mounted = false;
	let hoveredFeature: any = null;
	let popup: mapboxgl.Popup | null = null;

	// Mapbox access token from environment
	import { env } from '$env/dynamic/public';
	const MAPBOX_TOKEN = env.VITE_MAPBOX_ACCESS_TOKEN || 'pk.eyJ1IjoiaW9hbi1zIiwiYSI6ImNsc25meXZobzAzd3Myam5zajRlbW10bGIifQ.TC2Aj-5rd5Fc0GCvoiEQmQ';

	onMount(async () => {
		if (!mapContainer) return;

		mapboxgl.accessToken = MAPBOX_TOKEN;

		map = new mapboxgl.Map({
			container: mapContainer,
			style: $mapStore.style,
			center: $mapStore.center,
			zoom: $mapStore.zoom,
			antialias: true
		});

		map.on('load', () => {
			mapStore.setMap(map);
			setupDataSources();
			setupLayers();
			setupInteractions();
			loadInitialData();
		});

		map.on('moveend', handleViewportChange);
		map.on('zoomend', handleZoomChange);

		mounted = true;
	});

	onDestroy(() => {
		if (map) {
			map.remove();
		}
		if (popup) {
			popup.remove();
		}
	});

	function setupDataSources() {
		// Add property points source with clustering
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

		// Add property boundaries source
		map.addSource('property-boundaries', {
			type: 'geojson',
			data: {
				type: 'FeatureCollection',
				features: []
			},
			generateId: true
		});
	}

	function setupLayers() {
		// Cluster circles
		map.addLayer({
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
		});

		// Cluster count labels
		map.addLayer({
			id: 'cluster-count',
			type: 'symbol',
			source: 'properties',
			filter: ['has', 'point_count'],
			layout: {
				'text-field': '{point_count_abbreviated}',
				'text-font': ['DIN Offc Pro Medium', 'Arial Unicode MS Bold'],
				'text-size': 12
			},
			paint: {
				'text-color': '#ffffff'
			}
		});

		// Individual property points
		map.addLayer({
			id: 'property-points',
			type: 'circle',
			source: 'properties',
			filter: ['!', ['has', 'point_count']],
			paint: {
				'circle-color': [
					'case',
					['==', ['get', 'status'], 'available'], '#10B981',
					['==', ['get', 'status'], 'sold'], '#EF4444',
					['==', ['get', 'status'], 'pending'], '#F59E0B',
					['==', ['get', 'status'], 'reserved'], '#8B5CF6',
					'#6B7280'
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
				'circle-opacity': [
					'case',
					['boolean', ['feature-state', 'hover'], false], 1.0,
					0.8
				]
			}
		});

		// Property polygon fills (visible at high zoom)
		map.addLayer({
			id: 'property-polygons',
			type: 'fill',
			source: 'property-boundaries',
			paint: {
				'fill-color': [
					'case',
					['==', ['get', 'status'], 'available'], '#10B981',
					['==', ['get', 'status'], 'sold'], '#EF4444',
					['==', ['get', 'status'], 'pending'], '#F59E0B',
					['==', ['get', 'status'], 'reserved'], '#8B5CF6',
					'#6B7280'
				],
				'fill-opacity': [
					'case',
					['boolean', ['feature-state', 'hover'], false], 0.8,
					0.6
				]
			}
		}, 'property-points');

		// Property polygon borders
		map.addLayer({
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
		});

		// Initially hide polygon layers
		map.setLayoutProperty('property-polygons', 'visibility', 'none');
		map.setLayoutProperty('property-borders', 'visibility', 'none');
	}

	function setupInteractions() {
		// Hover effects for points
		map.on('mouseenter', 'property-points', handleMouseEnter);
		map.on('mouseleave', 'property-points', handleMouseLeave);
		map.on('click', 'property-points', handlePropertyClick);

		// Hover effects for polygons  
		map.on('mouseenter', 'property-polygons', handleMouseEnter);
		map.on('mouseleave', 'property-polygons', handleMouseLeave);
		map.on('click', 'property-polygons', handlePropertyClick);

		// Cluster interactions
		map.on('click', 'property-clusters', handleClusterClick);

		// Cursor styling
		map.on('mouseenter', 'property-points', () => map.getCanvas().style.cursor = 'pointer');
		map.on('mouseleave', 'property-points', () => map.getCanvas().style.cursor = '');
		map.on('mouseenter', 'property-polygons', () => map.getCanvas().style.cursor = 'pointer');
		map.on('mouseleave', 'property-polygons', () => map.getCanvas().style.cursor = '');
		map.on('mouseenter', 'property-clusters', () => map.getCanvas().style.cursor = 'pointer');
		map.on('mouseleave', 'property-clusters', () => map.getCanvas().style.cursor = '');
	}

	function handleMouseEnter(e: mapboxgl.MapMouseEvent) {
		if (e.features && e.features.length > 0) {
			const feature = e.features[0];
			
			// Update hover state
			if (hoveredFeature) {
				map.setFeatureState(hoveredFeature, { hover: false });
			}
			hoveredFeature = { source: feature.source, id: feature.id };
			map.setFeatureState(hoveredFeature, { hover: true });

			// Show popup
			showPropertyPopup(e, feature.properties);
		}
	}

	function handleMouseLeave() {
		if (hoveredFeature) {
			map.setFeatureState(hoveredFeature, { hover: false });
			hoveredFeature = null;
		}
		
		if (popup) {
			popup.remove();
			popup = null;
		}
	}

	function handlePropertyClick(e: mapboxgl.MapMouseEvent) {
		if (e.features && e.features.length > 0) {
			const feature = e.features[0];
			const property = feature.properties as Property;
			mapStore.selectProperty(property);
		}
	}

	function handleClusterClick(e: mapboxgl.MapMouseEvent) {
		if (e.features && e.features.length > 0) {
			const feature = e.features[0];
			const clusterId = feature.properties?.cluster_id;
			
			if (clusterId) {
				const source = map.getSource('properties') as mapboxgl.GeoJSONSource;
				source.getClusterExpansionZoom(clusterId, (err, zoom) => {
					if (!err && feature.geometry.type === 'Point') {
						map.easeTo({
							center: feature.geometry.coordinates as [number, number],
							zoom: (zoom || 0) + 1
						});
					}
				});
			}
		}
	}

	function showPropertyPopup(e: mapboxgl.MapMouseEvent, properties: any) {
		if (popup) {
			popup.remove();
		}

		const price = properties.price ? `$${properties.price.toLocaleString()}` : properties.priceLabel;
		const size = properties.size ? `${properties.size} ${properties.sizeUnit}` : '';

		popup = new mapboxgl.Popup({ closeButton: false, offset: 15 })
			.setLngLat(e.lngLat)
			.setHTML(`
				<div class="property-popup">
					<h3 class="font-semibold text-sm mb-1">${properties.address}</h3>
					<p class="text-lg font-bold text-green-600 mb-1">${price}</p>
					<div class="flex items-center gap-2 mb-1">
						<span class="status-${properties.status} px-2 py-1 rounded-full text-xs font-medium">
							${properties.status}
						</span>
					</div>
					${size ? `<p class="text-xs text-gray-600">${size}</p>` : ''}
				</div>
			`)
			.addTo(map);
	}

	function handleViewportChange() {
		const bounds = map.getBounds();
		loadPropertiesInViewport(bounds);
		
		mapStore.updateCenter([map.getCenter().lng, map.getCenter().lat]);
	}

	function handleZoomChange() {
		const zoom = map.getZoom();
		mapStore.updateZoom(zoom);
		
		// Toggle layers based on zoom level
		if (zoom < 14) {
			map.setLayoutProperty('property-clusters', 'visibility', 'visible');
			map.setLayoutProperty('cluster-count', 'visibility', 'visible');
			map.setLayoutProperty('property-points', 'visibility', 'none');
			map.setLayoutProperty('property-polygons', 'visibility', 'none');
			map.setLayoutProperty('property-borders', 'visibility', 'none');
		} else if (zoom < 16) {
			map.setLayoutProperty('property-clusters', 'visibility', 'none');
			map.setLayoutProperty('cluster-count', 'visibility', 'none');
			map.setLayoutProperty('property-points', 'visibility', 'visible');
			map.setLayoutProperty('property-polygons', 'visibility', 'none');
			map.setLayoutProperty('property-borders', 'visibility', 'none');
		} else {
			map.setLayoutProperty('property-clusters', 'visibility', 'none');
			map.setLayoutProperty('cluster-count', 'visibility', 'none');
			map.setLayoutProperty('property-points', 'visibility', 'none');
			map.setLayoutProperty('property-polygons', 'visibility', 'visible');
			map.setLayoutProperty('property-borders', 'visibility', 'visible');
		}
	}

	async function loadPropertiesInViewport(bounds: mapboxgl.LngLatBounds) {
		try {
			const response = await fetch('/api/v1/properties/viewport', {
				method: 'POST',
				headers: { 'Content-Type': 'application/json' },
				body: JSON.stringify({
					bounds: {
						north: bounds.getNorth(),
						south: bounds.getSouth(),
						east: bounds.getEast(),
						west: bounds.getWest()
					},
					zoom: map.getZoom(),
					filters: $mapStore.filters
				})
			});

			if (response.ok) {
				const data = await response.json();
				updateMapData(data.data);
			}
		} catch (error) {
			console.error('Failed to load properties:', error);
		}
	}

	function updateMapData(data: any) {
		// Update points source
		const pointFeatures = (data.points || []).map((property: Property) => ({
			type: 'Feature',
			properties: property,
			geometry: {
				type: 'Point',
				coordinates: [property.longitude, property.latitude]
			}
		}));

		const source = map.getSource('properties') as mapboxgl.GeoJSONSource;
		if (source) {
			source.setData({
				type: 'FeatureCollection',
				features: pointFeatures
			});
		}

		// Update polygons if available
		if (data.polygons) {
			const polygonSource = map.getSource('property-boundaries') as mapboxgl.GeoJSONSource;
			if (polygonSource) {
				polygonSource.setData({
					type: 'FeatureCollection',
					features: data.polygons
				});
			}
		}

		mapStore.setVisibleProperties(data.points || []);
	}

	function loadInitialData() {
		const bounds = map.getBounds();
		loadPropertiesInViewport(bounds);
	}

	// Reactive updates when filters change
	$: if (mounted && map && $mapStore.filters) {
		const bounds = map.getBounds();
		loadPropertiesInViewport(bounds);
	}
</script>

<div bind:this={mapContainer} class="w-full h-full">
	<!-- Map will be rendered here -->
</div>

<!-- Map Controls -->
<MapControls />

<!-- Property Filters -->
<PropertyFilters />

<style>
	:global(.mapboxgl-popup-content) {
		padding: 0 !important;
		border-radius: 8px !important;
	}
	
	:global(.property-popup) {
		padding: 12px;
		min-width: 200px;
	}
</style>