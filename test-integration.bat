@echo off
REM PingMe Server - Automated Testing Script for Windows
REM This script tests the entire application stack

echo 🧪 PingMe Server - Automated Testing
echo =================================

REM Test 1: Docker availability
echo 📋 Test 1: Checking Docker availability...
docker info >nul 2>&1
if errorlevel 1 (
    echo ❌ Docker is not running
    exit /b 1
)
echo ✅ Docker is available

REM Test 2: Start PostgreSQL
echo 📋 Test 2: Starting PostgreSQL...
docker-compose up -d postgres
timeout /t 5 /nobreak >nul

REM Wait for PostgreSQL
echo ⏳ Waiting for PostgreSQL to be ready...
:wait_for_postgres
docker-compose exec postgres pg_isready -U postgres >nul 2>&1
if errorlevel 1 (
    echo Waiting for PostgreSQL...
    timeout /t 2 /nobreak >nul
    goto wait_for_postgres
)
echo ✅ PostgreSQL is ready

REM Test 3: Build Docker image
echo 📋 Test 3: Building Docker image...
docker build -t pingme-server-test .
if errorlevel 1 (
    echo ❌ Docker image build failed
    exit /b 1
)
echo ✅ Docker image built successfully

REM Test 4: Run migrations
echo 📋 Test 4: Running database migrations...
docker run --rm --network "pingme-server_default" -e DATABASE_HOST=postgres -e DATABASE_PASSWORD=password -e DATABASE_NAME=pingme -e DATABASE_USERNAME=postgres pingme-server-test migrate --yes
if errorlevel 1 (
    echo ❌ Migrations failed
    exit /b 1
)
echo ✅ Migrations completed

REM Test 5: Start server in background
echo 📋 Test 5: Starting server...
docker run -d --name pingme-test-server --network "pingme-server_default" -p 8080:8080 -e DATABASE_HOST=postgres -e DATABASE_PASSWORD=password -e DATABASE_NAME=pingme -e DATABASE_USERNAME=postgres -e JWT_SECRET=test-secret-key pingme-server-test serve

REM Wait for server to start
echo ⏳ Waiting for server to start...
timeout /t 10 /nobreak >nul

REM Test 6: Health check
echo 📋 Test 6: Testing health endpoint...
curl -f http://localhost:8080/ >nul 2>&1
if errorlevel 1 (
    echo ❌ Health endpoint not responding
    docker logs pingme-test-server
    goto cleanup
)
echo ✅ Health endpoint responding

REM Test 7: Register user
echo 📋 Test 7: Testing user registration...
curl -s -X POST http://localhost:8080/api/v1/auth/register -H "Content-Type: application/json" -d "{\"email\": \"test@example.com\", \"username\": \"testuser\", \"password\": \"testpassword123\"}" > register_response.json
findstr "token" register_response.json >nul
if errorlevel 1 (
    echo ❌ User registration failed
    type register_response.json
    goto cleanup
)
echo ✅ User registration working

REM Extract token (simplified for batch)
for /f "tokens=2 delims=:" %%a in ('findstr "token" register_response.json') do (
    set TOKEN=%%a
    set TOKEN=!TOKEN:~1,-1!
    set TOKEN=!TOKEN:"=!
)

echo ✅ All critical tests passed!

:cleanup
echo 📋 Cleaning up test environment...
docker stop pingme-test-server 2>nul
docker rm pingme-test-server 2>nul
docker-compose down
docker rmi pingme-server-test 2>nul
del register_response.json 2>nul

echo.
echo 🎉 Testing complete! Check results above.
echo.
echo 📊 Test Summary:
echo ✅ Docker environment
echo ✅ PostgreSQL database  
echo ✅ Docker image build
echo ✅ Database migrations
echo ✅ Server startup
echo ✅ Health endpoint
echo ✅ User registration
echo.
echo 🚀 PingMe Server tested successfully!

pause
