# 🚀 Guide de déploiement - PingMe Server

Ce guide explique comment déployer PingMe Server en production sur différents environnements.

## 🏗 Prérequis de déploiement

- **Docker** et **Docker Compose**
- **PostgreSQL** (local ou cloud)
- **Reverse proxy** (Nginx, Traefik, etc.) - optionnel mais recommandé
- **SSL/TLS** certificats pour HTTPS
- **Domaine** configuré

## ☁️ Déploiement Cloud

### 1. DigitalOcean Droplet

**Création du Droplet :**
```bash
# Se connecter au droplet
ssh root@your-server-ip

# Mettre à jour le système
apt update && apt upgrade -y

# Installer Docker
curl -fsSL https://get.docker.com -o get-docker.sh
sh get-docker.sh

# Installer Docker Compose
curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
chmod +x /usr/local/bin/docker-compose
```

**Déploiement :**
```bash
# Cloner le projet
git clone <repository-url>
cd PingMeServer

# Configuration production
cp .env.example .env
nano .env  # Configurer les variables

# Démarrer les services
make deploy
```

### 2. AWS EC2

**Instance setup :**
```bash
# Amazon Linux 2
sudo yum update -y
sudo amazon-linux-extras install docker
sudo service docker start
sudo usermod -a -G docker ec2-user

# Docker Compose
sudo curl -L "https://github.com/docker/compose/releases/latest/download/docker-compose-$(uname -s)-$(uname -m)" -o /usr/local/bin/docker-compose
sudo chmod +x /usr/local/bin/docker-compose
```

### 3. Google Cloud Run

**Dockerfile optimisé pour Cloud Run :**
```dockerfile
FROM swift:5.9-focal as build
WORKDIR /build
COPY ./Package.* ./
RUN swift package resolve
COPY . .
RUN swift build -c release --static-swift-stdlib

FROM ubuntu:focal
RUN apt-get update && apt-get install -y ca-certificates libssl1.1 libpq5 && rm -rf /var/lib/apt/lists/*
WORKDIR /app
COPY --from=build /build/.build/release /app
EXPOSE $PORT
CMD ["./App", "serve", "--env", "production", "--hostname", "0.0.0.0", "--port", "$PORT"]
```

**Déploiement :**
```bash
# Build et push
gcloud builds submit --tag gcr.io/PROJECT-ID/pingme-server

# Deploy
gcloud run deploy --image gcr.io/PROJECT-ID/pingme-server --platform managed
```

## 🐳 Déploiement Docker

### Configuration production

**docker-compose.prod.yml :**
```yaml
version: '3.8'

services:
  app:
    build: .
    restart: unless-stopped
    environment:
      DATABASE_HOST: postgres
      DATABASE_PASSWORD: ${DATABASE_PASSWORD}
      JWT_SECRET: ${JWT_SECRET}
      LOG_LEVEL: info
    depends_on:
      - postgres
    networks:
      - app-network

  postgres:
    image: postgres:15
    restart: unless-stopped
    environment:
      POSTGRES_PASSWORD: ${DATABASE_PASSWORD}
    volumes:
      - postgres_data:/var/lib/postgresql/data
    networks:
      - app-network

  nginx:
    image: nginx:alpine
    restart: unless-stopped
    ports:
      - "80:80"
      - "443:443"
    volumes:
      - ./nginx.conf:/etc/nginx/nginx.conf
      - ./ssl:/etc/nginx/ssl
    depends_on:
      - app
    networks:
      - app-network

volumes:
  postgres_data:

networks:
  app-network:
    driver: bridge
```

### Configuration Nginx

**nginx.conf :**
```nginx
events {
    worker_connections 1024;
}

http {
    upstream app {
        server app:8080;
    }

    server {
        listen 80;
        server_name your-domain.com;
        return 301 https://$server_name$request_uri;
    }

    server {
        listen 443 ssl http2;
        server_name your-domain.com;

        ssl_certificate /etc/nginx/ssl/cert.pem;
        ssl_certificate_key /etc/nginx/ssl/key.pem;

        location / {
            proxy_pass http://app;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
        }

        location /chat/ {
            proxy_pass http://app;
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
}
```

## 🔒 Sécurité en production

### Variables d'environnement obligatoires

```bash
# .env.production
DATABASE_PASSWORD=secure-random-password-here
JWT_SECRET=very-long-random-secret-key-minimum-32-chars
LOG_LEVEL=warning
HOSTNAME=0.0.0.0
PORT=8080
```

### Checklist sécurité

- [ ] **Mots de passe forts** pour la base de données
- [ ] **JWT Secret** aléatoire et long (32+ caractères)
- [ ] **HTTPS** avec certificats SSL valides
- [ ] **Firewall** configuré (ports 22, 80, 443 uniquement)
- [ ] **Mise à jour** régulière des dépendances
- [ ] **Monitoring** et logs configurés
- [ ] **Sauvegarde** base de données automatisée
- [ ] **Rate limiting** sur l'API
- [ ] **CORS** configuré correctement

## 📊 Monitoring et logs

### Logs avec Docker

```bash
# Voir les logs en temps réel
docker-compose logs -f app

# Logs avec rotation
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d --log-opt max-size=10m --log-opt max-file=3
```

### Monitoring avec Prometheus (optionnel)

**docker-compose.monitoring.yml :**
```yaml
version: '3.8'

services:
  prometheus:
    image: prom/prometheus
    ports:
      - "9090:9090"
    volumes:
      - ./prometheus.yml:/etc/prometheus/prometheus.yml

  grafana:
    image: grafana/grafana
    ports:
      - "3000:3000"
    environment:
      - GF_SECURITY_ADMIN_PASSWORD=admin
```

## 🔄 Mise à jour en production

### Déploiement zero-downtime

```bash
#!/bin/bash
# deploy.sh

set -e

echo "🚀 Deploying PingMe Server..."

# Pull latest changes
git pull origin main

# Build new image
docker-compose build app

# Start new container alongside old one
docker-compose up -d --no-deps --scale app=2 app

# Health check
sleep 10
curl -f http://localhost:8080/ || exit 1

# Scale down old container
docker-compose up -d --no-deps --scale app=1 app

# Clean up unused images
docker image prune -f

echo "✅ Deployment complete!"
```

## 📦 Sauvegarde base de données

### Script de sauvegarde automatique

```bash
#!/bin/bash
# backup.sh

BACKUP_DIR="/backups"
DATE=$(date +%Y%m%d_%H%M%S)
FILENAME="pingme_backup_$DATE.sql"

# Create backup
docker-compose exec postgres pg_dump -U postgres pingme > "$BACKUP_DIR/$FILENAME"

# Compress
gzip "$BACKUP_DIR/$FILENAME"

# Keep only last 7 days
find $BACKUP_DIR -name "pingme_backup_*.sql.gz" -mtime +7 -delete

echo "Backup created: $FILENAME.gz"
```

### Restauration

```bash
# Restore database
docker-compose exec postgres psql -U postgres -c "DROP DATABASE IF EXISTS pingme;"
docker-compose exec postgres psql -U postgres -c "CREATE DATABASE pingme;"
gunzip -c backup_file.sql.gz | docker-compose exec -T postgres psql -U postgres pingme
```

## 🔧 Performance en production

### Optimisations Swift/Vapor

```swift
// configure.swift - Production optimizations
app.http.server.configuration.hostname = "0.0.0.0"
app.http.server.configuration.port = 8080

// Connection pooling
app.databases.use(.postgres(
    configuration: .init(
        hostname: Environment.get("DATABASE_HOST") ?? "localhost",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? 5432,
        username: Environment.get("DATABASE_USERNAME") ?? "postgres",
        password: Environment.get("DATABASE_PASSWORD") ?? "password",
        database: Environment.get("DATABASE_NAME") ?? "pingme",
        tls: .prefer(try .init(configuration: .clientDefault))
    ),
    maxConnectionsPerEventLoop: 4
), as: .psql)
```

### Optimisations PostgreSQL

```sql
-- postgresql.conf optimizations
shared_buffers = 256MB
effective_cache_size = 1GB
maintenance_work_mem = 64MB
checkpoint_completion_target = 0.9
wal_buffers = 16MB
default_statistics_target = 100
random_page_cost = 1.1
```

## 📈 Scaling

### Scaling horizontal

```yaml
# docker-compose.scale.yml
version: '3.8'

services:
  app:
    build: .
    deploy:
      replicas: 3
    
  nginx:
    image: nginx:alpine
    depends_on:
      - app
    ports:
      - "80:80"
```

### Load balancing avec HAProxy

```
# haproxy.cfg
global
    daemon

defaults
    mode http
    timeout connect 5000ms
    timeout client 50000ms
    timeout server 50000ms

frontend http_front
    bind *:80
    default_backend http_back

backend http_back
    balance roundrobin
    server app1 app1:8080 check
    server app2 app2:8080 check
    server app3 app3:8080 check
```

## 🆘 Dépannage production

### Commandes utiles

```bash
# Status des services
docker-compose ps

# Resource usage
docker stats

# Logs avec filtre
docker-compose logs app | grep ERROR

# Shell dans le container
docker-compose exec app bash

# Database shell
docker-compose exec postgres psql -U postgres -d pingme

# Network issues
docker network ls
docker network inspect pingme-server_default
```

### Monitoring des métriques

- **CPU/RAM** usage
- **Database** connections
- **API** response times
- **WebSocket** connections
- **Error** rates

---

**Bon déploiement ! 🚀**
