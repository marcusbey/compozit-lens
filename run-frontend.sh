#!/bin/bash

echo "🌐 Starting Compozit Spot Frontend"
echo "=================================="

# Navigate to web directory
cd web

# Check if Node.js is installed
if ! command -v node &> /dev/null; then
    echo "❌ Node.js is not installed. Please install Node.js first."
    exit 1
fi

# Check if npm is installed
if ! command -v npm &> /dev/null; then
    echo "❌ npm is not installed. Please install npm first."
    exit 1
fi

# Check if .env exists
if [ ! -f .env ]; then
    echo "❌ .env file not found in web/ directory. Please create it with your configuration."
    exit 1
fi

echo "✅ Node.js version: $(node --version)"
echo "✅ npm version: $(npm --version)"

# Install dependencies if node_modules doesn't exist
if [ ! -d "node_modules" ]; then
    echo ""
    echo "📦 Installing dependencies..."
    npm install
    
    if [ $? -ne 0 ]; then
        echo "❌ Failed to install dependencies"
        exit 1
    fi
    echo "✅ Dependencies installed"
fi

# Load environment variables for display
if [ -f .env ]; then
    set -a
    source .env
    set +a
    
    echo "🔧 Configuration:"
    echo "   API Base URL: ${VITE_API_BASE_URL:-http://localhost:8080}"
    echo "   WebSocket URL: ${VITE_WS_URL:-ws://localhost:8080}"
    echo "   Environment: ${VITE_ENVIRONMENT:-development}"
    echo "   Mapbox Token: $(echo ${VITE_MAPBOX_ACCESS_TOKEN:0:20}...)"
fi

echo ""
echo "🎯 Starting SvelteKit development server..."
echo "📍 Frontend will be available at: http://localhost:5173"
echo "🗺️  Map integration: Mapbox GL JS with clustering"
echo "💬 Chat integration: Claude AI agent"
echo ""
echo "Press Ctrl+C to stop the server"
echo ""

# Start the development server
npm run dev