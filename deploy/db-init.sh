#!/bin/bash

# =============================================================================
# 🗄️ Database Initialization Script
# =============================================================================

set -euo pipefail

# Color codes
readonly GREEN='\033[0;32m'
readonly YELLOW='\033[1;33m'
readonly BLUE='\033[0;34m'
readonly RED='\033[0;31m'
readonly NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ $1${NC}"; }
log_success() { echo -e "${GREEN}✓ $1${NC}"; }
log_error() { echo -e "${RED}✗ $1${NC}"; exit 1; }

print_header() {
    echo -e "${BLUE}════════════════════════════════════════${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}════════════════════════════════════════${NC}"
}

# =============================================================================
# Configuration
# =============================================================================

print_header "Database Configuration"

# Get database details from user
read -p "Database Name (default: bicrypto): " DB_NAME
DB_NAME=${DB_NAME:-bicrypto}

read -p "Database User (default: bicrypto_user): " DB_USER
DB_USER=${DB_USER:-bicrypto_user}

read -sp "Database Password: " DB_PASSWORD
echo
[ -z "$DB_PASSWORD" ] && log_error "Password cannot be empty"

# =============================================================================
# Create Database and User
# =============================================================================

print_header "Creating Database and User"

log_info "Connecting to MariaDB..."

# Create database and user using heredoc
mysql -u root -p"" 2>/dev/null <<EOF || log_error "Failed to execute SQL commands"
-- Drop existing database if needed (be careful!)
-- DROP DATABASE IF EXISTS \`$DB_NAME\`;

-- Create database
CREATE DATABASE IF NOT EXISTS \`$DB_NAME\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

-- Create user
CREATE USER IF NOT EXISTS '$DB_USER'@'localhost' IDENTIFIED BY '$DB_PASSWORD';
CREATE USER IF NOT EXISTS '$DB_USER'@'%' IDENTIFIED BY '$DB_PASSWORD';

-- Grant privileges
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'localhost' WITH GRANT OPTION;
GRANT ALL PRIVILEGES ON \`$DB_NAME\`.* TO '$DB_USER'@'%' WITH GRANT OPTION;

-- Flush privileges
FLUSH PRIVILEGES;

EOF

log_success "Database '$DB_NAME' created"
log_success "User '$DB_USER' created with all privileges"

# =============================================================================
# Create .env template with database credentials
# =============================================================================

print_header "Creating Environment File"

if [ -f ".env" ]; then
    log_info "Existing .env file found, skipping..."
else
    cat > .env << ENVFILE
# Database Configuration
DB_HOST=localhost
DB_PORT=3306
DB_NAME=$DB_NAME
DB_USER=$DB_USER
DB_PASSWORD=$DB_PASSWORD

# Application
NODE_ENV=production
APP_MODE=production

ENVFILE
    
    log_success ".env file created"
fi

# Update backend .env if it exists
if [ -f "backend/.env" ]; then
    log_info "Updating backend/.env..."
    sed -i "s/DB_HOST=.*/DB_HOST=localhost/" backend/.env
    sed -i "s/DB_NAME=.*/DB_NAME=$DB_NAME/" backend/.env
    sed -i "s/DB_USER=.*/DB_USER=$DB_USER/" backend/.env
    log_success "backend/.env updated"
fi

# =============================================================================
# Display Connection Details
# =============================================================================

cat << EOF

${GREEN}════════════════════════════════════════${NC}
${GREEN}✓ Database Initialization Complete${NC}
${GREEN}════════════════════════════════════════${NC}

${YELLOW}Database Details:${NC}
  Database Name: $DB_NAME
  Username: $DB_USER
  Password: ••••••••
  Host: localhost
  Port: 3306

${YELLOW}Next Steps:${NC}
  1. Update your .env file with the above credentials
  2. Run migrations: pnpm --filter backend run seed
  3. Start application: pm2 start production.config.js

${YELLOW}Verify Connection:${NC}
  mysql -u $DB_USER -p -h localhost $DB_NAME

EOF

log_success "Database setup complete!"
