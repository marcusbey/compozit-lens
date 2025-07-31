<script lang="ts">
	import { onMount } from 'svelte';
	import PropertyMap from '$lib/components/PropertyMap.svelte';
	import ChatInterface from '$lib/components/ChatInterface.svelte';
	import { mapStore } from '$lib/stores/mapStore';
	import { chatStore } from '$lib/stores/chatStore';

	let showChat = false;
	let mapContainer: HTMLDivElement;

	function toggleChat() {
		showChat = !showChat;
	}

	onMount(() => {
		// Initialize stores
		mapStore.initialize();
		chatStore.initialize();
	});
</script>

<svelte:head>
	<title>Compozit Spot - Find Your Perfect Property</title>
	<meta name="description" content="AI-powered real estate discovery platform for Canada and USA" />
</svelte:head>

<div class="h-full w-full relative flex">
	<!-- Map Section -->
	<div class="flex-1 relative">
		<PropertyMap bind:mapContainer />
		
		<!-- Floating Chat Toggle Button -->
		<button
			on:click={toggleChat}
			class="fixed bottom-6 right-6 z-50 bg-compozit-blue text-white rounded-full p-4 shadow-lg hover:bg-blue-700 transition-colors"
			aria-label="Toggle chat"
		>
			<svg class="w-6 h-6" fill="none" stroke="currentColor" viewBox="0 0 24 24">
				<path 
					stroke-linecap="round" 
					stroke-linejoin="round" 
					stroke-width="2" 
					d="M8 12h.01M12 12h.01M16 12h.01M21 12c0 4.418-3.582 8-8 8a8.959 8.959 0 01-4.906-1.476L3 21l2.476-5.094A8.959 8.959 0 013 12c0-4.418 3.582-8 8-8s8 3.582 8 8z" 
				/>
			</svg>
		</button>

		<!-- Property Count Badge -->
		{#if $mapStore.visibleProperties}
			<div class="absolute top-4 left-1/2 transform -translate-x-1/2 z-40">
				<div class="bg-white rounded-full px-4 py-2 shadow-lg border">
					<span class="text-sm font-medium text-gray-700">
						{$mapStore.visibleProperties.length} properties found
					</span>
				</div>
			</div>
		{/if}
	</div>

	<!-- Chat Panel -->
	{#if showChat}
		<div class="w-96 h-full bg-white border-l border-gray-200 flex flex-col">
			<div class="flex items-center justify-between p-4 border-b border-gray-200">
				<h2 class="text-lg font-semibold text-gray-900">Property Assistant</h2>
				<button
					on:click={toggleChat}
					class="text-gray-400 hover:text-gray-600 transition-colors"
					aria-label="Close chat"
				>
					<svg class="w-5 h-5" fill="none" stroke="currentColor" viewBox="0 0 24 24">
						<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M6 18L18 6M6 6l12 12" />
					</svg>
				</button>
			</div>
			<ChatInterface />
		</div>
	{/if}
</div>

<style>
	:global(body) {
		margin: 0;
		padding: 0;
		overflow: hidden;
	}
</style>