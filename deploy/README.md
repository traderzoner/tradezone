# 🚀 Bicrypto VPS Deployment Suite

Complete automated deployment scripts and configuration files for deploying Bicrypto to a production VPS.

## 📁 Files Overview

### 📝 Documentation
- **`DEPLOYMENT_GUIDE.md`** - Complete deployment documentation with troubleshooting
- **`README.md`** - This file

### 🔧 Installation Scripts

#### Quick Start (Choose One)

1. **`install-all.sh`** ⭐ **RECOMMENDED** - One-click deployment
   - Installs everything in one command
   - Builds and deploys the application
   - Configures SSL automatically
   - **Usage**: `sudo bash deploy/install-all.sh yourdomain.com`

2. **`vps-deploy.sh`** - VPS preparation only
   - Installs Node.js, pnpm, PM2, MariaDB, Nginx, Certbot
   - Does NOT deploy application code
   - Use this first if you want to manually deploy

3. **`quick-deploy.sh`** - Application deployment only
   - Requires: VPS already prepared with `vps-deploy.sh`
   - Clones code, installs dependencies, builds, configures Nginx
   - **Usage**: `sudo bash deploy/quick-deploy.sh`

4. **`db-init.sh`** - Database setup
   - Creates MariaDB database and user
   - Sets up database credentials
   - Run after other installations
   - **Usage**: `bash deploy/db-init.sh`

### 🔐 Configuration Templates

- **`.env.backend.example`** - Backend environment variables template
  - Copy to: `backend/.env`
  - Edit with your API keys, secrets, database credentials

- **`.env.frontend.example`** - Frontend environment variables template  
  - Copy to: `frontend/.env.local`
  - Edit with your public API URLs and site configuration

### 🌐 Infrastructure Configuration

- **`nginx.conf`** - Nginx reverse proxy configuration
  - Proxies frontend (port 3000) and backend (port 4000)
  - Handles SSL/HTTPS
  - Includes security headers
  - WebSocket support for real-time features
  - Automatically deployed by setup scripts

---

## ⚡ Quick Start (3 Commands)

### Option 1: One-Click Deploy (Easiest)

```bash
# SSH into your VPS
ssh root@your-server-ip

# Go to app directory (or clone it first)
cd /home/tradezone/app

# Run one-click installer with domain name
sudo bash deploy/install-all.sh yourdomain.com
```

That's it! The script:
- Installs everything (Node.js, PM2, MariaDB, Nginx, SSL)
- Clones/pulls code
- Builds application
- Configures reverse proxy
- Creates SSL certificates
- Starts application

### Option 2: Step-by-Step

```bash
# 1. Prepare VPS (install dependencies)
sudo bash deploy/vps-deploy.sh

# 2. Deploy application code
sudo bash deploy/quick-deploy.sh

# 3. Initialize database
bash deploy/db-init.sh
```

---

## 📋 Detailed Setup Process

### Prerequisites Checklist
- [ ] Ubuntu 20.04+ or Debian 11+ server
- [ ] 4GB+ RAM (8GB recommended)
- [ ] 50GB+ storage
- [ ] Domain pointing to server IP
- [ ] Ports 80 & 443 open
- [ ] SSH access as root

### Step 1: Clone Application

```bash
# On your VPS
cd /home/tradezone
git clone https://github.com/your-org/tradezone.git app
cd app
```

### Step 2: Run Installation

Choose one:

**Quick way (recommended):**
```bash
sudo bash deploy/install-all.sh your-domain.com
```

**Step-by-step way:**
```bash
sudo bash deploy/vps-deploy.sh      # Install system deps
sudo bash deploy/quick-deploy.sh    # Deploy app
bash deploy/db-init.sh              # Setup database
```

### Step 3: Configure Secrets

```bash
# Edit backend environment
nano backend/.env

# Update these values:
# - DB_PASSWORD (from db-init.sh output)
# - JWT_SECRET (generate: openssl rand -hex 32)
# - SESSION_SECRET (generate: openssl rand -hex 32)
# - SENDGRID_API_KEY (your API key)
# - And other API keys

# Edit frontend environment
nano frontend/.env.local

# Update:
# - NEXT_PUBLIC_SITE_URL
# - NEXT_PUBLIC_BACKEND_URL
```

### Step 4: Verify Installation

```bash
# Check processes
pm2 list

# View logs
pm2 logs

# Test frontend
curl https://your-domain.com

# Test API
curl https://api.your-domain.com/health
```

### Step 5: Initialize Database

```bash
# Run seeds/migrations
pnpm --filter backend run seed
```

---

## 🔑 Important Credentials

### Database Credentials
Generated during `db-init.sh`:
- **Host**: localhost
- **Port**: 3306
- **Username**: bicrypto_user
- **Password**: (you set this)

### Application Secrets
Generate strong random values:

```bash
# Generate random secrets
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

Store these in:
- `backend/.env` as `JWT_SECRET` and `SESSION_SECRET`
- Nginx as passwords if needed
- Never commit to git!

---

## 🔄 Common Operations

### View Application Status
```bash
pm2 list          # Show all processes
pm2 logs          # Show realtime logs
pm2 monit         # Monitor CPU/memory
pm2 logs backend  # Backend logs only
pm2 logs frontend # Frontend logs only
```

### Restart Application
```bash
pm2 restart all           # Restart everything
pm2 restart backend       # Just backend
pm2 reload all            # Zero-downtime restart
```

### Stop Application
```bash
pm2 stop all
pm2 delete all
```

### Update Application
```bash
cd /home/tradezone/app

# Pull latest code
git pull origin main

# Rebuild
pnpm build:backend
pnpm build:frontend

# Restart
pm2 restart all
```

### View Nginx Status
```bash
sudo systemctl status nginx
sudo nginx -t      # Test config
sudo systemctl reload nginx
tail -f /var/log/nginx/error.log
```

### Check SSL Certificate
```bash
sudo certbot certificates
sudo certbot renew --dry-run
```

---

## 🛑 Troubleshooting

### Backend won't start
```bash
# Check logs
pm2 logs backend

# Verify database connection
mysql -u bicrypto_user -p bicrypto

# Make sure dependencies installed
cd backend && npm install

# Rebuild
npm run build

# Check required environment variables
cat backend/.env | grep DB_
```

### Frontend won't load
```bash
# Check logs
pm2 logs frontend

# Test Next.js build
cd frontend
npm run build

# Test Node modules
npm install
```

### SSL certificate issues
```bash
# Check certificate status
sudo certbot certificates

# Renew certificate
sudo certbot renew --force

# Update Nginx with new cert path
sudo nano /etc/nginx/sites-available/bicrypto
sudo systemctl reload nginx
```

### Nginx errors
```bash
# Test configuration
sudo nginx -t

# Check error log
sudo tail -f /var/log/nginx/error.log

# Reload
sudo systemctl reload nginx
```

### Database connection failed
```bash
# Check MariaDB running
sudo systemctl status mariadb

# Test connection
mysql -u bicrypto_user -p -h localhost bicrypto

# Check credentials in backend/.env
cat backend/.env | grep DB_
```

More details in `DEPLOYMENT_GUIDE.md`

---

## 📊 Monitoring & Maintenance

### Daily
- Check: `pm2 monit`
- Review: `pm2 logs`

### Weekly
- Review logs for errors
- Check disk space: `df -h`
- Verify SSL expiry: `sudo certbot certificates`

### Monthly
- Update system: `sudo apt upgrade`
- Review security logs
- Database maintenance

### Quarterly
- Full security audit
- Performance testing
- Disaster recovery test
- Password rotation

---

## 🔒 Security Checklist

After deployment, ensure:

- [ ] Changed default SSH port (optional but recommended)
- [ ] Enabled firewall (UFW)
- [ ] Updated all secrets in `.env` files
- [ ] Added strong database password
- [ ] Added API keys (SendGrid, etc.)
- [ ] Enabled SSL/HTTPS
- [ ] Set up SSH key authentication
- [ ] Disabled root login
- [ ] Configured regular backups
- [ ] Enabled auto-updates

See `DEPLOYMENT_GUIDE.md` for detailed security setup.

---

## 📚 Additional Files

Each script has inline documentation and error handling. Main scripts include:

- Detailed progress indicators
- Comprehensive error messages  
- Configuration validation
- Automatic recovery attempts
- Helpful next steps

---

## 📞 Support & Issues

For issues or questions:

1. Check `DEPLOYMENT_GUIDE.md` troubleshooting section
2. Review PM2 logs: `pm2 logs`
3. Check system logs: `sudo journalctl -xe`
4. Verify configuration files are correct
5. Ensure all ports are open and accessible

---

## 🎯 Next Steps After Deployment

1. **Configure Email** - Add SendGrid API key to backend/.env
2. **Setup Payment Gateways** - Add payment provider credentials  
3. **Configure Blockchain** - Add wallet and Web3 provider settings
4. **Setup Monitoring** - Consider Sentry, DataDog, or similar
5. **Configure Backups** - Set up regular database and file backups
6. **Setup CI/CD** - Automate deployments (GitHub Actions, GitLab CI)
7. **Domain Configuration** - Additional DNS records if needed
8. **Analytics** - Add Google Analytics if desired

---

## 🚀 Advanced Deployment

For production deployments, consider:

- **Docker** - Containerization for consistency
- **Kubernetes** - Orchestration for scaling
- **Load Balancing** - Distribute traffic
- **CDN** - Cache static assets globally
- **Monitoring** - Application performance monitoring
- **Logging** - Centralized log management

See documentation for more details.

---

**Version**: 1.0.0  
**Last Updated**: 2024  
**Platform**: Ubuntu 20.04+ / Debian 11+  
**Node.js**: v20+  
**PM2**: Latest  
**MariaDB**: Latest  
**Nginx**: Latest
