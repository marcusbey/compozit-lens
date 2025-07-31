import { writable } from 'svelte/store';
import { io, type Socket } from 'socket.io-client';

export interface ChatMessage {
	id: string;
	role: 'user' | 'assistant';
	content: string;
	timestamp: Date;
	metadata?: {
		propertyIds?: string[];
		mapBounds?: any;
		searchCriteria?: any;
		agentUsed?: string;
	};
}

export interface ChatState {
	messages: ChatMessage[];
	isConnected: boolean;
	isTyping: boolean;
	sessionId: string | null;
	language: 'en' | 'fr';
	socket: Socket | null;
}

const initialState: ChatState = {
	messages: [],
	isConnected: false,
	isTyping: false,
	sessionId: null,
	language: 'en',
	socket: null
};

function createChatStore() {
	const { subscribe, set, update } = writable<ChatState>(initialState);

	return {
		subscribe,
		initialize: () => {
			const socket = io('ws://localhost:8080');
			
			socket.on('connect', () => {
				update(state => ({ ...state, isConnected: true, socket }));
			});

			socket.on('disconnect', () => {
				update(state => ({ ...state, isConnected: false }));
			});

			socket.on('response', (data: any) => {
				update(state => ({
					...state,
					isTyping: false,
					messages: [...state.messages, {
						id: data.message.id,
						role: 'assistant',
						content: data.message.content,
						timestamp: new Date(),
						metadata: data.message.metadata
					}],
					sessionId: data.session_id
				}));
			});

			socket.on('error', (error: any) => {
				console.error('Chat error:', error);
				update(state => ({ ...state, isTyping: false }));
			});
		},
		sendMessage: (content: string) => {
			update(state => {
				const userMessage: ChatMessage = {
					id: crypto.randomUUID(),
					role: 'user',
					content,
					timestamp: new Date()
				};

				// Send to server via WebSocket
				if (state.socket) {
					state.socket.emit('chat', {
						type: 'chat',
						session_id: state.sessionId || crypto.randomUUID(),
						message: content,
						language: state.language
					});
				}

				return {
					...state,
					messages: [...state.messages, userMessage],
					isTyping: true
				};
			});
		},
		setLanguage: (language: 'en' | 'fr') => {
			update(state => ({ ...state, language }));
		},
		clearMessages: () => {
			update(state => ({ ...state, messages: [], sessionId: null }));
		},
		disconnect: () => {
			update(state => {
				if (state.socket) {
					state.socket.disconnect();
				}
				return { ...initialState };
			});
		}
	};
}

export const chatStore = createChatStore();