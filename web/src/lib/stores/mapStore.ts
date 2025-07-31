import { writable } from 'svelte/store';
import type { Map } from 'mapbox-gl';

export interface Property {
	id: string;
	type: string;
	status: 'available' | 'sold' | 'pending' | 'reserved';
	address: string;
	price?: number;
	priceLabel: string;
	size?: number;
	sizeUnit: string;
	latitude: number;
	longitude: number;
	features: string[];
	images: string[];
	description: string;
	zoning?: string;
}

export interface MapState {
	map: Map | null;
	isLoaded: boolean;
	center: [number, number];
	zoom: number;
	style: string;
	visibleProperties: Property[];
	selectedProperty: Property | null;
	filters: PropertyFilters;
}

export interface PropertyFilters {
	status: string[];
	priceRange: { min?: number; max?: number };
	sizeRange: { min?: number; max?: number };
	propertyTypes: string[];
	features: string[];
}

const initialState: MapState = {
	map: null,
	isLoaded: false,
	center: [-73.59416, 45.52139], // Montreal coordinates
	zoom: 14.11,
	style: 'mapbox://styles/mapbox/streets-v12',
	visibleProperties: [],
	selectedProperty: null,
	filters: {
		status: ['available'],
		priceRange: {},
		sizeRange: {},
		propertyTypes: [],
		features: []
	}
};

function createMapStore() {
	const { subscribe, set, update } = writable<MapState>(initialState);

	return {
		subscribe,
		initialize: () => {
			// Initialize any needed setup
		},
		setMap: (map: Map) => {
			update(state => ({ ...state, map, isLoaded: true }));
		},
		updateCenter: (center: [number, number]) => {
			update(state => ({ ...state, center }));
		},
		updateZoom: (zoom: number) => {
			update(state => ({ ...state, zoom }));
		},
		setStyle: (style: string) => {
			update(state => ({ ...state, style }));
		},
		setVisibleProperties: (properties: Property[]) => {
			update(state => ({ ...state, visibleProperties: properties }));
		},
		selectProperty: (property: Property | null) => {
			update(state => ({ ...state, selectedProperty: property }));
		},
		updateFilters: (filters: Partial<PropertyFilters>) => {
			update(state => ({
				...state,
				filters: { ...state.filters, ...filters }
			}));
		},
		reset: () => set(initialState)
	};
}

export const mapStore = createMapStore();