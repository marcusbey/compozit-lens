<script lang="ts">
	import { mapStore } from '$lib/stores/mapStore';

	let showFilters = false;
	let localFilters = { ...$mapStore.filters };

	function toggleFilters() {
		showFilters = !showFilters;
	}

	function applyFilters() {
		mapStore.updateFilters(localFilters);
	}

	function resetFilters() {
		localFilters = {
			status: ['available'],
			priceRange: {},
			sizeRange: {},
			propertyTypes: [],
			features: []
		};
		mapStore.updateFilters(localFilters);
	}

	function handleStatusChange(status: string, checked: boolean) {
		if (checked) {
			localFilters.status = [...localFilters.status, status];
		} else {
			localFilters.status = localFilters.status.filter(s => s !== status);
		}
		applyFilters();
	}

	function handlePropertyTypeChange(type: string, checked: boolean) {
		if (checked) {
			localFilters.propertyTypes = [...localFilters.propertyTypes, type];
		} else {
			localFilters.propertyTypes = localFilters.propertyTypes.filter(t => t !== type);
		}
		applyFilters();
	}
</script>

<div class="property-filters">
	<!-- Filter Toggle Button -->
	<button
		on:click={toggleFilters}
		class="bg-white rounded-lg shadow-lg p-3 mb-2 flex items-center gap-2 hover:bg-gray-50 transition-colors"
	>
		<svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
			<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M3 4a1 1 0 011-1h16a1 1 0 011 1v2.586a1 1 0 01-.293.707l-6.414 6.414a1 1 0 00-.293.707V17l-4 4v-6.586a1 1 0 00-.293-.707L3.293 7.207A1 1 0 013 6.5V4z" />
		</svg>
		<span class="text-sm font-medium">Filters</span>
		<svg 
			class="w-4 h-4 transition-transform {showFilters ? 'rotate-180' : ''}" 
			fill="none" 
			stroke="currentColor" 
			viewBox="0 0 24 24"
		>
			<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M19 9l-7 7-7-7" />
		</svg>
	</button>

	{#if showFilters}
		<div class="bg-white rounded-lg shadow-lg p-4 w-72">
			<!-- Status Filter -->
			<div class="mb-4">
				<h3 class="text-xs font-semibold text-gray-700 uppercase tracking-wide mb-2">Status</h3>
				<div class="space-y-2">
					{#each ['available', 'sold', 'pending', 'reserved'] as status}
						<label class="flex items-center gap-2">
							<input
								type="checkbox"
								checked={localFilters.status.includes(status)}
								on:change={(e) => handleStatusChange(status, e.target.checked)}
								class="rounded border-gray-300 text-compozit-blue focus:ring-compozit-blue"
							/>
							<span class="text-sm capitalize">{status}</span>
						</label>
					{/each}
				</div>
			</div>

			<!-- Price Range -->
			<div class="mb-4">
				<h3 class="text-xs font-semibold text-gray-700 uppercase tracking-wide mb-2">Price Range</h3>
				<div class="grid grid-cols-2 gap-2">
					<div>
						<label class="block text-xs text-gray-600 mb-1">Min</label>
						<input
							type="number"
							placeholder="$0"
							bind:value={localFilters.priceRange.min}
							on:change={applyFilters}
							class="w-full px-2 py-1 text-sm border border-gray-300 rounded focus:ring-compozit-blue focus:border-compozit-blue"
						/>
					</div>
					<div>
						<label class="block text-xs text-gray-600 mb-1">Max</label>
						<input
							type="number"
							placeholder="No limit"
							bind:value={localFilters.priceRange.max}
							on:change={applyFilters}
							class="w-full px-2 py-1 text-sm border border-gray-300 rounded focus:ring-compozit-blue focus:border-compozit-blue"
						/>
					</div>
				</div>
			</div>

			<!-- Size Range -->
			<div class="mb-4">
				<h3 class="text-xs font-semibold text-gray-700 uppercase tracking-wide mb-2">Size Range</h3>
				<div class="grid grid-cols-2 gap-2">
					<div>
						<label class="block text-xs text-gray-600 mb-1">Min (sq ft)</label>
						<input
							type="number"
							placeholder="0"
							bind:value={localFilters.sizeRange.min}
							on:change={applyFilters}
							class="w-full px-2 py-1 text-sm border border-gray-300 rounded focus:ring-compozit-blue focus:border-compozit-blue"
						/>
					</div>
					<div>
						<label class="block text-xs text-gray-600 mb-1">Max (sq ft)</label>
						<input
							type="number"
							placeholder="No limit"
							bind:value={localFilters.sizeRange.max}
							on:change={applyFilters}
							class="w-full px-2 py-1 text-sm border border-gray-300 rounded focus:ring-compozit-blue focus:border-compozit-blue"
						/>
					</div>
				</div>
			</div>

			<!-- Property Types -->
			<div class="mb-4">
				<h3 class="text-xs font-semibold text-gray-700 uppercase tracking-wide mb-2">Property Type</h3>
				<div class="space-y-2">
					{#each ['land', 'house', 'condo', 'commercial', 'industrial'] as type}
						<label class="flex items-center gap-2">
							<input
								type="checkbox"
								checked={localFilters.propertyTypes.includes(type)}
								on:change={(e) => handlePropertyTypeChange(type, e.target.checked)}
								class="rounded border-gray-300 text-compozit-blue focus:ring-compozit-blue"
							/>
							<span class="text-sm capitalize">{type}</span>
						</label>
					{/each}
				</div>
			</div>

			<!-- Action Buttons -->
			<div class="flex gap-2 pt-3 border-t border-gray-200">
				<button
					on:click={resetFilters}
					class="flex-1 px-3 py-2 text-sm text-gray-600 border border-gray-300 rounded hover:bg-gray-50 transition-colors"
				>
					Reset
				</button>
				<button
					on:click={applyFilters}
					class="flex-1 px-3 py-2 text-sm text-white bg-compozit-blue rounded hover:bg-blue-700 transition-colors"
				>
					Apply
				</button>
			</div>
		</div>
	{/if}
</div>