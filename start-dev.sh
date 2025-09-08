#!/bin/bash

# PingMe Server Development Setup Script

set -e

echo "🚀 Starting PingMe Server Development Environment"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Docker is not running. Please start Docker first.${NC}"
    exit 1
fi

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}⚠️  .env file not found. Copying from .env.example${NC}"
    cp .env.example .env
fi

# Start PostgreSQL
echo -e "${GREEN}🐘 Starting PostgreSQL...${NC}"
docker-compose up -d postgres

# Wait for PostgreSQL to be ready
echo -e "${YELLOW}⏳ Waiting for PostgreSQL to be ready...${NC}"
until docker-compose exec postgres pg_isready -U postgres; do
    echo "Waiting for PostgreSQL..."
    sleep 2
done

echo -e "${GREEN}✅ PostgreSQL is ready!${NC}"

# Build the project
echo -e "${GREEN}🔨 Building the project...${NC}"
swift build

# Run migrations
echo -e "${GREEN}📊 Running database migrations...${NC}"
swift run App migrate --yes

# Start the server
echo -e "${GREEN}🌟 Starting PingMe Server...${NC}"
echo -e "${YELLOW}📚 API Documentation: http://localhost:8080/docs${NC}"
echo -e "${YELLOW}💻 Server: http://localhost:8080${NC}"
echo -e "${YELLOW}🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}${NC}"
echo ""

swift run App serve
