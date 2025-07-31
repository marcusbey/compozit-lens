/** @type {import('tailwindcss').Config} */
export default {
	content: ['./src/**/*.{html,js,svelte,ts}'],
	theme: {
		extend: {
			colors: {
				'compozit-blue': '#2563EB',
				'compozit-green': '#10B981',
				'compozit-orange': '#F59E0B',
				'compozit-red': '#EF4444'
			}
		}
	},
	plugins: []
};