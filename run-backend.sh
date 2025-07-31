#!/bin/bash

echo "🚀 Starting Compozit Spot Backend"
echo "================================="

# Check if Go is installed
if ! command -v go &> /dev/null; then
    echo "❌ Go is not installed. Please install Go first."
    exit 1
fi

# Check if .env exists
if [ ! -f .env ]; then
    echo "❌ .env file not found. Please create it with your configuration."
    exit 1
fi

# Load environment variables
set -a
source .env
set +a

echo "✅ Environment loaded"
echo "📡 Database: $(echo $DATABASE_URI | cut -d'@' -f2)"
echo "🔑 AI Provider: Anthropic Claude"
echo "🗺️  Maps: Mapbox"

# Build and run the server
echo ""
echo "🔨 Building application..."
go build -o bin/compozit-spot ./cmd/server

if [ $? -eq 0 ]; then
    echo "✅ Build successful"
    echo ""
    echo "🎯 Starting server on port ${PORT:-8080}..."
    echo "📍 API will be available at: http://localhost:${PORT:-8080}"
    echo "🏥 Health check: http://localhost:${PORT:-8080}/health"
    echo ""
    echo "Press Ctrl+C to stop the server"
    echo ""
    
    ./bin/compozit-spot
else
    echo "❌ Build failed"
    exit 1
fi