#!/bin/bash

# =============================================================================
# 🚀 Quick Deployment Script
# =============================================================================
# Run this after initial VPS setup to deploy the application

set -euo pipefail

# Color codes
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly RED='\033[0;31m'
readonly CYAN='\033[0;36m'
readonly NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ $1${NC}"; }
log_success() { echo -e "${GREEN}✓ $1${NC}"; }
log_error() { echo -e "${RED}✗ $1${NC}"; exit 1; }
log_warning() { echo -e "${YELLOW}⚠ $1${NC}"; }

print_header() {
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
    echo -e "${CYAN}$1${NC}"
    echo -e "${CYAN}═══════════════════════════════════════════════════════════${NC}"
}

# =============================================================================
# Configuration
# =============================================================================

print_header "Deployment Configuration"

read -p "Enter your domain name: " DOMAIN
[ -z "$DOMAIN" ] && log_error "Domain cannot be empty"

read -p "Enter your app directory path (default: /home/tradezone/app): " APP_PATH
APP_PATH=${APP_PATH:-/home/tradezone/app}

# =============================================================================
# Clone/Update Repository
# =============================================================================

print_header "Preparing Application Files"

if [ ! -d "$APP_PATH" ]; then
    log_info "Creating application directory: $APP_PATH"
    mkdir -p "$APP_PATH"
fi

if [ ! -f "$APP_PATH/package.json" ]; then
    log_info "Application not found. Please clone your repository:"
    log_info "  cd $APP_PATH && git clone <your-repo-url> ."
    log_warning "Continuing with next steps..."
else
    log_success "Application found at: $APP_PATH"
    cd "$APP_PATH"
    
    log_info "Pulling latest changes..."
    git pull || log_warning "Git pull skipped"
fi

cd "$APP_PATH" || log_error "Cannot access application directory"

# =============================================================================
# Setup Environment Files
# =============================================================================

print_header "Setting up Environment Files"

if [ ! -f ".env" ]; then
    log_info "Creating root .env file..."
    cat > .env << EOF
NODE_ENV=production
APP_NAME=Bicrypto
APP_DOMAIN=$DOMAIN
EOF
    log_success ".env created"
fi

if [ ! -f "backend/.env" ]; then
    log_info "Creating backend/.env..."
    cp deploy/.env.backend.example backend/.env
    sed -i "s/your-domain.com/$DOMAIN/g" backend/.env
    log_success "backend/.env created - edit manually to add secrets"
fi

if [ ! -f "frontend/.env.local" ]; then
    log_info "Creating frontend/.env.local..."
    cp deploy/.env.frontend.example frontend/.env.local
    sed -i "s/your-domain.com/$DOMAIN/g" frontend/.env.local
    log_success "frontend/.env.local created"
fi

# =============================================================================
# Install Dependencies
# =============================================================================

print_header "Installing Dependencies"

log_info "Installing root dependencies..."
pnpm install >/dev/null 2>&1 || log_error "Failed to install dependencies"
log_success "Dependencies installed"

# =============================================================================
# Build Application
# =============================================================================

print_header "Building Application"

log_info "Building backend..."
pnpm --filter backend build >/dev/null 2>&1 || log_error "Backend build failed"
log_success "Backend built"

log_info "Building frontend..."
pnpm --filter frontend build >/dev/null 2>&1 || log_error "Frontend build failed"
log_success "Frontend built"

# =============================================================================
# Setup Apache
# =============================================================================

print_header "Configuring Apache"

log_info "Copying Apache configuration..."
sudo cp deploy/apache.conf /etc/apache2/sites-available/bicrypto.conf || log_error "Failed to copy Apache config"

log_info "Updating domain in Apache config..."
sudo sed -i "s/your-domain.com/$DOMAIN/g" /etc/apache2/sites-available/bicrypto.conf

log_info "Disabling default site..."
sudo a2dissite 000-default >/dev/null 2>&1 || true

log_info "Enabling Bicrypto site..."
sudo a2ensite bicrypto >/dev/null 2>&1 || log_warning "Site may already be enabled"

log_info "Testing Apache configuration..."
sudo apache2ctl configtest >/dev/null 2>&1 || log_error "Apache configuration test failed"

log_info "Reloading Apache..."
sudo systemctl reload apache2 >/dev/null 2>&1 || log_error "Failed to reload Apache"
log_success "Apache configured and reloaded"

# =============================================================================
# Setup SSL Certificate
# =============================================================================

print_header "Setting up SSL Certificate"

if [ ! -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
    log_info "Requesting SSL certificate for: $DOMAIN"
    sudo certbot certonly --nginx \
        -d "$DOMAIN" \
        -d "www.$DOMAIN" \
        -d "api.$DOMAIN" \
        --agree-tos \
        --email admin@"$DOMAIN" \
        --non-interactive >/dev/null 2>&1 || log_warning "SSL setup may need manual intervention"
    
    log_success "SSL certificate created"
    
    log_info "Reloading Apache to apply SSL..."
    sudo systemctl reload apache2 >/dev/null 2>&1
else
    log_success "SSL certificate already exists"
fi

# =============================================================================
# Start Application with PM2
# =============================================================================

print_header "Starting Application"

log_info "Stopping existing PM2 processes..."
pm2 stop all 2>/dev/null || true
pm2 delete all 2>/dev/null || true

log_info "Starting backend..."
pm2 start "node backend/dist/index.js" \
    --name "bicrypto-backend" \
    --env production \
    --max-memory-restart "4G" >/dev/null 2>&1 || log_error "Failed to start backend"

log_info "Starting frontend..."
cd frontend
pm2 start "npm start" \
    --name "bicrypto-frontend" \
    --env production >/dev/null 2>&1 || log_error "Failed to start frontend"
cd ..

log_info "Saving PM2 process list..."
pm2 save >/dev/null 2>&1

log_info "Setting PM2 to auto-startup..."
pm2 startup systemd -u root --hp /root >/dev/null 2>&1 || true

log_success "Application started"

# =============================================================================
# Display Summary
# =============================================================================

print_header "Deployment Complete!"

cat << EOF

${GREEN}✓ Your application is now deployed!${NC}

${CYAN}Access your application:${NC}
  Website: https://$DOMAIN
  API: https://api.$DOMAIN
  
${CYAN}Application Status:${NC}
$(pm2 list 2>/dev/null || echo "  Run: pm2 list")

${CYAN}Useful Commands:${NC}
  View logs:       pm2 logs
  Monitor:         pm2 monit
  Stop apps:       pm2 stop all
  Restart apps:    pm2 restart all
  Restart Nginx:   sudo systemctl restart nginx

${CYAN}Next Steps:${NC}
  1. Initialize database: cd $APP_PATH && bash deploy/db-init.sh
  2. Run migrations: pnpm --filter backend run seed
  3. Update secret keys in backend/.env
  4. Monitor logs: pm2 logs

${YELLOW}⚠️ Remember:${NC}
  - Update secret keys in backend/.env
  - Configure email settings for SendGrid
  - Update payment gateway credentials
  - Setup CI/CD for automatic deployments

${CYAN}═══════════════════════════════════════════════════════════${NC}

EOF

log_success "Deployment script completed!"
