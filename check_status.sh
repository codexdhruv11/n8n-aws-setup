#!/bin/bash

# N8N Status Checker Script
# Quick status overview of n8n and ngrok services

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Print header
echo
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   N8N Deployment Status Check${NC}"
echo -e "${BLUE}========================================${NC}"
echo

# Check Docker
echo -n "Docker: "
if command -v docker &> /dev/null; then
    echo -e "${GREEN}✓ Installed${NC} ($(docker --version | cut -d' ' -f3 | tr -d ','))"
else
    echo -e "${RED}✗ Not installed${NC}"
fi

# Check ngrok
echo -n "ngrok: "
if command -v ngrok &> /dev/null; then
    echo -e "${GREEN}✓ Installed${NC} ($(ngrok version 2>&1 | head -1 | cut -d' ' -f3))"
else
    echo -e "${RED}✗ Not installed${NC}"
fi

echo

# Check n8n container
echo -n "n8n Container: "
if docker ps | grep -q "n8n-container"; then
    status=$(docker ps --filter "name=n8n-container" --format "{{.Status}}")
    echo -e "${GREEN}✓ Running${NC} ($status)"
else
    if docker ps -a | grep -q "n8n-container"; then
        echo -e "${YELLOW}⚠ Stopped${NC}"
    else
        echo -e "${RED}✗ Not found${NC}"
    fi
fi

# Check ngrok tunnel
echo -n "ngrok Tunnel: "
if pgrep -x "ngrok" > /dev/null; then
    ngrok_url=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -o '"public_url":"https://[^"]*"' | grep -o 'https://[^"]*' | head -1)
    if [[ -n "$ngrok_url" ]]; then
        echo -e "${GREEN}✓ Active${NC}"
    else
        echo -e "${YELLOW}⚠ Running but no URL${NC}"
    fi
else
    echo -e "${RED}✗ Not running${NC}"
fi

echo

# Show URLs if everything is running
if docker ps | grep -q "n8n-container" && pgrep -x "ngrok" > /dev/null; then
    ngrok_url=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -o '"public_url":"https://[^"]*"' | grep -o 'https://[^"]*' | head -1)

    if [[ -n "$ngrok_url" ]]; then
        echo -e "${BLUE}========================================${NC}"
        echo -e "${BLUE}   Access URLs${NC}"
        echo -e "${BLUE}========================================${NC}"
        echo
        echo -e "Public URL:       ${GREEN}$ngrok_url${NC}"
        echo -e "OAuth2 Callback:  ${GREEN}${ngrok_url}/rest/oauth2-credential/callback${NC}"
        echo -e "Webhook URL:      ${GREEN}${ngrok_url}/webhook/[path]${NC}"
        echo
    fi
fi

# Check n8n webhook configuration
if docker ps | grep -q "n8n-container"; then
    webhook_url=$(docker inspect n8n-container --format='{{range .Config.Env}}{{println .}}{{end}}' | grep "^WEBHOOK_URL=" | cut -d'=' -f2)

    if [[ -n "$webhook_url" ]]; then
        echo -e "${BLUE}========================================${NC}"
        echo -e "${BLUE}   N8N Configuration${NC}"
        echo -e "${BLUE}========================================${NC}"
        echo
        echo -e "Configured Webhook URL: ${GREEN}$webhook_url${NC}"
        echo
    fi
fi

# Show quick help
echo -e "${BLUE}========================================${NC}"
echo -e "${BLUE}   Quick Commands${NC}"
echo -e "${BLUE}========================================${NC}"
echo
echo "View n8n logs:        docker logs n8n-container -f"
echo "View ngrok logs:      tail -f /tmp/ngrok.log"
echo "Restart n8n:          docker restart n8n-container"
echo "Update webhook:       ./update_n8n_webhook.sh"
echo

# Exit status
if docker ps | grep -q "n8n-container" && pgrep -x "ngrok" > /dev/null; then
    echo -e "${GREEN}✓ All systems operational${NC}"
    echo
    exit 0
else
    echo -e "${YELLOW}⚠ Some services are not running${NC}"
    echo
    exit 1
fi
