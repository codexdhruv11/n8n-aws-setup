# N8N AWS Deployment Setup

> Production-ready n8n workflow automation deployment for AWS/Ubuntu with ngrok tunneling

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Ubuntu](https://img.shields.io/badge/Ubuntu-22.04-orange.svg)](https://ubuntu.com/)
[![Docker](https://img.shields.io/badge/Docker-24.0+-blue.svg)](https://www.docker.com/)
[![n8n](https://img.shields.io/badge/n8n-latest-green.svg)](https://n8n.io/)

## Features

- **One-Command Deployment**: Deploy n8n in minutes with a single script
- **Public Access via ngrok**: Automatic ngrok tunnel setup for webhooks and OAuth2
- **Docker-based**: Isolated, portable, and easy to manage
- **OAuth2 Ready**: Proper callback URL configuration for integrations
- **Auto-restart**: Container automatically restarts after system reboot
- **Status Monitoring**: Built-in status checker for quick health checks
- **Webhook URL Updates**: Easy webhook URL updates when ngrok restarts

## Quick Start

### Prerequisites

- Fresh Ubuntu 22.04 instance (AWS EC2, DigitalOcean, etc.)
- Root or sudo access
- ngrok account and auth token ([Get one free](https://dashboard.ngrok.com/signup))

### Installation

```bash
# Clone the repository
git clone https://github.com/codexdhruv11/n8n-aws-setup.git
cd n8n-aws-setup

# Set your ngrok auth token
export NGROK_AUTHTOKEN='your_ngrok_token_here'

# Run quick deployment
sudo ./quick_deploy.sh
```

That's it! Your n8n instance will be accessible via the ngrok URL shown at the end.

## What Gets Installed?

1. **Docker** - Container runtime for n8n
2. **ngrok** - Secure tunnel for public access
3. **n8n** - Workflow automation platform

## Scripts

### deploy_n8n.sh

Main deployment script that installs all dependencies and configures n8n with proper webhook URLs.

```bash
sudo ./deploy_n8n.sh
```

### update_n8n_webhook.sh

Updates n8n's webhook URL when ngrok restarts (for free ngrok accounts where URL changes).

```bash
# Auto-detect current ngrok URL and update
./update_n8n_webhook.sh

# Or specify URL manually
./update_n8n_webhook.sh https://your-new-domain.ngrok-free.dev
```

### check_status.sh

Quick status overview of all services and current URLs.

```bash
./check_status.sh
```

### quick_deploy.sh

One-command deployment wrapper with interactive setup.

```bash
sudo ./quick_deploy.sh
```

## Access URLs

After deployment, you'll get:

- **n8n Editor**: `https://your-domain.ngrok-free.dev`
- **OAuth2 Callback**: `https://your-domain.ngrok-free.dev/rest/oauth2-credential/callback`
- **Webhooks**: `https://your-domain.ngrok-free.dev/webhook/[your-webhook-path]`

## Configuration

### Environment Variables

Create a `.env` file (use `.env.example` as template):

```bash
NGROK_AUTHTOKEN=your_ngrok_authtoken_here
```

### Docker Container Settings

The n8n container is configured with:

- **Port**: 5678 (mapped to host)
- **Data**: `/root/.n8n` (persistent storage)
- **Auto-restart**: Enabled
- **Execution Pruning**: 168 hours (7 days)
- **Task Runners**: Enabled

## Common Tasks

### View n8n Logs

```bash
docker logs n8n-container -f
```

### View ngrok Logs

```bash
tail -f /tmp/ngrok.log
```

### Restart n8n

```bash
docker restart n8n-container
```

### Stop Everything

```bash
# Stop n8n
docker stop n8n-container

# Stop ngrok
pkill ngrok
```

### Update When ngrok URL Changes

Free ngrok accounts get a new URL on each restart. Update n8n:

```bash
./update_n8n_webhook.sh
```

## OAuth2 Setup

For OAuth2 integrations (Google, GitHub, etc.), use this callback URL:

```
https://your-domain.ngrok-free.dev/rest/oauth2-credential/callback
```

This URL is automatically configured by the deployment scripts.

## Troubleshooting

### Port 5678 Already in Use

```bash
# Check what's using the port
sudo lsof -i :5678

# Or use netstat
sudo netstat -tulnp | grep 5678
```

### ngrok Not Starting

```bash
# Check if auth token is set
ngrok config check

# Set auth token manually
ngrok authtoken YOUR_TOKEN
```

### n8n Container Won't Start

```bash
# Check logs
docker logs n8n-container

# Remove and recreate
docker stop n8n-container
docker rm n8n-container
sudo ./deploy_n8n.sh
```

### Webhook URL Not Working

Run the update script:

```bash
./update_n8n_webhook.sh
```

## Architecture

```
┌─────────────────────────────────────────────┐
│                  Internet                    │
└────────────────────┬────────────────────────┘
                     │
         ┌───────────▼──────────┐
         │  ngrok Tunnel        │
         │  (Public HTTPS)      │
         └───────────┬──────────┘
                     │
         ┌───────────▼──────────┐
         │  Ubuntu Server       │
         │  ┌────────────────┐  │
         │  │ Docker         │  │
         │  │ ┌────────────┐ │  │
         │  │ │ n8n        │ │  │
         │  │ │ :5678      │ │  │
         │  │ └────────────┘ │  │
         │  │                │  │
         │  │ Volumes:       │  │
         │  │ /root/.n8n     │  │
         │  └────────────────┘  │
         └──────────────────────┘
```

## Data Persistence

n8n data is stored in `/root/.n8n/`:

- `database.sqlite` - Workflows and credentials
- `config` - n8n configuration
- Logs and execution history

**Backup regularly!**

```bash
# Backup n8n data
tar -czf n8n-backup-$(date +%Y%m%d).tar.gz /root/.n8n/
```

## Security Considerations

1. **Ngrok Free Tier**: URL is public but changes on restart
2. **Credentials**: Never commit `.env` or `.n8n/` directory to git
3. **Firewall**: Only port 5678 needs to be accessible (via ngrok tunnel)
4. **SSL**: ngrok provides automatic HTTPS
5. **Admin Account**: Set strong password on first n8n login

## Production Recommendations

For production use, consider:

1. **Static ngrok Domain**: Upgrade to ngrok paid plan
2. **Custom Domain**: Use n8n's built-in SSL with custom domain
3. **Reverse Proxy**: nginx + Let's Encrypt for custom domains
4. **Database**: PostgreSQL instead of SQLite for better performance
5. **Monitoring**: Set up health checks and alerts
6. **Backups**: Automated daily backups of `/root/.n8n/`

## Contributing

Contributions welcome! Please feel free to submit a Pull Request.

## License

MIT License - See LICENSE file for details

## Support

- n8n Documentation: https://docs.n8n.io/
- ngrok Documentation: https://ngrok.com/docs
- Issues: https://github.com/codexdhruv11/n8n-aws-setup/issues

## Author

Created by [@codexdhruv11](https://github.com/codexdhruv11)

---

**Made with automation in mind** 🚀
