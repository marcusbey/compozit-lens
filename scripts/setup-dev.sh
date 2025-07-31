#!/bin/bash

# Compozit Spot - Development Environment Setup Script
# This script sets up everything needed to run the application

set -e  # Exit on error

echo "🚀 Compozit Spot - Development Setup"
echo "===================================="

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check prerequisites
check_command() {
    if ! command -v $1 &> /dev/null; then
        echo -e "${RED}❌ $1 is not installed${NC}"
        return 1
    else
        echo -e "${GREEN}✅ $1 is installed${NC}"
        return 0
    fi
}

echo -e "\n${YELLOW}Checking prerequisites...${NC}"
PREREQ_MET=true

check_command "go" || PREREQ_MET=false
check_command "node" || PREREQ_MET=false
check_command "npm" || PREREQ_MET=false
check_command "psql" || PREREQ_MET=false
check_command "redis-cli" || PREREQ_MET=false

if [ "$PREREQ_MET" = false ]; then
    echo -e "\n${RED}Please install missing prerequisites before continuing.${NC}"
    echo "Required:"
    echo "- Go 1.21+ (https://golang.org/dl/)"
    echo "- Node.js 18+ (https://nodejs.org/)"
    echo "- PostgreSQL 14+ (https://www.postgresql.org/download/)"
    echo "- Redis (https://redis.io/download)"
    exit 1
fi

# Step 1: Setup environment files
echo -e "\n${YELLOW}Step 1: Setting up environment files...${NC}"

if [ ! -f .env ]; then
    cp .env.example .env
    echo -e "${GREEN}Created .env file${NC}"
    echo -e "${YELLOW}⚠️  Please edit .env and add your ANTHROPIC_API_KEY${NC}"
else
    echo -e "${GREEN}.env file already exists${NC}"
fi

if [ ! -f web/.env ]; then
    cp web/.env.example web/.env
    echo -e "${GREEN}Created web/.env file${NC}"
else
    echo -e "${GREEN}web/.env file already exists${NC}"
fi

# Step 2: Setup PostgreSQL database
echo -e "\n${YELLOW}Step 2: Setting up PostgreSQL database...${NC}"

# Check if database exists
if psql -U postgres -lqt | cut -d \| -f 1 | grep -qw compozit_spot_dev; then
    echo -e "${GREEN}Database 'compozit_spot_dev' already exists${NC}"
else
    echo "Creating database..."
    createdb -U postgres compozit_spot_dev
    echo -e "${GREEN}Database created${NC}"
fi

# Enable PostGIS extension
echo "Enabling PostGIS extension..."
psql -U postgres -d compozit_spot_dev -c "CREATE EXTENSION IF NOT EXISTS postgis;" 2>/dev/null || true
psql -U postgres -d compozit_spot_dev -c "CREATE EXTENSION IF NOT EXISTS \"uuid-ossp\";" 2>/dev/null || true
echo -e "${GREEN}PostGIS enabled${NC}"

# Step 3: Run database migrations
echo -e "\n${YELLOW}Step 3: Running database migrations...${NC}"

# Install golang-migrate if not present
if ! command -v migrate &> /dev/null; then
    echo "Installing golang-migrate..."
    go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest
fi

# Run migrations
DATABASE_URL="postgres://postgres:postgres@localhost:5432/compozit_spot_dev?sslmode=disable"
migrate -path ./migrations -database "$DATABASE_URL" up
echo -e "${GREEN}Migrations completed${NC}"

# Step 4: Install Go dependencies
echo -e "\n${YELLOW}Step 4: Installing Go dependencies...${NC}"
go mod download
echo -e "${GREEN}Go dependencies installed${NC}"

# Step 5: Install frontend dependencies
echo -e "\n${YELLOW}Step 5: Installing frontend dependencies...${NC}"
cd web
npm install
cd ..
echo -e "${GREEN}Frontend dependencies installed${NC}"

# Step 6: Check Redis
echo -e "\n${YELLOW}Step 6: Checking Redis...${NC}"
if redis-cli ping > /dev/null 2>&1; then
    echo -e "${GREEN}Redis is running${NC}"
else
    echo -e "${YELLOW}Starting Redis...${NC}"
    if command -v brew &> /dev/null; then
        brew services start redis
    else
        echo -e "${RED}Please start Redis manually: redis-server${NC}"
    fi
fi

# Step 7: Create run scripts
echo -e "\n${YELLOW}Step 7: Creating run scripts...${NC}"

# Backend run script
cat > run-backend.sh << 'EOF'
#!/bin/bash
echo "🚀 Starting Compozit Spot Backend..."
export $(cat .env | grep -v '^#' | xargs)
go run cmd/server/main.go
EOF
chmod +x run-backend.sh

# Frontend run script
cat > run-frontend.sh << 'EOF'
#!/bin/bash
echo "🚀 Starting Compozit Spot Frontend..."
cd web
npm run dev
EOF
chmod +x run-frontend.sh

# Combined run script
cat > run-dev.sh << 'EOF'
#!/bin/bash
echo "🚀 Starting Compozit Spot Development Environment..."
echo "This will open two terminal windows/tabs"

# Function to open new terminal
open_terminal() {
    if [[ "$OSTYPE" == "darwin"* ]]; then
        # macOS
        osascript -e "tell app \"Terminal\" to do script \"cd $(pwd) && $1\""
    elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
        # Linux
        if command -v gnome-terminal &> /dev/null; then
            gnome-terminal -- bash -c "cd $(pwd) && $1; exec bash"
        elif command -v xterm &> /dev/null; then
            xterm -e "cd $(pwd) && $1; bash" &
        else
            echo "Please run $1 in a new terminal"
        fi
    else
        echo "Please run $1 in a new terminal"
    fi
}

# Start backend in new terminal
open_terminal "./run-backend.sh"

# Wait a bit for backend to start
sleep 3

# Start frontend in new terminal
open_terminal "./run-frontend.sh"

echo ""
echo "✅ Development environment starting..."
echo ""
echo "Backend will run on: http://localhost:8080"
echo "Frontend will run on: http://localhost:5173"
echo ""
echo "⚠️  Make sure to add your ANTHROPIC_API_KEY to .env file!"
echo ""
echo "Press Ctrl+C to stop watching this terminal."
echo "The backend and frontend are running in separate terminals."

# Keep this terminal open
while true; do
    sleep 1
done
EOF
chmod +x run-dev.sh

echo -e "${GREEN}Run scripts created${NC}"

# Final instructions
echo -e "\n${GREEN}✅ Setup complete!${NC}"
echo -e "\n${YELLOW}Next steps:${NC}"
echo "1. Edit .env and add your ANTHROPIC_API_KEY"
echo "2. Run the application:"
echo "   - Both services: ${GREEN}./run-dev.sh${NC}"
echo "   - Backend only: ${GREEN}./run-backend.sh${NC}"
echo "   - Frontend only: ${GREEN}./run-frontend.sh${NC}"
echo ""
echo "The application will be available at:"
echo "- Frontend: ${GREEN}http://localhost:5173${NC}"
echo "- Backend API: ${GREEN}http://localhost:8080${NC}"
echo ""
echo "Happy coding! 🎉"