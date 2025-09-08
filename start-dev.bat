@echo off
REM PingMe Server Development Setup Script for Windows

echo 🚀 Starting PingMe Server Development Environment

REM Check if .env file exists
if not exist .env (
    echo ⚠️  .env file not found. Copying from .env.example
    copy .env.example .env
)

REM Start PostgreSQL
echo 🐘 Starting PostgreSQL...
docker-compose up -d postgres

REM Wait for PostgreSQL to be ready
echo ⏳ Waiting for PostgreSQL to be ready...
:wait_for_postgres
docker-compose exec postgres pg_isready -U postgres >nul 2>&1
if errorlevel 1 (
    echo Waiting for PostgreSQL...
    timeout /t 2 /nobreak >nul
    goto wait_for_postgres
)

echo ✅ PostgreSQL is ready!

REM Build the project
echo 🔨 Building the project...
swift build

REM Run migrations
echo 📊 Running database migrations...
swift run App migrate --yes

REM Start the server
echo 🌟 Starting PingMe Server...
echo 📚 API Documentation: http://localhost:8080/docs
echo 💻 Server: http://localhost:8080
echo 🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}
echo.

swift run App serve
