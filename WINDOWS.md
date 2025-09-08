# 🪟 Guide d'installation Windows - PingMe Server

Ce guide vous accompagne pour configurer l'environnement de développement PingMe Server sur Windows.

## 🛠 Prérequis

### 1. Docker Desktop (Obligatoire)

Docker Desktop est requis pour faire fonctionner PostgreSQL et potentiellement le serveur lui-même.

**Installation :**
1. Téléchargez Docker Desktop depuis : https://www.docker.com/products/docker-desktop/
2. Installez et démarrez Docker Desktop
3. Vérifiez l'installation :
```powershell
docker --version
docker-compose --version
```

### 2. Git (Obligatoire)

**Installation :**
1. Téléchargez Git depuis : https://git-scm.com/download/win
2. Installez avec les options par défaut
3. Vérifiez l'installation :
```powershell
git --version
```

### 3. Swift (Optionnel)

Vous avez plusieurs options pour développer avec Swift sur Windows :

#### Option A : WSL2 + Swift (Recommandé)

**Avantages :** Environnement Linux complet, meilleur support Swift
**Inconvénients :** Nécessite plus d'espace disque

1. **Installer WSL2 :**
```powershell
# En tant qu'administrateur
wsl --install Ubuntu-20.04
```

2. **Redémarrer** votre PC

3. **Dans WSL2, installer Swift :**
```bash
# Mise à jour des paquets
sudo apt update && sudo apt upgrade -y

# Installation des dépendances
sudo apt install -y build-essential curl

# Téléchargement et installation de Swift
wget https://download.swift.org/swift-5.9-release/ubuntu2004/swift-5.9-RELEASE/swift-5.9-RELEASE-ubuntu20.04.tar.gz
tar xzf swift-5.9-RELEASE-ubuntu20.04.tar.gz
sudo mv swift-5.9-RELEASE-ubuntu20.04 /opt/swift
echo 'export PATH="/opt/swift/usr/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

# Vérification
swift --version
```

#### Option B : Swift Windows (Expérimental)

**Avantages :** Développement natif Windows
**Inconvénients :** Support expérimental, potentiels problèmes

1. Téléchargez Swift pour Windows : https://swift.org/download/
2. Suivez les instructions d'installation
3. Ajoutez Swift au PATH Windows

#### Option C : Docker uniquement (Plus simple)

**Avantages :** Pas besoin d'installer Swift, environnement isolé
**Inconvénients :** Développement plus lent, debugging limité

Utilisez uniquement Docker pour compiler et exécuter le projet.

## 🚀 Démarrage rapide

### 1. Cloner le projet

```powershell
git clone <repository-url>
cd PingMeServer
```

### 2. Démarrage automatique

Le projet inclut des scripts de démarrage automatique qui détectent votre environnement :

**PowerShell (Recommandé) :**
```powershell
.\start-dev.ps1
```

**Batch :**
```cmd
.\start-dev.bat
```

Ces scripts vont :
- ✅ Vérifier que Docker est démarré
- 📋 Détecter si Swift est disponible
- 🐘 Démarrer PostgreSQL
- 🔨 Compiler le projet (Swift ou Docker)
- 📊 Exécuter les migrations
- 🌟 Démarrer le serveur

### 3. Développement manuel

Si vous préférez contrôler chaque étape :

#### Avec Swift installé :

```powershell
# 1. Copier la configuration
Copy-Item .env.example .env

# 2. Démarrer PostgreSQL
docker-compose up -d postgres

# 3. Compiler
swift build

# 4. Exécuter les migrations
swift run App migrate --yes

# 5. Démarrer le serveur
swift run App serve
```

#### Avec Docker uniquement :

```powershell
# 1. Copier la configuration
Copy-Item .env.example .env

# 2. Construire l'image
docker build -t pingme-server .

# 3. Démarrer tous les services
docker-compose -f docker-compose.yml -f docker-compose.prod.yml up -d

# 4. Exécuter les migrations
docker run --rm --network pingme-server_default -e DATABASE_HOST=postgres -e DATABASE_PASSWORD=password -e DATABASE_NAME=pingme -e DATABASE_USERNAME=postgres pingme-server migrate --yes
```

## 🧪 Test de l'installation

Une fois le serveur démarré, testez l'installation :

1. **API Health Check :**
   Ouvrez http://localhost:8080 dans votre navigateur

2. **Documentation Swagger :**
   Ouvrez http://localhost:8080/docs

3. **Client de test :**
   Ouvrez `test-client.html` dans votre navigateur

## 🔧 Développement avec Visual Studio Code

### Extensions recommandées :

```json
{
  "recommendations": [
    "sswg.swift-lang",
    "ms-vscode-remote.remote-wsl",
    "ms-azuretools.vscode-docker",
    "ms-vscode.powershell"
  ]
}
```

### Configuration pour WSL2 :

1. Installer l'extension "Remote - WSL"
2. Ouvrir le projet dans WSL2 :
```powershell
# Depuis Windows
wsl
cd /mnt/c/Users/julie/project/PingMeServer
code .
```

### Configuration pour développement Docker :

1. Installer l'extension "Docker"
2. Utiliser les tâches VS Code définies dans `.vscode/tasks.json`

## 🐛 Dépannage

### Docker Desktop ne démarre pas

**Symptômes :** Erreur "Docker is not running"

**Solutions :**
1. Vérifiez que la virtualisation est activée dans le BIOS
2. Activez Hyper-V dans les fonctionnalités Windows
3. Redémarrez Docker Desktop
4. Redémarrez votre PC

### Swift non reconnu dans WSL2

**Symptômes :** `swift: command not found`

**Solutions :**
```bash
# Vérifier le PATH
echo $PATH

# Recharger le profil
source ~/.bashrc

# Réinstaller Swift si nécessaire
sudo rm -rf /opt/swift
# Puis refaire l'installation
```

### Port 8080 déjà utilisé

**Symptômes :** Erreur de bind sur le port 8080

**Solutions :**
```powershell
# Trouver le processus utilisant le port
netstat -ano | findstr :8080

# Arrêter le processus (remplacer PID par l'ID trouvé)
taskkill /PID <PID> /F

# Ou changer le port dans .env
# PORT=8081
```

### Base de données non accessible

**Symptômes :** Erreur de connexion PostgreSQL

**Solutions :**
```powershell
# Vérifier que PostgreSQL est démarré
docker-compose ps

# Redémarrer PostgreSQL
docker-compose restart postgres

# Vérifier les logs
docker-compose logs postgres
```

## 📚 Ressources supplémentaires

- **Documentation Vapor :** https://docs.vapor.codes/
- **Swift sur Windows :** https://swift.org/getting-started/#on-windows
- **Docker Documentation :** https://docs.docker.com/
- **WSL2 Guide :** https://docs.microsoft.com/en-us/windows/wsl/

## 💡 Conseils de développement

1. **Utilisez WSL2** pour une meilleure compatibilité avec l'écosystème Swift/Linux
2. **Activez les notifications** Docker Desktop pour surveiller l'état des conteneurs
3. **Utilisez PowerShell** plutôt que CMD pour de meilleures fonctionnalités
4. **Configurez Git** avec des fins de ligne appropriées :
```powershell
git config --global core.autocrlf true
```

## 🆘 Support

Si vous rencontrez des problèmes :

1. Vérifiez d'abord la section **Dépannage** ci-dessus
2. Consultez les **logs** avec `docker-compose logs`
3. Ouvrez une **issue** sur GitHub avec :
   - Version de Windows
   - Version de Docker Desktop
   - Logs d'erreur complets
   - Étapes pour reproduire le problème

---

Bon développement avec PingMe Server sur Windows ! 🚀
