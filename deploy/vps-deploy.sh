#!/bin/bash

# =============================================================================
# 🚀 Bicrypto VPS Deployment Script
# =============================================================================
# Comprehensive deployment for production VPS
# Prerequisites: Ubuntu/Debian with sudo access
# =============================================================================

set -euo pipefail

# Color codes
readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

# Configuration
readonly DEPLOY_USER="tradezone"
readonly DEPLOY_HOME="/home/$DEPLOY_USER"
readonly APP_DIR="$DEPLOY_HOME/app"
readonly NODE_VERSION="20"
readonly APP_NAME="bicrypto"

# Functions
log_info() { echo -e "${BLUE}ℹ $1${NC}"; }
log_success() { echo -e "${GREEN}✓ $1${NC}"; }
log_warning() { echo -e "${YELLOW}⚠ $1${NC}"; }
log_error() { echo -e "${RED}✗ $1${NC}"; exit 1; }

print_header() {
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    log_error "This script must be run as root (use sudo)"
fi

# =============================================================================
# STEP 1: System Update and Base Dependencies
# =============================================================================

print_header "STEP 1: System Update & Base Dependencies"

log_info "Updating system packages..."
apt update && apt upgrade -y >/dev/null 2>&1 || log_error "Failed to update packages"

log_info "Installing base dependencies..."
apt install -y \
    curl wget git build-essential python3 python3-pip \
    ca-certificates gnupg lsb-release apt-transport-https \
    software-properties-common unzip jq >/dev/null 2>&1 || log_error "Failed to install dependencies"

log_success "System updated and base dependencies installed"

# =============================================================================
# STEP 2: Install Node.js and pnpm
# =============================================================================

print_header "STEP 2: Install Node.js & pnpm"

# Check if Node.js is already installed
if ! command -v node &> /dev/null || ! node --version | grep -q "v$NODE_VERSION"; then
    log_info "Installing Node.js v$NODE_VERSION..."
    
    # Add NodeSource repository
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash - >/dev/null 2>&1
    apt install -y nodejs >/dev/null 2>&1 || log_error "Failed to install Node.js"
fi

node_version=$(node --version)
log_success "Node.js installed: $node_version"

# Install pnpm globally
if ! command -v pnpm &> /dev/null; then
    log_info "Installing pnpm..."
    npm install -g pnpm@latest >/dev/null 2>&1 || log_error "Failed to install pnpm"
fi

pnpm_version=$(pnpm --version)
log_success "pnpm installed: v$pnpm_version"

# =============================================================================
# STEP 3: Install PM2 (Process Manager)
# =============================================================================

print_header "STEP 3: Install PM2"

log_info "Installing PM2..."
npm install -g pm2 >/dev/null 2>&1 || log_error "Failed to install PM2"

# Enable PM2 startup
log_info "Configuring PM2 startup..."
pm2 startup systemd -u root --hp /root >/dev/null 2>&1

log_success "PM2 installed and startup configured"

# =============================================================================
# STEP 4: Install MariaDB
# =============================================================================

print_header "STEP 4: Install MariaDB"

if ! command -v mysql &> /dev/null; then
    log_info "Installing MariaDB server..."
    apt install -y mariadb-server mariadb-client >/dev/null 2>&1 || log_error "Failed to install MariaDB"
    
    # Start and enable MariaDB
    systemctl enable mariadb >/dev/null 2>&1
    systemctl start mariadb >/dev/null 2>&1
    
    log_success "MariaDB installed and started"
else
    log_success "MariaDB already installed"
fi

# =============================================================================
# STEP 5: Install Apache 2 (Reverse Proxy)
# =============================================================================

print_header "STEP 5: Install Apache 2"

if ! command -v apache2 &> /dev/null; then
    log_info "Installing Apache 2..."
    apt install -y apache2 apache2-utils libapache2-mod-proxy-html libxml2-dev >/dev/null 2>&1 || log_error "Failed to install Apache"
    
    # Enable required modules
    a2enmod proxy >/dev/null 2>&1
    a2enmod proxy_http >/dev/null 2>&1
    a2enmod rewrite >/dev/null 2>&1
    a2enmod ssl >/dev/null 2>&1
    a2enmod headers >/dev/null 2>&1
    
    systemctl enable apache2 >/dev/null 2>&1
    systemctl start apache2 >/dev/null 2>&1
    
    log_success "Apache 2 installed"
else
    log_success "Apache 2 already installed"
fi

# =============================================================================
# STEP 6: Install Certbot (Let's Encrypt SSL)
# =============================================================================

print_header "STEP 6: Install Certbot (Let's Encrypt)"

if ! command -v certbot &> /dev/null; then
    log_info "Installing Certbot..."
    apt install -y certbot python3-certbot-apache >/dev/null 2>&1 || log_error "Failed to install Certbot"
    
    log_success "Certbot installed"
else
    log_success "Certbot already installed"
fi

# =============================================================================
# STEP 7: Create Deploy User
# =============================================================================

print_header "STEP 7: Create Deploy User"

if ! id "$DEPLOY_USER" &>/dev/null; then
    log_info "Creating deploy user: $DEPLOY_USER..."
    useradd -m -s /bin/bash "$DEPLOY_USER" || log_error "Failed to create user"
    
    # Add user to sudoers for specific commands
    echo "$DEPLOY_USER ALL=(ALL) NOPASSWD: /bin/systemctl, /usr/bin/npm, /usr/bin/pnpm, /bin/mkdir, /bin/chmod, /usr/bin/pm2" >> /etc/sudoers.d/$DEPLOY_USER
    
    log_success "Deploy user created: $DEPLOY_USER"
else
    log_success "Deploy user already exists: $DEPLOY_USER"
fi

# =============================================================================
# STEP 8: Create Application Directory
# =============================================================================

print_header "STEP 8: Setup Application Directory"

if [ ! -d "$APP_DIR" ]; then
    log_info "Creating application directory..."
    mkdir -p "$APP_DIR"
    chown "$DEPLOY_USER:$DEPLOY_USER" "$APP_DIR"
    chmod 755 "$APP_DIR"
    
    log_success "Application directory created: $APP_DIR"
else
    log_success "Application directory exists: $APP_DIR"
fi

# =============================================================================
# STEP 9: Display Configuration Guide
# =============================================================================

print_header "Deployment Setup Complete!"

cat << EOF

${CYAN}${BOLD}═══════════════════════════════════════════════════════════${NC}
${GREEN}✓ All system dependencies installed${NC}
${CYAN}═══════════════════════════════════════════════════════════${NC}

${YELLOW}Next Steps:${NC}

1. ${BOLD}Deploy Application Code${NC}
   Git clone your repository to: $APP_DIR
   
   $ cd $APP_DIR
   $ git clone <your-repo-url> .

2. ${BOLD}Configure Environment${NC}
   Create/update .env files:
   $ cp .env.example .env
   $ cp backend/.env.example backend/.env

3. ${BOLD}Setup Database${NC}
   Run database initialization:
   $ bash deploy/db-init.sh

4. ${BOLD}Install Dependencies${NC}
   $ pnpm install

5. ${BOLD}Build Application${NC}
   $ pnpm build:backend
   $ pnpm build:frontend

6. ${BOLD}Configure Apache${NC}
   $ sudo cp deploy/apache.conf /etc/apache2/sites-available/bicrypto.conf
   $ sudo a2dissite 000-default
   $ sudo a2ensite bicrypto
   $ sudo apache2ctl configtest
   $ sudo systemctl reload apache2

7. ${BOLD}Setup SSL Certificate${NC}
   $ sudo certbot --apache -d your-domain.com

8. ${BOLD}Start Application${NC}
   $ pm2 start production.config.js --env production
   $ pm2 save

${BLUE}System Info:${NC}
  - Node.js: $(node --version)
  - pnpm: $(pnpm --version)
  - PM2: $(pm2 --version)
  - Apache: $(apache2 -v 2>&1 | grep 'Apache' | awk '{print $3}')
  - MariaDB: $(mysql --version | awk '{print $5}')
  
${CYAN}═══════════════════════════════════════════════════════════${NC}

EOF

log_success "VPS deployment preparation complete!"
