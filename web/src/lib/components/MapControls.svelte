<script lang="ts">
	import { mapStore } from '$lib/stores/mapStore';

	const mapStyles = [
		{ value: 'mapbox://styles/mapbox/streets-v12', label: 'Streets' },
		{ value: 'mapbox://styles/mapbox/satellite-streets-v12', label: 'Satellite' },
		{ value: 'mapbox://styles/mapbox/outdoors-v12', label: 'Outdoors' },
		{ value: 'mapbox://styles/mapbox/light-v11', label: 'Light' },
		{ value: 'mapbox://styles/mapbox/dark-v11', label: 'Dark' }
	];

	function changeMapStyle(event: Event) {
		const target = event.target as HTMLSelectElement;
		const newStyle = target.value;
		
		mapStore.setStyle(newStyle);
		
		if ($mapStore.map) {
			$mapStore.map.setStyle(newStyle);
		}
	}
</script>

<div class="map-controls">
	<div class="bg-white rounded-lg shadow-lg p-3 mb-2">
		<label for="map-style" class="block text-xs font-medium text-gray-700 mb-1">
			Map Style
		</label>
		<select 
			id="map-style"
			class="w-full text-sm border-none bg-transparent focus:outline-none cursor-pointer"
			value={$mapStore.style}
			on:change={changeMapStyle}
		>
			{#each mapStyles as style}
				<option value={style.value}>{style.label}</option>
			{/each}
		</select>
	</div>

	<!-- Additional controls can be added here -->
	<div class="bg-white rounded-lg shadow-lg p-3 mb-2">
		<div class="flex flex-col gap-2">
			<button
				class="text-xs bg-gray-100 hover:bg-gray-200 px-2 py-1 rounded transition-colors"
				on:click={() => $mapStore.map?.zoomIn()}
				disabled={!$mapStore.isLoaded}
			>
				Zoom In
			</button>
			<button
				class="text-xs bg-gray-100 hover:bg-gray-200 px-2 py-1 rounded transition-colors"
				on:click={() => $mapStore.map?.zoomOut()}
				disabled={!$mapStore.isLoaded}
			>
				Zoom Out
			</button>
		</div>
	</div>

	<!-- Legend -->
	<div class="bg-white rounded-lg shadow-lg p-3">
		<h3 class="text-xs font-medium text-gray-700 mb-2">Property Status</h3>
		<div class="space-y-1">
			<div class="flex items-center gap-2">
				<div class="w-3 h-3 rounded-full bg-green-500"></div>
				<span class="text-xs text-gray-600">Available</span>
			</div>
			<div class="flex items-center gap-2">
				<div class="w-3 h-3 rounded-full bg-red-500"></div>
				<span class="text-xs text-gray-600">Sold</span>
			</div>
			<div class="flex items-center gap-2">
				<div class="w-3 h-3 rounded-full bg-orange-500"></div>
				<span class="text-xs text-gray-600">Pending</span>
			</div>
			<div class="flex items-center gap-2">
				<div class="w-3 h-3 rounded-full bg-purple-500"></div>
				<span class="text-xs text-gray-600">Reserved</span>
			</div>
		</div>
	</div>
</div>