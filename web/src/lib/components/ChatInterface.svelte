<script lang="ts">
	import { onMount } from 'svelte';
	import { chatStore, type ChatMessage } from '$lib/stores/chatStore';
	import { mapStore } from '$lib/stores/mapStore';

	let messageInput = '';
	let messagesContainer: HTMLDivElement;
	let isAtBottom = true;

	onMount(() => {
		// Auto-scroll to bottom when new messages arrive
		const unsubscribe = chatStore.subscribe(state => {
			if (messagesContainer && isAtBottom) {
				setTimeout(() => {
					messagesContainer.scrollTop = messagesContainer.scrollHeight;
				}, 100);
			}
		});

		return unsubscribe;
	});

	function sendMessage() {
		if (!messageInput.trim()) return;
		
		chatStore.sendMessage(messageInput.trim());
		messageInput = '';
	}

	function handleKeyPress(event: KeyboardEvent) {
		if (event.key === 'Enter' && !event.shiftKey) {
			event.preventDefault();
			sendMessage();
		}
	}

	function handleScroll() {
		if (messagesContainer) {
			const { scrollTop, scrollHeight, clientHeight } = messagesContainer;
			isAtBottom = Math.abs(scrollHeight - clientHeight - scrollTop) < 5;
		}
	}

	function formatTime(date: Date): string {
		return date.toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' });
	}

	function toggleLanguage() {
		const currentLang = $chatStore.language;
		chatStore.setLanguage(currentLang === 'en' ? 'fr' : 'en');
	}
</script>

<div class="chat-container">
	<!-- Chat Header -->
	<div class="flex items-center justify-between p-4 border-b border-gray-200 bg-gray-50">
		<div class="flex items-center gap-2">
			<div class="w-2 h-2 rounded-full {$chatStore.isConnected ? 'bg-green-500' : 'bg-red-500'}"></div>
			<span class="text-sm text-gray-600">
				{$chatStore.isConnected ? 'Connected' : 'Connecting...'}
			</span>
		</div>
		
		<button
			on:click={toggleLanguage}
			class="px-2 py-1 text-xs bg-white border border-gray-300 rounded hover:bg-gray-50 transition-colors"
		>
			{$chatStore.language.toUpperCase()}
		</button>
	</div>

	<!-- Messages -->
	<div 
		bind:this={messagesContainer}
		on:scroll={handleScroll}
		class="chat-messages flex-1 overflow-y-auto space-y-4"
	>
		{#if $chatStore.messages.length === 0}
			<div class="text-center text-gray-500 mt-8">
				<svg class="w-12 h-12 mx-auto mb-4 text-gray-300" fill="none" stroke="currentColor" viewBox="0 0 24 24">
					<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M8 12h.01M12 12h.01M16 12h.01M21 12c0 4.418-3.582 8-8 8a8.959 8.959 0 01-4.906-1.476L3 21l2.476-5.094A8.959 8.959 0 013 12c0-4.418 3.582-8 8-8s8 3.582 8 8z" />
				</svg>
				<p class="text-sm">
					{$chatStore.language === 'fr' 
						? 'Commencez une conversation pour trouver votre propriété idéale'
						: 'Start a conversation to find your perfect property'
					}
				</p>
				<p class="text-xs text-gray-400 mt-1">
					{$chatStore.language === 'fr'
						? 'Exemple: "Je cherche un terrain de 2 acres près de Montréal sous 200k$"'
						: 'Example: "I\'m looking for a 2-acre lot near Montreal under $200k"'
					}
				</p>
			</div>
		{/if}

		{#each $chatStore.messages as message (message.id)}
			<div class="flex {message.role === 'user' ? 'justify-end' : 'justify-start'}">
				<div class="max-w-xs lg:max-w-md">
					{#if message.role === 'assistant'}
						<div class="flex items-start gap-2">
							<div class="w-8 h-8 bg-compozit-blue rounded-full flex items-center justify-center flex-shrink-0">
								<svg class="w-4 h-4 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
									<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9.75 17L9 20l-1 1h8l-1-1-.75-3M3 13h18M5 17h14a2 2 0 002-2V5a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
								</svg>
							</div>
							<div>
								<div class="bg-gray-100 rounded-lg px-4 py-2">
									<p class="text-sm text-gray-800">{message.content}</p>
								</div>
								<p class="text-xs text-gray-500 mt-1">{formatTime(message.timestamp)}</p>
							</div>
						</div>
					{:else}
						<div class="flex justify-end">
							<div>
								<div class="bg-compozit-blue text-white rounded-lg px-4 py-2">
									<p class="text-sm">{message.content}</p>
								</div>
								<p class="text-xs text-gray-500 mt-1 text-right">{formatTime(message.timestamp)}</p>
							</div>
						</div>
					{/if}
				</div>
			</div>
		{/each}

		{#if $chatStore.isTyping}
			<div class="flex justify-start">
				<div class="flex items-start gap-2">
					<div class="w-8 h-8 bg-compozit-blue rounded-full flex items-center justify-center">
						<svg class="w-4 h-4 text-white" fill="none" stroke="currentColor" viewBox="0 0 24 24">
							<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M9.75 17L9 20l-1 1h8l-1-1-.75-3M3 13h18M5 17h14a2 2 0 002-2V5a2 2 0 00-2-2H5a2 2 0 00-2 2v10a2 2 0 002 2z" />
						</svg>
					</div>
					<div class="bg-gray-100 rounded-lg px-4 py-2">
						<div class="flex space-x-1">
							<div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce"></div>
							<div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce" style="animation-delay: 0.1s"></div>
							<div class="w-2 h-2 bg-gray-400 rounded-full animate-bounce" style="animation-delay: 0.2s"></div>
						</div>
					</div>
				</div>
			</div>
		{/if}
	</div>

	<!-- Input Area -->
	<div class="chat-input">
		<div class="flex gap-2">
			<textarea
				bind:value={messageInput}
				on:keypress={handleKeyPress}
				placeholder={$chatStore.language === 'fr' 
					? 'Décrivez la propriété que vous recherchez...'
					: 'Describe the property you\'re looking for...'
				}
				rows="1"
				class="flex-1 resize-none border border-gray-300 rounded-lg px-3 py-2 text-sm focus:ring-compozit-blue focus:border-compozit-blue"
				disabled={!$chatStore.isConnected}
			></textarea>
			<button
				on:click={sendMessage}
				disabled={!messageInput.trim() || !$chatStore.isConnected}
				class="px-4 py-2 bg-compozit-blue text-white rounded-lg hover:bg-blue-700 disabled:opacity-50 disabled:cursor-not-allowed transition-colors"
			>
				<svg class="w-4 h-4" fill="none" stroke="currentColor" viewBox="0 0 24 24">
					<path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="M12 19l9 2-9-18-9 18 9-2zm0 0v-8" />
				</svg>
			</button>
		</div>
		
		{#if $chatStore.messages.length > 0}
			<button
				on:click={() => chatStore.clearMessages()}
				class="w-full mt-2 text-xs text-gray-500 hover:text-gray-700 transition-colors"
			>
				{$chatStore.language === 'fr' ? 'Effacer la conversation' : 'Clear conversation'}
			</button>
		{/if}
	</div>
</div>