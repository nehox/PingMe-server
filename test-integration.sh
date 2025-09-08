#!/bin/bash

# PingMe Server - Automated Testing Script
# This script tests the entire application stack

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}🧪 PingMe Server - Automated Testing${NC}"
echo "================================="

# Test 1: Docker availability
echo -e "${YELLOW}📋 Test 1: Checking Docker availability...${NC}"
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}❌ Docker is not running${NC}"
    exit 1
fi
echo -e "${GREEN}✅ Docker is available${NC}"

# Test 2: Start PostgreSQL
echo -e "${YELLOW}📋 Test 2: Starting PostgreSQL...${NC}"
docker-compose up -d postgres
sleep 5

# Wait for PostgreSQL
echo -e "${YELLOW}⏳ Waiting for PostgreSQL to be ready...${NC}"
until docker-compose exec postgres pg_isready -U postgres; do
    echo "Waiting for PostgreSQL..."
    sleep 2
done
echo -e "${GREEN}✅ PostgreSQL is ready${NC}"

# Test 3: Build Docker image
echo -e "${YELLOW}📋 Test 3: Building Docker image...${NC}"
docker build -t pingme-server-test .
echo -e "${GREEN}✅ Docker image built successfully${NC}"

# Test 4: Run migrations
echo -e "${YELLOW}📋 Test 4: Running database migrations...${NC}"
docker run --rm --network "pingme-server_default" \
    -e DATABASE_HOST=postgres \
    -e DATABASE_PASSWORD=password \
    -e DATABASE_NAME=pingme \
    -e DATABASE_USERNAME=postgres \
    pingme-server-test migrate --yes
echo -e "${GREEN}✅ Migrations completed${NC}"

# Test 5: Start server in background
echo -e "${YELLOW}📋 Test 5: Starting server...${NC}"
docker run -d --name pingme-test-server --network "pingme-server_default" \
    -p 8080:8080 \
    -e DATABASE_HOST=postgres \
    -e DATABASE_PASSWORD=password \
    -e DATABASE_NAME=pingme \
    -e DATABASE_USERNAME=postgres \
    -e JWT_SECRET=test-secret-key \
    pingme-server-test serve

# Wait for server to start
echo -e "${YELLOW}⏳ Waiting for server to start...${NC}"
sleep 10

# Test 6: Health check
echo -e "${YELLOW}📋 Test 6: Testing health endpoint...${NC}"
if curl -f http://localhost:8080/ > /dev/null 2>&1; then
    echo -e "${GREEN}✅ Health endpoint responding${NC}"
else
    echo -e "${RED}❌ Health endpoint not responding${NC}"
    docker logs pingme-test-server
    exit 1
fi

# Test 7: Register user
echo -e "${YELLOW}📋 Test 7: Testing user registration...${NC}"
REGISTER_RESPONSE=$(curl -s -X POST http://localhost:8080/api/v1/auth/register \
    -H "Content-Type: application/json" \
    -d '{
        "email": "test@example.com",
        "username": "testuser",
        "password": "testpassword123"
    }')

if echo "$REGISTER_RESPONSE" | grep -q "token"; then
    echo -e "${GREEN}✅ User registration working${NC}"
    TOKEN=$(echo "$REGISTER_RESPONSE" | grep -o '"token":"[^"]*"' | cut -d'"' -f4)
    USER_ID=$(echo "$REGISTER_RESPONSE" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
else
    echo -e "${RED}❌ User registration failed${NC}"
    echo "Response: $REGISTER_RESPONSE"
    exit 1
fi

# Test 8: Login user
echo -e "${YELLOW}📋 Test 8: Testing user login...${NC}"
LOGIN_RESPONSE=$(curl -s -X POST http://localhost:8080/api/v1/auth/login \
    -H "Content-Type: application/json" \
    -d '{
        "email": "test@example.com",
        "password": "testpassword123"
    }')

if echo "$LOGIN_RESPONSE" | grep -q "token"; then
    echo -e "${GREEN}✅ User login working${NC}"
else
    echo -e "${RED}❌ User login failed${NC}"
    echo "Response: $LOGIN_RESPONSE"
    exit 1
fi

# Test 9: Get current user
echo -e "${YELLOW}📋 Test 9: Testing authenticated endpoint...${NC}"
USER_RESPONSE=$(curl -s -H "Authorization: Bearer $TOKEN" \
    http://localhost:8080/api/v1/users/me)

if echo "$USER_RESPONSE" | grep -q "testuser"; then
    echo -e "${GREEN}✅ Authenticated endpoint working${NC}"
else
    echo -e "${RED}❌ Authenticated endpoint failed${NC}"
    echo "Response: $USER_RESPONSE"
    exit 1
fi

# Test 10: Create conversation
echo -e "${YELLOW}📋 Test 10: Testing conversation creation...${NC}"
CONVERSATION_RESPONSE=$(curl -s -X POST http://localhost:8080/api/v1/conversations \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $TOKEN" \
    -d "{
        \"participantIds\": [\"$USER_ID\"],
        \"title\": \"Test Conversation\"
    }")

if echo "$CONVERSATION_RESPONSE" | grep -q "Test Conversation"; then
    echo -e "${GREEN}✅ Conversation creation working${NC}"
    CONVERSATION_ID=$(echo "$CONVERSATION_RESPONSE" | grep -o '"id":"[^"]*"' | cut -d'"' -f4)
else
    echo -e "${RED}❌ Conversation creation failed${NC}"
    echo "Response: $CONVERSATION_RESPONSE"
    exit 1
fi

# Test 11: Send message
echo -e "${YELLOW}📋 Test 11: Testing message sending...${NC}"
MESSAGE_RESPONSE=$(curl -s -X POST "http://localhost:8080/api/v1/conversations/$CONVERSATION_ID/messages" \
    -H "Content-Type: application/json" \
    -H "Authorization: Bearer $TOKEN" \
    -d '{
        "content": "Hello, this is a test message!"
    }')

if echo "$MESSAGE_RESPONSE" | grep -q "Hello, this is a test message!"; then
    echo -e "${GREEN}✅ Message sending working${NC}"
else
    echo -e "${RED}❌ Message sending failed${NC}"
    echo "Response: $MESSAGE_RESPONSE"
    exit 1
fi

# Test 12: Get messages
echo -e "${YELLOW}📋 Test 12: Testing message retrieval...${NC}"
MESSAGES_RESPONSE=$(curl -s -H "Authorization: Bearer $TOKEN" \
    "http://localhost:8080/api/v1/conversations/$CONVERSATION_ID/messages")

if echo "$MESSAGES_RESPONSE" | grep -q "Hello, this is a test message!"; then
    echo -e "${GREEN}✅ Message retrieval working${NC}"
else
    echo -e "${RED}❌ Message retrieval failed${NC}"
    echo "Response: $MESSAGES_RESPONSE"
    exit 1
fi

# Cleanup
echo -e "${YELLOW}📋 Cleaning up test environment...${NC}"
docker stop pingme-test-server || true
docker rm pingme-test-server || true
docker-compose down
docker rmi pingme-server-test || true

echo ""
echo -e "${GREEN}🎉 All tests passed! PingMe Server is working correctly.${NC}"
echo ""
echo -e "${BLUE}📊 Test Summary:${NC}"
echo -e "${GREEN}✅ Docker environment${NC}"
echo -e "${GREEN}✅ PostgreSQL database${NC}"
echo -e "${GREEN}✅ Docker image build${NC}"
echo -e "${GREEN}✅ Database migrations${NC}"
echo -e "${GREEN}✅ Server startup${NC}"
echo -e "${GREEN}✅ Health endpoint${NC}"
echo -e "${GREEN}✅ User registration${NC}"
echo -e "${GREEN}✅ User login${NC}"
echo -e "${GREEN}✅ Authentication${NC}"
echo -e "${GREEN}✅ Conversation creation${NC}"
echo -e "${GREEN}✅ Message sending${NC}"
echo -e "${GREEN}✅ Message retrieval${NC}"
echo ""
echo -e "${BLUE}🚀 Ready for production deployment!${NC}"
