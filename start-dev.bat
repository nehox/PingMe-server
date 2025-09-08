@echo off
REM PingMe Server Development Setup Script for Windows

echo 🚀 Starting PingMe Server Development Environment

REM Check if Docker is running
docker info >nul 2>&1
if errorlevel 1 (
    echo ❌ Docker is not running. Please start Docker Desktop first.
    echo    Download Docker Desktop: https://www.docker.com/products/docker-desktop/
    pause
    exit /b 1
)
echo ✅ Docker is running

REM Check if .env file exists
if not exist .env (
    echo ⚠️  .env file not found. Copying from .env.example
    copy .env.example .env
)

REM Check if Swift is available
swift --version >nul 2>&1
if errorlevel 1 (
    echo ❌ Swift not found. Using Docker-only development mode.
    echo 📋 Building with Docker...
    docker build -t pingme-server .
    
    echo 🐘 Starting services...
    docker-compose up -d postgres
    
    echo ⏳ Waiting for PostgreSQL...
    timeout /t 10 /nobreak >nul
    
    echo 📊 Running migrations...
    docker run --rm --network pingme-server_default -e DATABASE_HOST=postgres -e DATABASE_PASSWORD=password -e DATABASE_NAME=pingme -e DATABASE_USERNAME=postgres pingme-server migrate --yes
    
    echo 🌟 Starting server with Docker...
    docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d app
    
    echo ✅ Server started!
    echo 📚 API Documentation: http://localhost:8080/docs
    echo 💻 Server: http://localhost:8080
    echo 🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}
    echo 📊 Logs: docker-compose logs -f app
    
    pause
    exit /b
)

REM Swift development mode
echo 🐘 Starting PostgreSQL...
docker-compose up -d postgres

echo ⏳ Waiting for PostgreSQL to be ready...
:wait_for_postgres
docker-compose exec postgres pg_isready -U postgres >nul 2>&1
if errorlevel 1 (
    echo Waiting for PostgreSQL...
    timeout /t 2 /nobreak >nul
    goto wait_for_postgres
)

echo ✅ PostgreSQL is ready!

echo 🔨 Building the project...
swift build

echo 📊 Running database migrations...
swift run App migrate --yes

echo 🌟 Starting PingMe Server...
echo 📚 API Documentation: http://localhost:8080/docs
echo 💻 Server: http://localhost:8080
echo 🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}
echo 🧪 Test Client: Open test-client.html in your browser
echo.

swift run App serve
