# 🚀 Bicrypto VPS Deployment Guide

Complete guide to deploy Bicrypto on your VPS with Ubuntu/Debian.

---

## 📋 Prerequisites

- **Server**: Ubuntu 20.04+ or Debian 11+
- **Minimum Specs**: 
  - CPU: 2 cores
  - RAM: 4GB minimum (8GB recommended)
  - Storage: 50GB+ SSD
- **Network**: 
  - Public static IP address
  - Domain name pointing to server
  - Ports 80 & 443 open
- **Access**: SSH access as root or with sudo privileges

---

## 🎯 Quick Start (5 Steps)

### Step 1: SSH into Your VPS

```bash
ssh root@your-server-ip
```

### Step 2: Run VPS Preparation Script

```bash
# Clone/download the repository first
cd /tmp
git clone https://github.com/your-org/tradezone.git
cd tradezone

# Run VPS setup (install Node.js, PM2, MariaDB, Nginx, etc.)
chmod +x deploy/vps-deploy.sh
sudo bash deploy/vps-deploy.sh
```

This script installs:
- Node.js v20
- pnpm package manager
- PM2 (process manager)
- MariaDB database
- Nginx (reverse proxy)
- Certbot (Let's Encrypt SSL)

### Step 3: Clone Application

```bash
mkdir -p /home/tradezone/app
cd /home/tradezone/app
git clone https://github.com/your-org/tradezone.git .

# Set proper permissions
chown -R tradezone:tradezone /home/tradezone/app
```

### Step 4: Run Quick Deployment

```bash
cd /home/tradezone/app
chmod +x deploy/quick-deploy.sh
sudo bash deploy/quick-deploy.sh
```

When prompted, enter your domain name (e.g., `exchange.com`)

### Step 5: Initialize Database

```bash
cd /home/tradezone/app
chmod +x deploy/db-init.sh
bash deploy/db-init.sh
```

---

## 🔧 Detailed Configuration

### Environment Files

After deployment, update configuration files:

#### 1. Backend Configuration (`backend/.env`)

```bash
cd /home/tradezone/app

# Copy template
cp deploy/.env.backend.example backend/.env

# Edit with your values
nano backend/.env
```

Key settings to update:
```env
DB_PASSWORD=your_secure_password
SENDGRID_API_KEY=your_sendgrid_key
JWT_SECRET=generate-random-string
SESSION_SECRET=generate-random-string
FRONTEND_URL=https://your-domain.com
```

Generate secure secrets:
```bash
node -e "console.log(require('crypto').randomBytes(32).toString('hex'))"
```

#### 2. Frontend Configuration (`frontend/.env.local`)

```bash
cp deploy/.env.frontend.example frontend/.env.local
nano frontend/.env.local
```

Key settings:
```env
NEXT_PUBLIC_SITE_URL=https://your-domain.com
NEXT_PUBLIC_BACKEND_URL=https://api.your-domain.com
```

#### 3. Database Configuration

Initialize database:
```bash
bash deploy/db-init.sh
```

This will:
- Create MariaDB database
- Create database user
- Grant permissions
- Generate connection string

Run migrations/seeding:
```bash
pnpm --filter backend run seed
```

### SSL Certificate Setup

The `quick-deploy.sh` script automatically requests SSL certificates, but you can also do it manually:

```bash
# For single domain
sudo certbot --nginx -d your-domain.com

# For multiple subdomains
sudo certbot --nginx -d your-domain.com -d www.your-domain.com -d api.your-domain.com
```

Verify SSL installation:
```bash
sudo certbot certificates
```

Auto-renewal (runs automatically):
```bash
sudo systemctl enable certbot.timer
sudo systemctl start certbot.timer
```

---

## 📊 Application Management

### Starting Applications

```bash
# Start with PM2
pm2 start production.config.js --env production

# View running processes
pm2 list

# View logs
pm2 logs

# Monitor in real-time
pm2 monit
```

### Stopping Applications

```bash
# Stop all
pm2 stop all

# Stop specific
pm2 stop backend
pm2 stop frontend

# Delete from PM2
pm2 delete all
```

### Restarting Applications

```bash
# Restart all
pm2 restart all

# Restart specific
pm2 restart backend

# Reload (zero-downtime)
pm2 reload all
```

### Save PM2 Configuration

```bash
# Save running processes
pm2 save

# Resurrect on reboot
pm2 startup systemd -u root --hp /root
```

---

## 🌐 Nginx Configuration

### Verify Nginx Status

```bash
# Check if running
sudo systemctl status nginx

# View error log
sudo tail -f /var/log/nginx/bicrypto_error.log

# View access log
sudo tail -f /var/log/nginx/bicrypto_access.log

# Test configuration
sudo nginx -t
```

### Common Nginx Tasks

```bash
# Reload configuration (zero downtime)
sudo systemctl reload nginx

# Restart Nginx
sudo systemctl restart nginx

# Enable on startup
sudo systemctl enable nginx
```

### SSL Certificate Renewal

Certificates auto-renew, but you can manually trigger:

```bash
# Dry run (test renewal)
sudo certbot renew --dry-run

# Force renewal
sudo certbot renew --force
```

---

## 📦 Rebuilding Application

### Update Code

```bash
cd /home/tradezone/app
git pull origin main

# Or if you want to force latest
git fetch origin
git reset --hard origin/main
```

### Rebuild Backend

```bash
pnpm --filter backend build

# If using existing PM2 process
pm2 restart backend
```

### Rebuild Frontend

```bash
pnpm --filter frontend build

# Restart frontend
pm2 restart frontend
```

### Full Rebuild

```bash
pnpm install
pnpm build:backend
pnpm build:frontend
pm2 restart all
```

---

## 🔍 Monitoring & Troubleshooting

### System Health

```bash
# CPU & Memory usage
top

# Disk space
df -h

# Memory usage
free -h

# Network status
netstat -tuln | grep LISTEN
```

### Application Health

```bash
# Check PM2 processes
pm2 list
pm2 logs backend
pm2 logs frontend

# Check if services respond
curl https://your-domain.com/
curl https://api.your-domain.com/health
```

### Database Health

```bash
# Connect to MariaDB
mysql -u bicrypto_user -p

# Inside MariaDB
SHOW DATABASES;
USE bicrypto;
SHOW TABLES;
```

### Common Issues

#### Backend won't start
```bash
# Check logs
pm2 logs backend --lines 50

# Verify database connection
mysql -u bicrypto_user -p bicrypto

# Check port 4000 is available
lsof -i :4000
```

#### Frontend won't load
```bash
# Check logs
pm2 logs frontend --lines 50

# Verify Next.js build
cd frontend && npm run build

# Check port 3000
lsof -i :3000
```

#### SSL not working
```bash
# Test SSL
curl -I https://your-domain.com

# Check certificate
sudo openssl x509 -in /etc/letsencrypt/live/your-domain.com/fullchain.pem -text -noout

# Renew certificate
sudo certbot renew --force
```

#### Nginx issues
```bash
# Test configuration
sudo nginx -t

# Check error log
sudo tail -f /var/log/nginx/error.log

# Reload
sudo systemctl reload nginx
```

---

## 🔒 Security Best Practices

### 1. Firewall Setup

```bash
# Enable UFW
sudo ufw enable

# Allow SSH
sudo ufw allow 22/tcp

# Allow HTTP/HTTPS
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp

# Check status
sudo ufw status
```

### 2. SSH Hardening

```bash
# Edit SSH config
sudo nano /etc/ssh/sshd_config

# Recommended settings:
# PermitRootLogin no
# PasswordAuthentication no
# PubkeyAuthentication yes
# Port 22222 (change default port)

# Restart SSH
sudo systemctl restart ssh
```

### 3. Regular Backups

```bash
# Database backup
mysqldump -u bicrypto_user -p bicrypto > ~/backup_$(date +%Y%m%d).sql

# Files backup
tar -czf ~/app_backup_$(date +%Y%m%d).tar.gz /home/tradezone/app

# Automate with cron
crontab -e
# Add: 0 2 * * * /usr/local/bin/backup.sh
```

### 4. Update System Regularly

```bash
# Check for updates
sudo apt update && apt list --upgradable

# Install updates
sudo apt upgrade -y

# Auto-update
sudo apt install -y unattended-upgrades
sudo systemctl start unattended-upgrades
```

---

## 🚀 Performance Optimization

### Node.js Memory

Update PM2 restart memory limit in `production.backend.config.js`:

```javascript
max_memory_restart: "4G"  // Adjust based on available RAM
```

### Build Optimization

Use Node options for large builds:

```bash
export NODE_OPTIONS=--max-old-space-size=8192
pnpm build:backend
pnpm build:frontend
```

### Database Optimization

```bash
# Create indexes
mysql -u bicrypto_user -p bicrypto < deploy/db-optimize.sql

# Check slow queries
SHOW ENGINE INNODB STATUS\G
```

### Nginx Caching

Already configured in `nginx.conf`:
- Static files cached for 30 days
- API responses cached when applicable

---

## 📝 Maintenance Schedule

### Daily
- Monitor logs: `pm2 logs`
- Check disk space: `df -h`
- Monitor CPU/Memory: `pm2 monit`

### Weekly
- Review application logs
- Check SSL certificate expiry
- Verify backups

### Monthly
- Update packages: `sudo apt upgrade`
- Review security logs
- Performance analysis
- Database optimization

### Quarterly
- Full security audit
- Load testing
- Disaster recovery test

---

## 🆘 Getting Help

### Troubleshooting Resources

1. **Check Logs**
   ```bash
   pm2 logs
   sudo journalctl -u nginx
   sudo journalctl -u mysql
   ```

2. **Test Connectivity**
   ```bash
   curl -I https://your-domain.com
   curl -I https://api.your-domain.com/health
   ```

3. **Verify Configuration**
   ```bash
   sudo nginx -t
   mysql -u bicrypto_user -p bicrypto -e "SELECT 1"
   ```

### Support Contacts
- **Issues**: Create GitHub issues
- **Email**: support@your-domain.com
- **Documentation**: [Wiki Link]

---

## 📚 Additional Resources

- [Node.js Deployment Best Practices](https://nodejs.org/en/docs/guides/nodejs-docker-webapp/)
- [Nginx Documentation](https://nginx.org/en/docs/)
- [MariaDB Documentation](https://mariadb.com/kb/)
- [PM2 Documentation](https://pm2.keymetrics.io/docs/)
- [Let's Encrypt Documentation](https://letsencrypt.org/docs/)

---

**Last Updated**: $(date)
**Version**: 1.0.0
**Maintained By**: DevOps Team
