#!/bin/bash

# N8N Quick Deployment Script
# One-command deployment for n8n with ngrok on fresh Ubuntu instance

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging functions
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
}

# Check if running as root
if [[ $EUID -ne 0 ]]; then
    error "This script must be run as root or with sudo"
    echo "Usage: sudo ./quick_deploy.sh"
    exit 1
fi

# Print banner
clear
echo -e "${BLUE}"
cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║        N8N Quick Deployment for AWS/Ubuntu 22.04         ║
║                                                           ║
║  This script will install and configure:                 ║
║    • Docker                                               ║
║    • ngrok                                                ║
║    • n8n workflow automation                              ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
echo -e "${NC}"
echo

# Check for ngrok auth token
if [[ -z "${NGROK_AUTHTOKEN}" ]]; then
    echo -e "${YELLOW}┌─────────────────────────────────────────────────────┐${NC}"
    echo -e "${YELLOW}│  NGROK_AUTHTOKEN environment variable not set      │${NC}"
    echo -e "${YELLOW}└─────────────────────────────────────────────────────┘${NC}"
    echo
    echo "Please set your ngrok auth token:"
    echo
    echo -e "${GREEN}export NGROK_AUTHTOKEN='your_token_here'${NC}"
    echo
    echo "Get your token from: https://dashboard.ngrok.com/get-started/your-authtoken"
    echo
    echo -n "Do you want to continue without ngrok? (y/N): "
    read -r response
    if [[ ! "$response" =~ ^[Yy]$ ]]; then
        log "Deployment cancelled. Please set NGROK_AUTHTOKEN and try again."
        exit 0
    fi
    echo
fi

# Confirm deployment
echo -e "${YELLOW}This will install Docker, ngrok, and n8n on this system.${NC}"
echo -n "Continue with deployment? (Y/n): "
read -r response

if [[ "$response" =~ ^[Nn]$ ]]; then
    log "Deployment cancelled by user."
    exit 0
fi

echo
log "Starting deployment..."
echo

# Get the script directory
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Check if deploy_n8n.sh exists
if [[ ! -f "$SCRIPT_DIR/deploy_n8n.sh" ]]; then
    error "deploy_n8n.sh not found in $SCRIPT_DIR"
    exit 1
fi

# Make deploy script executable
chmod +x "$SCRIPT_DIR/deploy_n8n.sh"

# Run the main deployment script
log "Executing main deployment script..."
bash "$SCRIPT_DIR/deploy_n8n.sh"

# Check if deployment was successful
if [[ $? -eq 0 ]]; then
    echo
    echo -e "${GREEN}"
    cat << "EOF"
╔═══════════════════════════════════════════════════════════╗
║                                                           ║
║              ✓ Deployment Completed Successfully!        ║
║                                                           ║
╚═══════════════════════════════════════════════════════════╝
EOF
    echo -e "${NC}"
    echo

    # Run status check
    if [[ -f "$SCRIPT_DIR/check_status.sh" ]]; then
        chmod +x "$SCRIPT_DIR/check_status.sh"
        bash "$SCRIPT_DIR/check_status.sh"
    fi

    echo
    log "Next steps:"
    echo "  1. Access n8n using the public URL shown above"
    echo "  2. Create your admin account"
    echo "  3. Start building workflows!"
    echo
    log "Check status anytime: ./check_status.sh"
    log "Update webhook URL: ./update_n8n_webhook.sh"
    echo
else
    error "Deployment failed. Check the logs above for details."
    exit 1
fi
