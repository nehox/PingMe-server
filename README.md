# PingMe Server

Un serveur de chat en temps réel développé avec Vapor (Swift) et PostgreSQL, offrant une API REST et des WebSockets pour une communication instantanée.

## 🚀 Fonctionnalités

- **Authentification JWT** : Inscription et connexion sécurisées
- **API REST complète** : Gestion des utilisateurs, conversations et messages
- **WebSockets en temps réel** : Messages instantanés
- **Base de données PostgreSQL** : Stockage persistant avec Fluent ORM
- **Documentation OpenAPI/Swagger** : API documentée automatiquement
- **Architecture modulaire** : Code organisé et extensible
- **Sécurité** : CORS, validation des données, middleware d'authentification

## 📋 Prérequis

- **Swift 5.9+**
- **Docker et Docker Compose**
- **PostgreSQL** (via Docker ou installation locale)

## 🛠 Installation et Démarrage

### 1. Cloner le projet

```bash
git clone <repository-url>
cd PingMeServer
```

### 2. Configuration de l'environnement

```bash
cp .env.example .env
```

Modifiez les variables d'environnement dans `.env` selon vos besoins.

### 3. Démarrer PostgreSQL avec Docker

```bash
docker-compose up -d postgres
```

### 4. Installer les dépendances et compiler

```bash
swift package resolve
swift build
```

### 5. Exécuter les migrations

```bash
swift run App migrate --yes
```

### 6. Démarrer le serveur

```bash
swift run App serve
```

Le serveur sera accessible sur `http://localhost:8080`

## 🐳 Démarrage avec Docker

### Option 1 : Services uniquement (recommandé pour le développement)

```bash
# Démarrer PostgreSQL et Redis
docker-compose up -d

# Compiler et lancer le serveur localement
swift run App serve
```

### Option 2 : Tout avec Docker

```bash
# Construire l'image
docker build -t pingme-server .

# Démarrer tous les services
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

## 📚 Documentation API

Une fois le serveur démarré, la documentation Swagger est disponible à :
- **Swagger UI** : http://localhost:8080/docs
- **OpenAPI Spec** : http://localhost:8080/openapi.json

## 🔌 Endpoints API

### Authentification
- `POST /api/v1/auth/register` - Inscription
- `POST /api/v1/auth/login` - Connexion

### Utilisateurs
- `GET /api/v1/users/me` - Profil utilisateur
- `GET /api/v1/users` - Liste des utilisateurs

### Conversations
- `GET /api/v1/conversations` - Conversations de l'utilisateur
- `POST /api/v1/conversations` - Créer une conversation
- `GET /api/v1/conversations/{id}/messages` - Messages d'une conversation
- `POST /api/v1/conversations/{id}/messages` - Envoyer un message

### WebSockets
- `ws://localhost:8080/chat/{conversationId}?token={jwt}` - Connexion temps réel

## 💡 Exemples d'utilisation

### 1. Inscription

```bash
curl -X POST http://localhost:8080/api/v1/auth/register \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "username": "johndoe",
    "password": "securepassword"
  }'
```

### 2. Connexion

```bash
curl -X POST http://localhost:8080/api/v1/auth/login \
  -H "Content-Type: application/json" \
  -d '{
    "email": "user@example.com",
    "password": "securepassword"
  }'
```

### 3. Créer une conversation

```bash
curl -X POST http://localhost:8080/api/v1/conversations \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{
    "participantIds": ["user-uuid-1", "user-uuid-2"],
    "title": "Conversation de test"
  }'
```

### 4. Envoyer un message

```bash
curl -X POST http://localhost:8080/api/v1/conversations/{conversation-id}/messages \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_JWT_TOKEN" \
  -d '{
    "content": "Bonjour tout le monde!"
  }'
```

### 5. WebSocket (JavaScript)

```javascript
const token = "YOUR_JWT_TOKEN";
const conversationId = "conversation-uuid";
const ws = new WebSocket(`ws://localhost:8080/chat/${conversationId}?token=${token}`);

ws.onmessage = (event) => {
  const message = JSON.parse(event.data);
  console.log('Nouveau message:', message);
};

ws.onopen = () => {
  console.log('Connecté au chat');
};
```

## 🏗 Architecture

```
Sources/App/
├── Controllers/           # Contrôleurs API
│   ├── AuthController.swift
│   ├── UserController.swift
│   ├── ConversationController.swift
│   └── WebSocketController.swift
├── Models/               # Modèles de données
│   ├── User.swift
│   ├── Conversation.swift
│   ├── Message.swift
│   └── ConversationParticipant.swift
├── Migrations/           # Migrations de base de données
│   ├── CreateUser.swift
│   ├── CreateConversation.swift
│   ├── CreateMessage.swift
│   └── CreateConversationParticipant.swift
├── Services/             # Services métier
│   └── WebSocketService.swift
├── configure.swift       # Configuration de l'application
├── routes.swift         # Définition des routes
└── main.swift           # Point d'entrée
```

## 🔒 Sécurité

- **JWT Authentication** : Tokens sécurisés avec expiration
- **Password Hashing** : Bcrypt pour le hashage des mots de passe
- **CORS** : Configuration Cross-Origin Resource Sharing
- **Validation** : Validation des données d'entrée
- **SQL Injection Protection** : Protection via Fluent ORM

## 🧪 Tests

```bash
swift test
```

## 📦 Variables d'environnement

| Variable | Description | Défaut |
|----------|-------------|--------|
| `DATABASE_HOST` | Hôte PostgreSQL | `localhost` |
| `DATABASE_PORT` | Port PostgreSQL | `5432` |
| `DATABASE_USERNAME` | Utilisateur PostgreSQL | `postgres` |
| `DATABASE_PASSWORD` | Mot de passe PostgreSQL | `password` |
| `DATABASE_NAME` | Nom de la base de données | `pingme` |
| `JWT_SECRET` | Clé secrète JWT | `secret-key` |
| `PORT` | Port du serveur | `8080` |
| `LOG_LEVEL` | Niveau de log | `info` |

## 🚀 Déploiement

### Production avec Docker

1. Construire l'image :
```bash
docker build -t pingme-server .
```

2. Démarrer avec docker-compose :
```bash
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d
```

### Variables d'environnement de production

Assurez-vous de modifier ces variables pour la production :
- `JWT_SECRET` : Utilisez une clé forte et aléatoire
- `DATABASE_PASSWORD` : Mot de passe sécurisé
- `LOG_LEVEL` : `warning` ou `error` pour la production

## 🤝 Contribution

1. Fork le projet
2. Créez une branche feature (`git checkout -b feature/amazing-feature`)
3. Committez vos changements (`git commit -m 'feat: add amazing feature'`)
4. Push sur la branche (`git push origin feature/amazing-feature`)
5. Ouvrez une Pull Request

## 📄 Licence

Ce projet est sous licence MIT. Voir le fichier `LICENSE` pour plus de détails.

## ✨ Fonctionnalités futures

- [ ] Pièces jointes dans les messages
- [ ] Conversations de groupe avec rôles
- [ ] Notifications push
- [ ] Recherche dans les messages
- [ ] Messages temporaires
- [ ] Statut en ligne/hors ligne
- [ ] Typing indicators
- [ ] Messages vocaux
- [ ] Chiffrement end-to-end

## 📞 Support

Pour toute question ou problème, n'hésitez pas à ouvrir une issue sur GitHub.

---

Développé avec ❤️ en Swift et Vapor
