# N8N Deployment Guide

> Step-by-step guide to deploy n8n on a fresh Ubuntu 22.04 instance

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Get Your ngrok Auth Token](#get-your-ngrok-auth-token)
3. [Launch Your Server](#launch-your-server)
4. [Deploy n8n](#deploy-n8n)
5. [First Login](#first-login)
6. [Configure OAuth2 Integrations](#configure-oauth2-integrations)
7. [Handling ngrok URL Changes](#handling-ngrok-url-changes)
8. [Advanced Configuration](#advanced-configuration)

---

## Prerequisites

### What You'll Need

- **Ubuntu 22.04** server (AWS EC2, DigitalOcean, Vultr, etc.)
- **Minimum specs**: 1GB RAM, 1 CPU, 10GB storage
- **Root access** or sudo privileges
- **ngrok account** (free tier works fine)
- **10 minutes** of your time

### Recommended Specs

- **2GB RAM** for better performance
- **2 CPUs** for handling multiple workflows
- **20GB storage** for workflow history

---

## Get Your ngrok Auth Token

### Step 1: Create ngrok Account

1. Go to [ngrok.com](https://ngrok.com/)
2. Click **Sign Up** (free plan is perfect)
3. Verify your email

### Step 2: Get Your Auth Token

1. Login to [ngrok dashboard](https://dashboard.ngrok.com/)
2. Navigate to **Getting Started** > **Your Authtoken**
3. Copy your authtoken (looks like: `2abCD...xyz123`)

### Step 3: Save Your Token

You'll need this in the deployment step. Keep it handy!

---

## Launch Your Server

### Option A: AWS EC2

1. **Launch Instance**
   - AMI: Ubuntu 22.04 LTS
   - Instance type: t2.small or larger
   - Storage: 20GB gp3

2. **Security Group**
   ```
   Type: SSH
   Port: 22
   Source: Your IP
   ```
   Note: You don't need to open port 5678 - ngrok handles this!

3. **Connect to Instance**
   ```bash
   ssh -i your-key.pem ubuntu@your-ec2-ip
   ```

4. **Switch to Root**
   ```bash
   sudo su -
   ```

### Option B: DigitalOcean Droplet

1. **Create Droplet**
   - Image: Ubuntu 22.04 x64
   - Plan: Basic ($6/month or higher)
   - Region: Choose closest to you

2. **SSH to Droplet**
   ```bash
   ssh root@your-droplet-ip
   ```

### Option C: Other Providers

Any Ubuntu 22.04 server works! Just ensure you have root access.

---

## Deploy n8n

### Step 1: Clone the Repository

```bash
cd /root
git clone https://github.com/codexdhruv11/n8n-aws-setup.git
cd n8n-aws-setup
```

### Step 2: Set ngrok Auth Token

```bash
export NGROK_AUTHTOKEN='your_token_here'
```

Replace `your_token_here` with your actual ngrok token from earlier.

### Step 3: Run Quick Deploy

```bash
chmod +x quick_deploy.sh
./quick_deploy.sh
```

### Step 4: Wait for Installation

The script will:
- ✓ Install Docker (2-3 minutes)
- ✓ Install ngrok (30 seconds)
- ✓ Configure ngrok with your token
- ✓ Start ngrok tunnel
- ✓ Deploy n8n container with correct webhook URL
- ✓ Show you the public URL

### Step 5: Note Your URLs

At the end, you'll see:

```
Public URL:       https://abc-xyz-123.ngrok-free.dev
OAuth2 Callback:  https://abc-xyz-123.ngrok-free.dev/rest/oauth2-credential/callback
Webhook URL:      https://abc-xyz-123.ngrok-free.dev/webhook/[path]
```

**Save these URLs!** You'll need them.

---

## First Login

### Step 1: Access n8n

1. Open your browser
2. Navigate to your ngrok URL (from deployment output)
3. You'll see the n8n setup page

### Step 2: Create Admin Account

1. Enter your details:
   - Email
   - First name
   - Last name
   - Password (make it strong!)

2. Click **Get Started**

### Step 3: Welcome to n8n!

You're now in the n8n editor. Time to build workflows!

---

## Configure OAuth2 Integrations

Many integrations (Google Sheets, Gmail, GitHub) require OAuth2 callback URLs.

### Google APIs (Sheets, Gmail, Drive, etc.)

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create a new project or select existing
3. Enable the API you need (e.g., Google Sheets API)
4. Go to **Credentials** > **Create Credentials** > **OAuth 2.0 Client ID**
5. Application type: **Web application**
6. **Authorized redirect URIs**: Add your callback URL
   ```
   https://your-domain.ngrok-free.dev/rest/oauth2-credential/callback
   ```
7. Save and copy your **Client ID** and **Client Secret**

### GitHub OAuth

1. Go to [GitHub Settings](https://github.com/settings/developers)
2. Click **New OAuth App**
3. Fill in:
   - Application name: n8n
   - Homepage URL: Your ngrok URL
   - Authorization callback URL: Your OAuth2 callback URL
4. Save and copy **Client ID** and **Client Secret**

### Other OAuth2 Providers

Most OAuth2 providers follow similar steps:
1. Create OAuth2 application
2. Set redirect/callback URL to: `https://your-domain.ngrok-free.dev/rest/oauth2-credential/callback`
3. Get Client ID and Secret
4. Add to n8n credentials

---

## Handling ngrok URL Changes

### Free ngrok = Dynamic URL

If you're using free ngrok, your URL changes when:
- ngrok restarts
- Server reboots
- ngrok process crashes

### Update n8n Webhook URL

When your ngrok URL changes:

```bash
cd /root/n8n-aws-setup
./update_n8n_webhook.sh
```

This script will:
1. Detect new ngrok URL
2. Restart n8n with updated configuration
3. Show you the new URLs

### Avoid URL Changes

**Option 1**: Keep ngrok running
- ngrok runs in background by default
- Survives unless process is killed

**Option 2**: Upgrade to ngrok Pro
- Get static domain
- URL never changes
- Costs $8/month

**Option 3**: Use custom domain
- Configure n8n with your domain
- No ngrok needed
- Requires DNS and SSL setup

---

## Advanced Configuration

### Custom Environment Variables

Edit the deployment script to add custom n8n environment variables:

```bash
# Edit deploy_n8n.sh
nano deploy_n8n.sh

# Add variables in the docker run command
-e N8N_BASIC_AUTH_ACTIVE=true \
-e N8N_BASIC_AUTH_USER=admin \
-e N8N_BASIC_AUTH_PASSWORD=secret \
```

See [n8n environment variables](https://docs.n8n.io/hosting/environment-variables/) for all options.

### Use PostgreSQL Database

For production, use PostgreSQL instead of SQLite:

```bash
# Install PostgreSQL
apt-get install -y postgresql

# Create database
sudo -u postgres createdb n8n

# Update docker run command
-e DB_TYPE=postgresdb \
-e DB_POSTGRESDB_HOST=localhost \
-e DB_POSTGRESDB_DATABASE=n8n \
-e DB_POSTGRESDB_USER=postgres \
-e DB_POSTGRESDB_PASSWORD=your_password \
```

### Auto-start on System Reboot

The container is configured with `--restart unless-stopped`, so it automatically starts on reboot.

For ngrok auto-start, create a systemd service:

```bash
# Create service file
cat > /etc/systemd/system/ngrok.service << 'EOF'
[Unit]
Description=ngrok
After=network.target

[Service]
Type=simple
User=root
ExecStart=/usr/local/bin/ngrok http 5678 --log=stdout
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF

# Enable and start
systemctl daemon-reload
systemctl enable ngrok
systemctl start ngrok
```

### Setup Monitoring

Monitor n8n health:

```bash
# Create monitoring script
cat > /root/monitor_n8n.sh << 'EOF'
#!/bin/bash
if ! docker ps | grep -q n8n-container; then
    echo "n8n is down! Restarting..."
    docker start n8n-container
fi
EOF

chmod +x /root/monitor_n8n.sh

# Add to cron (check every 5 minutes)
crontab -e
# Add line:
*/5 * * * * /root/monitor_n8n.sh
```

### Backup Automation

Automated daily backups:

```bash
# Create backup script
cat > /root/backup_n8n.sh << 'EOF'
#!/bin/bash
BACKUP_DIR=/root/n8n-backups
mkdir -p $BACKUP_DIR
DATE=$(date +%Y%m%d_%H%M%S)
tar -czf $BACKUP_DIR/n8n-backup-$DATE.tar.gz /root/.n8n/
# Keep only last 7 backups
ls -t $BACKUP_DIR/n8n-backup-*.tar.gz | tail -n +8 | xargs rm -f
EOF

chmod +x /root/backup_n8n.sh

# Add to cron (daily at 2 AM)
crontab -e
# Add line:
0 2 * * * /root/backup_n8n.sh
```

---

## Troubleshooting

### Check Status

```bash
cd /root/n8n-aws-setup
./check_status.sh
```

### View Logs

```bash
# n8n logs
docker logs n8n-container -f

# ngrok logs
tail -f /tmp/ngrok.log
```

### Common Issues

**Problem**: Port 5678 already in use

```bash
# Find what's using it
lsof -i :5678
# Kill the process
kill -9 <PID>
```

**Problem**: ngrok URL returns 404

```bash
# Restart ngrok
pkill ngrok
ngrok http 5678 --log=stdout &
# Update n8n
./update_n8n_webhook.sh
```

**Problem**: OAuth2 callback fails

1. Check callback URL in OAuth app settings
2. Verify n8n webhook URL: `docker inspect n8n-container | grep WEBHOOK_URL`
3. Update if needed: `./update_n8n_webhook.sh`

---

## Next Steps

1. **Explore n8n**: Build your first workflow
2. **Add Credentials**: Connect your services
3. **Setup Backups**: Enable automated backups
4. **Monitor**: Set up health checks
5. **Upgrade ngrok**: Consider static domain for production

## Resources

- [n8n Documentation](https://docs.n8n.io/)
- [n8n Community](https://community.n8n.io/)
- [ngrok Documentation](https://ngrok.com/docs)
- [This Repository Issues](https://github.com/codexdhruv11/n8n-aws-setup/issues)

---

**Happy Automating!** 🚀
