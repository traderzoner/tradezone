#!/bin/bash

# =============================================================================
# 📦 Manual Deployment Script (No Git)
# =============================================================================
# If you want to deploy from a compiled bundle instead of git clone
# Usage: bash deploy/manual-deploy.sh /path/to/your/app.tar.gz

set -euo pipefail

readonly RED='\033[0;31m'
readonly GREEN='\033[0;32m'
readonly BLUE='\033[0;34m'
readonly NC='\033[0m'

log_info() { echo -e "${BLUE}ℹ $1${NC}"; }
log_success() { echo -e "${GREEN}✓ $1${NC}"; }
log_error() { echo -e "${RED}✗ $1${NC}"; exit 1; }

# Config
APP_DIR="/home/tradezone/app"
BUNDLE_FILE="${1:?Please provide path to app bundle}"
DOMAIN="${2:-your-domain.com}"

[ ! -f "$BUNDLE_FILE" ] && log_error "Bundle file not found: $BUNDLE_FILE"

log_info "Extracting application from: $BUNDLE_FILE"
mkdir -p "$APP_DIR"
cd "$APP_DIR"
tar -xzf "$BUNDLE_FILE" || log_error "Failed to extract bundle"

log_success "Application extracted"

log_info "Installing dependencies..."
pnpm install >/dev/null 2>&1 || log_error "Dependency installation failed"

log_info "Building application..."
pnpm build:backend >/dev/null 2>&1 || log_error "Backend build failed"
pnpm build:frontend >/dev/null 2>&1 || log_error "Frontend build failed"

log_info "Starting application..."
pm2 stop all 2>/dev/null || true
pm2 delete all 2>/dev/null || true
pm2 start "node backend/dist/index.js" --name "backend" >/dev/null 2>&1
cd frontend && pm2 start "npm start" --name "frontend" >/dev/null 2>&1
cd ..
pm2 save >/dev/null 2>&1

log_success "Application deployed successfully!"
log_info "Access at: https://$DOMAIN"
