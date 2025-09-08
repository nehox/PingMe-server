.PHONY: help build run test clean docker-up docker-down migrate dev

# Default target
help:
	@echo "🚀 PingMe Server - Available commands:"
	@echo ""
	@echo "  make build      - Build the project"
	@echo "  make run        - Run the server"
	@echo "  make test       - Run tests"
	@echo "  make dev        - Start development environment"
	@echo "  make migrate    - Run database migrations"
	@echo "  make clean      - Clean build artifacts"
	@echo "  make docker-up  - Start Docker services"
	@echo "  make docker-down - Stop Docker services"
	@echo "  make docker-build - Build Docker image"
	@echo "  make docker-run - Run with Docker"
	@echo ""

# Build the project
build:
	@echo "🔨 Building PingMe Server..."
	swift build

# Run the server
run: docker-up
	@echo "🌟 Starting PingMe Server..."
	swift run App serve

# Run tests
test:
	@echo "🧪 Running tests..."
	swift test

# Development environment
dev: docker-up
	@echo "🚀 Starting development environment..."
	@if [ ! -f .env ]; then cp .env.example .env; fi
	@echo "⏳ Waiting for PostgreSQL..."
	@sleep 5
	@echo "📊 Running migrations..."
	swift run App migrate --yes
	@echo "🌟 Starting server..."
	swift run App serve

# Run database migrations
migrate:
	@echo "📊 Running database migrations..."
	swift run App migrate --yes

# Clean build artifacts
clean:
	@echo "🧹 Cleaning build artifacts..."
	swift package clean
	rm -rf .build

# Docker commands
docker-up:
	@echo "🐳 Starting Docker services..."
	docker-compose up -d postgres redis

docker-down:
	@echo "🐳 Stopping Docker services..."
	docker-compose down

docker-build:
	@echo "🐳 Building Docker image..."
	docker build -t pingme-server .

docker-run: docker-build
	@echo "🐳 Running with Docker..."
	docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# Install dependencies (for development)
install:
	@echo "📦 Installing dependencies..."
	swift package resolve

# Format code (requires swift-format)
format:
	@echo "✨ Formatting code..."
	@if command -v swift-format >/dev/null 2>&1; then \
		find Sources Tests -name "*.swift" -exec swift-format -i {} \; ; \
		echo "✅ Code formatted"; \
	else \
		echo "⚠️  swift-format not installed. Install with: brew install swift-format"; \
	fi

# Lint code (requires SwiftLint)
lint:
	@echo "🔍 Linting code..."
	@if command -v swiftlint >/dev/null 2>&1; then \
		swiftlint ; \
	else \
		echo "⚠️  SwiftLint not installed. Install with: brew install swiftlint"; \
	fi

# Generate Xcode project
xcode:
	@echo "🏗️ Generating Xcode project..."
	swift package generate-xcodeproj

# Check for updates
update:
	@echo "🔄 Updating dependencies..."
	swift package update

# Production deployment
deploy: docker-build
	@echo "🚀 Deploying to production..."
	docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d --force-recreate

# Show logs
logs:
	@echo "📝 Showing application logs..."
	docker-compose logs -f app

# Database shell
db-shell:
	@echo "🗄️ Opening database shell..."
	docker-compose exec postgres psql -U postgres -d pingme

# Reset database (DANGER!)
db-reset:
	@echo "⚠️  Resetting database (this will delete all data)..."
	@read -p "Are you sure? [y/N] " -n 1 -r; \
	if [[ $$REPLY =~ ^[Yy]$$ ]]; then \
		docker-compose down -v; \
		docker-compose up -d postgres; \
		sleep 5; \
		swift run App migrate --yes; \
		echo "✅ Database reset complete"; \
	else \
		echo "❌ Database reset cancelled"; \
	fi
