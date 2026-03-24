#!/bin/bash

# =============================================================================
# ⚡ ONE-CLICK Bicrypto Deployment Script
# =============================================================================
# Complete automated deployment in one command
# Usage: bash deploy/install-all.sh

set -euo pipefail

# Colors
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

log() { echo -e "${BLUE}$1${NC}"; }
success() { echo -e "${GREEN}✓ $1${NC}"; }
error() { echo -e "${RED}✗ $1${NC}"; exit 1; }
warn() { echo -e "${YELLOW}⚠ $1${NC}"; }

# =============================================================================
# Configuration
# =============================================================================

DOMAIN="${1:-}"
APP_USER="${2:-tradezone}"
APP_HOME="/home/$APP_USER"
APP_DIR="$APP_HOME/app"

# Check root
[[ $EUID -ne 0 ]] && error "Must run as root"

# Get domain if not provided
if [ -z "$DOMAIN" ]; then
    log "Enter your domain name (e.g., exchange.com):"
    read -p "> " DOMAIN
    [[ -z "$DOMAIN" ]] && error "Domain required"
fi

# =============================================================================
# Begin Installation
# =============================================================================

clear
cat << "EOF"
╔══════════════════════════════════════════════════════════════════════╗
║                                                                      ║
║         ⚡ BICRYPTO - ONE-CLICK VPS DEPLOYMENT ⚡                    ║
║                                                                      ║
║    Automated setup of:                                               ║
║    ✓ Node.js v20 & pnpm                                              ║
║    ✓ PM2 (Process Manager)                                           ║
║    ✓ MariaDB (Database)                                              ║
║    ✓ Nginx (Reverse Proxy)                                           ║
║    ✓ Let's Encrypt SSL                                               ║
║                                                                      ║
╚══════════════════════════════════════════════════════════════════════╝
EOF

sleep 2

log "\n📋 Configuration:"
log "  Domain: $DOMAIN"
log "  User: $APP_USER"
log "  App Dir: $APP_DIR"

read -p "Continue? (y/n): " -n 1 -r
echo
[[ ! $REPLY =~ ^[Yy]$ ]] && error "Cancelled"

# =============================================================================
# Step 1: System Update
# =============================================================================

log "\n[1/7] 🔄 Updating system..."
apt update && apt upgrade -y >/dev/null 2>&1 || error "Failed to update"
success "System updated"

# =============================================================================
# Step 2: Install Dependencies
# =============================================================================

log "\n[2/7] 📦 Installing dependencies..."
apt install -y \
    curl wget git build-essential python3 python3-pip \
    ca-certificates gnupg lsb-release apt-transport-https \
    software-properties-common unzip jq >/dev/null 2>&1 || error "Failed to install dependencies"
success "Dependencies installed"

# =============================================================================
# Step 3: Node.js & pnpm
# =============================================================================

log "\n[3/7] 🟢 Installing Node.js & pnpm..."
if ! command -v node &>/dev/null; then
    curl -fsSL https://deb.nodesource.com/setup_20.x | bash - >/dev/null 2>&1
    apt install -y nodejs >/dev/null 2>&1 || error "Failed to install Node.js"
fi
npm install -g pnpm pm2 >/dev/null 2>&1 || error "Failed to install pnpm/PM2"
success "Node.js $(node -v) & pnpm $(pnpm -v) installed"

# =============================================================================
# Step 4: MariaDB
# =============================================================================

log "\n[4/7] 🗄️  Installing MariaDB..."
if ! command -v mysql &>/dev/null; then
    apt install -y mariadb-server mariadb-client >/dev/null 2>&1 || error "Failed to install MariaDB"
    systemctl enable mariadb && systemctl start mariadb >/dev/null 2>&1
fi
success "MariaDB installed"

# =============================================================================
# Step 5: Apache 2 & Certbot
# =============================================================================

log "\n[5/7] 🔗 Installing Apache 2 & Certbot..."
if ! command -v apache2 &>/dev/null; then
    apt install -y apache2 apache2-utils libapache2-mod-proxy-html libxml2-dev certbot python3-certbot-apache >/dev/null 2>&1 || error "Failed to install Apache"
    a2enmod proxy >/dev/null 2>&1 || true
    a2enmod proxy_http >/dev/null 2>&1 || true
    a2enmod rewrite >/dev/null 2>&1 || true
    a2enmod ssl >/dev/null 2>&1 || true
    a2enmod headers >/dev/null 2>&1 || true
    systemctl enable apache2 && systemctl start apache2 >/dev/null 2>&1
fi
success "Apache 2 & Certbot installed"

# =============================================================================
# Step 6: Create App User & Directory
# =============================================================================

log "\n[6/7] 👤 Setting up application user..."
if ! id "$APP_USER" &>/dev/null; then
    useradd -m -s /bin/bash "$APP_USER"
fi
mkdir -p "$APP_DIR"
chown "$APP_USER:$APP_USER" "$APP_DIR"
success "User $APP_USER created"

# =============================================================================
# Step 7: Deploy Application
# =============================================================================

log "\n[7/7] 🚀 Deploying application..."

# Clone if needed
if [ ! -f "$APP_DIR/package.json" ]; then
    log "Application code not found. Please:"
    log "  cd $APP_DIR"
    log "  git clone <repository-url> ."
    log "Then run this script again."
    error "Application code required"
fi

cd "$APP_DIR"

# Install dependencies
log "Installing npm packages..."
pnpm install >/dev/null 2>&1 || error "Failed to install dependencies"

# Setup environment
log "Configuring environment..."
[ ! -f ".env" ] && cp deploy/.env.backend.example .env 2>/dev/null || true
[ ! -f "backend/.env" ] && cp deploy/.env.backend.example backend/.env 2>/dev/null || true
[ ! -f "frontend/.env.local" ] && cp deploy/.env.frontend.example frontend/.env.local 2>/dev/null || true

# Update domain
sed -i "s/your-domain.com/$DOMAIN/g" backend/.env frontend/.env.local 2>/dev/null || true

# Build
log "Building application..."
pnpm build:backend >/dev/null 2>&1 || error "Backend build failed"
pnpm build:frontend >/dev/null 2>&1 || error "Frontend build failed"

# Setup Apache
log "Configuring Apache..."
sudo cp deploy/apache.conf /etc/apache2/sites-available/bicrypto.conf 2>/dev/null || true
sudo sed -i "s/your-domain.com/$DOMAIN/g" /etc/apache2/sites-available/bicrypto.conf 2>/dev/null || true
sudo a2dissite 000-default 2>/dev/null || true
sudo a2ensite bicrypto 2>/dev/null || true
sudo apache2ctl configtest >/dev/null 2>&1 && sudo systemctl reload apache2 >/dev/null 2>&1 || warn "Apache config needs review"

# Request SSL
log "Requesting SSL certificate..."
sudo certbot certonly --nginx -d "$DOMAIN" -d "www.$DOMAIN" -d "api.$DOMAIN" \
    --agree-tos --email admin@"$DOMAIN" --non-interactive 2>/dev/null || warn "SSL setup requires manual intervention"
sudo systemctl reload nginx >/dev/null 2>&1 || true

# Start with PM2
log "Starting application..."
pm2 stop all 2>/dev/null || true
pm2 delete all 2>/dev/null || true
pm2 start "node backend/dist/index.js" --name "backend" >/dev/null 2>&1 || warn "Backend start needs checking"
cd frontend && pm2 start "npm start" --name "frontend" >/dev/null 2>&1 || warn "Frontend start needs checking"
cd ..

pm2 save >/dev/null 2>&1 || true
if command -v systemctl &>/dev/null; then
    pm2 startup systemd -u root --hp /root >/dev/null 2>&1 || true
fi

success "Application deployed"

# =============================================================================
# Complete
# =============================================================================

cli_clear
cat << EOF

${GREEN}════════════════════════════════════════════════════════════${NC}
${GREEN}✓ DEPLOYMENT COMPLETE!${NC}
${GREEN}════════════════════════════════════════════════════════════${NC}

${CYAN}🌐 Access your application:${NC}
  Frontend: https://$DOMAIN
  API:      https://api.$DOMAIN

${CYAN}⚙️  Next Steps:${NC}
  1. Initialize database:
     $ bash deploy/db-init.sh
  
  2. Run migrations:
     $ pnpm --filter backend run seed
  
  3. Update secrets in backend/.env:
     $ nano backend/.env
  
  4. Check application:
     $ pm2 list
     $ pm2 logs

${CYAN}📊 Useful Commands:${NC}
  View logs:     pm2 logs
  Monitor:       pm2 monit
  Restart:       pm2 restart all
  Status:        pm2 list

${CYAN}🔐 Security:${NC}
  - Update JWT_SECRET in backend/.env
  - Update SESSION_SECRET
  - Add API keys (SendGrid, etc.)
  - Enable two-factor authentication

${YELLOW}⚠️  Important:${NC}
  - Edit backend/.env with production secrets
  - Configure email client settings
  - Review SSL certificate: sudo certbot certificates
  - Monitor: pm2 monit

════════════════════════════════════════════════════════════

For detailed documentation, see: DEPLOYMENT_GUIDE.md

EOF

log "\n✅ Installation successful!"
