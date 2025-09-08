# PingMe Server Development Setup Script for PowerShell
# Usage: .\start-dev.ps1 [-Mode docker|swift]

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("swift", "docker", "auto")]
    [string]$Mode = "auto"
)

Write-Host "🚀 Starting PingMe Server Development Environment" -ForegroundColor Green

# Check if Docker is running
try {
    docker info | Out-Null
    Write-Host "✅ Docker is running" -ForegroundColor Green
}
catch {
    Write-Host "❌ Docker is not running. Please start Docker Desktop first." -ForegroundColor Red
    Write-Host "   Download Docker Desktop: https://www.docker.com/products/docker-desktop/" -ForegroundColor Yellow
    Read-Host "Press Enter to exit"
    exit 1
}

# Check if .env file exists
if (-not (Test-Path ".env")) {
    Write-Host "⚠️  .env file not found. Copying from .env.example" -ForegroundColor Yellow
    Copy-Item ".env.example" ".env"
}

# Determine development mode
if ($Mode -eq "auto") {
    try {
        swift --version | Out-Null
        $Mode = "swift"
        Write-Host "✅ Swift detected. Using Swift development mode." -ForegroundColor Green
    }
    catch {
        $Mode = "docker"
        Write-Host "❌ Swift not found. Using Docker-only development mode." -ForegroundColor Yellow
    }
}

Write-Host "📋 Development Mode: $Mode" -ForegroundColor Cyan

if ($Mode -eq "docker") {
    # Docker-only development
    Write-Host "🐳 Building Docker image..." -ForegroundColor Blue
    docker build -t pingme-server .
    
    Write-Host "🐘 Starting services..." -ForegroundColor Blue
    docker-compose up -d postgres
    
    Write-Host "⏳ Waiting for PostgreSQL..." -ForegroundColor Yellow
    Start-Sleep -Seconds 10
    
    Write-Host "📊 Running migrations..." -ForegroundColor Blue
    docker run --rm --network "pingme-server_default" -e DATABASE_HOST=postgres -e DATABASE_PASSWORD=password -e DATABASE_NAME=pingme -e DATABASE_USERNAME=postgres pingme-server migrate --yes
    
    Write-Host "🌟 Starting server with Docker..." -ForegroundColor Green
    docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d app
    
    Write-Host ""
    Write-Host "✅ Server started!" -ForegroundColor Green
    Write-Host "📚 API Documentation: http://localhost:8080/docs" -ForegroundColor Cyan
    Write-Host "💻 Server: http://localhost:8080" -ForegroundColor Cyan
    Write-Host "🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}" -ForegroundColor Cyan
    Write-Host "🧪 Test Client: Open test-client.html in your browser" -ForegroundColor Cyan
    Write-Host "📊 View logs: docker-compose logs -f app" -ForegroundColor Yellow
    Write-Host ""
    Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
    
    # Wait for user input to stop
    try {
        while ($true) {
            Start-Sleep -Seconds 1
        }
    }
    finally {
        Write-Host "🛑 Stopping services..." -ForegroundColor Yellow
        docker-compose down
    }
}
else {
    # Swift development mode
    Write-Host "🐘 Starting PostgreSQL..." -ForegroundColor Blue
    docker-compose up -d postgres
    
    Write-Host "⏳ Waiting for PostgreSQL to be ready..." -ForegroundColor Yellow
    do {
        Start-Sleep -Seconds 2
        $ready = docker-compose exec postgres pg_isready -U postgres 2>$null
    } while ($LASTEXITCODE -ne 0)
    
    Write-Host "✅ PostgreSQL is ready!" -ForegroundColor Green
    
    Write-Host "🔨 Building the project..." -ForegroundColor Blue
    swift build
    
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ Build failed!" -ForegroundColor Red
        exit 1
    }
    
    Write-Host "📊 Running database migrations..." -ForegroundColor Blue
    swift run App migrate --yes
    
    Write-Host ""
    Write-Host "🌟 Starting PingMe Server..." -ForegroundColor Green
    Write-Host "📚 API Documentation: http://localhost:8080/docs" -ForegroundColor Cyan
    Write-Host "💻 Server: http://localhost:8080" -ForegroundColor Cyan
    Write-Host "🔌 WebSocket: ws://localhost:8080/chat/{conversationId}?token={jwt}" -ForegroundColor Cyan
    Write-Host "🧪 Test Client: Open test-client.html in your browser" -ForegroundColor Cyan
    Write-Host ""
    
    swift run App serve
}
