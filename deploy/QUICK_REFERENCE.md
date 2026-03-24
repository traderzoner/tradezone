# ⚡ VPS Quick Reference Card

**Print this out or bookmark it!**

---

## 🚀 ONE-TIME SETUP

```bash
# Clone code
cd /home/tradezone
git clone https://github.com/your-org/tradezone.git app
cd app

# Deploy everything
sudo bash deploy/install-all.sh your-domain.com

# Setup database
bash deploy/db-init.sh

# Configure secrets
nano backend/.env
nano frontend/.env.local
```

---

## 📊 CHECK STATUS

```bash
pm2 list              # All processes
pm2 logs              # Recent logs
pm2 logs backend      # Backend only
pm2 logs frontend     # Frontend only
pm2 monit             # Live monitoring

pm2 show backend      # Backend details
pm2 show frontend     # Frontend details
```

---

## 🔄 RESTART/STOP

```bash
pm2 restart all       # Restart everything
pm2 restart backend   # Backend only
pm2 reload all        # Zero-downtime restart

pm2 stop all          # Stop everything
pm2 start all         # Start again
```

---

## 📝 TROUBLESHOOTING

```bash
# Check logs
pm2 logs --lines 50   # Last 50 entries
pm2 logs --err        # Error logs only
pm2 flush             # Clear all logs

# Test database
mysql -u bicrypto_user -p bicrypto
> SELECT 1;
> EXIT;

# Test API
curl https://api.your-domain.com/health

# Test frontend
curl https://your-domain.com
```

---

## 🔐 SECURITY/SECRETS

```bash
# Generate secure random strings
openssl rand -hex 32

# Update secrets
nano backend/.env
# Update: JWT_SECRET, SESSION_SECRET, DB_PASSWORD

# Check what's set
grep -E "^[A-Z_]+=" backend/.env | grep -v "^#"
```

---

## 🛠️ UPDATE APPLICATION

```bash
cd /home/tradezone/app

# Pull latest code
git pull origin main

# Install dependencies  
pnpm install

# Rebuild
pnpm build:backend
pnpm build:frontend

# Restart
pm2 restart all
```

---

## 🌐 NGINX/SSL

```bash
# Check status
sudo systemctl status nginx

# Test config
sudo nginx -t

# Reload config
sudo systemctl reload nginx
sudo systemctl restart nginx

# Check certificate
sudo certbot certificates

# Renew SSL
sudo certbot renew --force
sudo systemctl reload nginx
```

---

## 💾 DATABASE

```bash
# Connect
mysql -u bicrypto_user -p bicrypto

# Backup
mysqldump -u bicrypto_user -p bicrypto > backup.sql

# Restore
mysql -u bicrypto_user -p bicrypto < backup.sql

# Run migrations
cd /home/tradezone/app
pnpm --filter backend run seed
```

---

## 📈 MONITOR/LOGS

```bash
# Real-time logs
tail -f /var/log/nginx/access.log
tail -f /var/log/nginx/error.log
sudo tail -f /var/log/mysql/error.log

# System logs
sudo journalctl -xe
sudo journalctl -u nginx

# PM2 logs
pm2 logs
pm2 logs --json
```

---

## 💻 SYSTEM INFO

```bash
# Check resources
df -h              # Disk space
free -h            # Memory
top                # CPU usage
ps aux | grep node # Node processes

# Check ports
lsof -i :3000      # Frontend
lsof -i :4000      # Backend
lsof -i :80        # HTTP
lsof -i :443       # HTTPS

# Network
ifconfig
ip addr show
netstat -tuln
```

---

## 🚨 EMERGENCY STOP

```bash
# Stop everything
pm2 stop all
pm2 delete all
sudo systemctl stop nginx
sudo systemctl stop mariadb

# Kill specific process
pkill -f "node"
pkill -f "nginx"
```

---

## 📱 QUICK TESTS

```bash
# Is app running?
curl https://your-domain.com
echo $?  # 0 = success

# Is API running?
curl https://api.your-domain.com/health
jq .  # Pretty print JSON

# Is database connected?
mysql -u bicrypto_user -p bicrypto -e "SELECT 1;"

# Is SSL working?
sudo openssl s_client -connect your-domain.com:443
```

---

## 🔧 CONFIG LOCATIONS

```
App:         /home/tradezone/app
Backend:     /home/tradezone/app/backend
Frontend:    /home/tradezone/app/frontend
Secrets:     /home/tradezone/app/backend/.env
Frontend:    /home/tradezone/app/frontend/.env.local
Nginx:       /etc/nginx/sites-enabled/bicrypto
Logs:        /var/log/nginx/
Database:    /var/lib/mysql
PM2:         ~/.pm2/
SSL Certs:   /etc/letsencrypt/live/
```

---

## 📞 HELP COMMANDS

```bash
# PM2 help
pm2 help
pm2 logs --help
pm2 show --help

# System help
nginx -h
mysql --help
certbot --help
```

---

## ✅ DAILY CHECKLIST

- [ ] Check: `pm2 list` (all processes running?)
- [ ] Check: `df -h` (enough disk space?)
- [ ] Check: `free -h` (memory okay?)
- [ ] Review: `pm2 logs` (any errors?)

## ✅ WEEKLY CHECKLIST

- [ ] Check: `sudo certbot certificates` (SSL expiring?)
- [ ] Backup: Database backup
- [ ] Review: Error logs for patterns
- [ ] Update: System (`sudo apt upgrade`)

## ✅ MONTHLY CHECKLIST

- [ ] Security audit
- [ ] Load testing
- [ ] Database optimization
- [ ] Disaster recovery test

---

## 🚀 RAPID CHEAT SHEET

| Need | Command |
|------|---------|
| View status | `pm2 list` |
| Recent logs | `pm2 logs` |
| Restart all | `pm2 restart all` |
| Stop all | `pm2 stop all` |
| Disk space | `df -h` |
| Memory | `free -h` |
| Service status | `sudo systemctl status nginx` |
| SSL renewal | `sudo certbot renew --force` |
| DB backup | `mysqldump ... > backup.sql` |
| App folder | `cd /home/tradezone/app` |
| Pull code | `git pull origin main` |
| Rebuild | `pnpm build:backend` |
| Nginx test | `sudo nginx -t` |
| Reload nginx | `sudo systemctl reload nginx` |

---

**Save this file!** Print it or bookmark it for quick reference.

For detailed info, see: `DEPLOYMENT_GUIDE.md`
