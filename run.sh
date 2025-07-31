#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
PURPLE='\033[0;35m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# Function to display help
show_help() {
    echo -e "${CYAN}🚀 Compozit Spot Development Server${NC}"
    echo -e "${CYAN}====================================${NC}"
    echo ""
    echo -e "${YELLOW}Usage:${NC}"
    echo "  ./run.sh              # Run both backend and frontend"
    echo "  ./run.sh --backend    # Run only backend"
    echo "  ./run.sh --frontend   # Run only frontend"
    echo "  ./run.sh --help       # Show this help"
    echo ""
    echo -e "${YELLOW}Examples:${NC}"
    echo "  ./run.sh --backend    # Start Go server on port 8080"
    echo "  ./run.sh --frontend   # Start SvelteKit on port 5173"
    echo "  ./run.sh              # Start both (recommended for development)"
    echo ""
}

# Function to run backend
run_backend() {
    echo -e "${BLUE}🚀 Starting Compozit Spot Backend${NC}"
    echo -e "${BLUE}==================================${NC}"

    # Check if Go is installed
    if ! command -v go &> /dev/null; then
        echo -e "${RED}❌ Go is not installed. Please install Go first.${NC}"
        exit 1
    fi

    # Check if .env exists
    if [ ! -f .env ]; then
        echo -e "${RED}❌ .env file not found. Please create it with your configuration.${NC}"
        exit 1
    fi

    # Load environment variables
    set -a
    source .env
    set +a

    echo -e "${GREEN}✅ Environment loaded${NC}"
    echo -e "${CYAN}📡 Database: $(echo $DATABASE_URI | cut -d'@' -f2)${NC}"
    echo -e "${CYAN}🔑 AI Provider: Anthropic Claude${NC}"
    echo -e "${CYAN}🗺️  Maps: Mapbox${NC}"

    # Create bin directory if it doesn't exist
    mkdir -p bin

    # Build and run the server
    echo ""
    echo -e "${YELLOW}🔨 Building application...${NC}"
    go build -o bin/compozit-spot ./cmd/server

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}✅ Build successful${NC}"
        echo ""
        echo -e "${PURPLE}🎯 Starting server on port ${PORT:-8080}...${NC}"
        echo -e "${CYAN}📍 API will be available at: http://localhost:${PORT:-8080}${NC}"
        echo -e "${CYAN}🏥 Health check: http://localhost:${PORT:-8080}/health${NC}"
        echo -e "${CYAN}🗺️  Map API: http://localhost:${PORT:-8080}/api/v1/properties/viewport${NC}"
        echo ""
        echo -e "${YELLOW}Press Ctrl+C to stop the server${NC}"
        echo ""
        
        ./bin/compozit-spot
    else
        echo -e "${RED}❌ Build failed${NC}"
        exit 1
    fi
}

# Function to run frontend
run_frontend() {
    echo -e "${GREEN}🌐 Starting Compozit Spot Frontend${NC}"
    echo -e "${GREEN}==================================${NC}"

    # Navigate to web directory
    cd web

    # Check if Node.js is installed
    if ! command -v node &> /dev/null; then
        echo -e "${RED}❌ Node.js is not installed. Please install Node.js first.${NC}"
        exit 1
    fi

    # Check if npm is installed
    if ! command -v npm &> /dev/null; then
        echo -e "${RED}❌ npm is not installed. Please install npm first.${NC}"
        exit 1
    fi

    # Check if .env exists
    if [ ! -f .env ]; then
        echo -e "${RED}❌ .env file not found in web/ directory. Please create it with your configuration.${NC}"
        exit 1
    fi

    echo -e "${GREEN}✅ Node.js version: $(node --version)${NC}"
    echo -e "${GREEN}✅ npm version: $(npm --version)${NC}"

    # Install dependencies if node_modules doesn't exist
    if [ ! -d "node_modules" ]; then
        echo ""
        echo -e "${YELLOW}📦 Installing dependencies...${NC}"
        npm install
        
        if [ $? -ne 0 ]; then
            echo -e "${RED}❌ Failed to install dependencies${NC}"
            exit 1
        fi
        echo -e "${GREEN}✅ Dependencies installed${NC}"
    fi

    # Load environment variables for display
    if [ -f .env ]; then
        set -a
        source .env
        set +a
        
        echo -e "${CYAN}🔧 Configuration:${NC}"
        echo -e "${CYAN}   API Base URL: ${VITE_API_BASE_URL:-http://localhost:8080}${NC}"
        echo -e "${CYAN}   WebSocket URL: ${VITE_WS_URL:-ws://localhost:8080}${NC}"
        echo -e "${CYAN}   Environment: ${VITE_ENVIRONMENT:-development}${NC}"
        echo -e "${CYAN}   Mapbox Token: $(echo ${VITE_MAPBOX_ACCESS_TOKEN:0:20}...)${NC}"
    fi

    echo ""
    echo -e "${PURPLE}🎯 Starting SvelteKit development server...${NC}"
    echo -e "${CYAN}📍 Frontend will be available at: http://localhost:5173${NC}"
    echo -e "${CYAN}🗺️  Map integration: Mapbox GL JS with clustering${NC}"
    echo -e "${CYAN}💬 Chat integration: Claude AI agent${NC}"
    echo ""
    echo -e "${YELLOW}Press Ctrl+C to stop the server${NC}"
    echo ""

    # Start the development server
    npm run dev
}

# Function to run both backend and frontend
run_both() {
    echo -e "${PURPLE}🚀 Starting Compozit Spot (Full Stack)${NC}"
    echo -e "${PURPLE}=====================================${NC}"
    echo ""
    echo -e "${YELLOW}This will start both backend and frontend in parallel${NC}"
    echo -e "${CYAN}Backend: http://localhost:8080${NC}"
    echo -e "${CYAN}Frontend: http://localhost:5173${NC}"
    echo ""
    echo -e "${YELLOW}Press Ctrl+C to stop both servers${NC}"
    echo ""

    # Create a function to handle cleanup
    cleanup() {
        echo ""
        echo -e "${YELLOW}🛑 Shutting down servers...${NC}"
        kill $(jobs -p) 2>/dev/null
        exit 0
    }

    # Set trap to handle Ctrl+C
    trap cleanup SIGINT

    # Start backend in background
    (
        echo -e "${BLUE}[BACKEND] Starting...${NC}"
        run_backend 2>&1 | sed "s/^/$(echo -e ${BLUE})[BACKEND]$(echo -e ${NC}) /"
    ) &

    # Wait a moment for backend to start
    sleep 2

    # Start frontend in background
    (
        echo -e "${GREEN}[FRONTEND] Starting...${NC}"
        run_frontend 2>&1 | sed "s/^/$(echo -e ${GREEN})[FRONTEND]$(echo -e ${NC}) /"
    ) &

    # Wait for both processes
    wait
}

# Parse command line arguments
case "${1:-}" in
    --backend|-b)
        run_backend
        ;;
    --frontend|-f)
        run_frontend
        ;;
    --help|-h)
        show_help
        ;;
    "")
        run_both
        ;;
    *)
        echo -e "${RED}❌ Unknown option: $1${NC}"
        echo ""
        show_help
        exit 1
        ;;
esac