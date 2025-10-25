#!/bin/bash

# N8N Auto-Deployment Script for Ubuntu 22.04
# This script installs Docker, ngrok, and deploys n8n with public access

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Logging function
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

warn() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root"
        exit 1
    fi
}

# Check current port usage
check_ports() {
    log "Checking port usage..."

    if netstat -tuln | grep -q ":5678 "; then
        error "Port 5678 is already in use. Please free it before running n8n."
        exit 1
    fi

    log "Port 5678 is available for n8n"
}

# Install Docker
install_docker() {
    log "Installing Docker..."

    # Check if Docker is already installed
    if command -v docker &> /dev/null; then
        log "Docker is already installed"
        docker --version
        return
    fi

    # Update package index
    apt-get update

    # Install packages to allow apt to use a repository over HTTPS
    apt-get install -y \
        ca-certificates \
        curl \
        gnupg \
        lsb-release

    # Add Docker's official GPG key
    mkdir -p /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg

    # Set up the repository
    echo \
        "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu \
        $(lsb_release -cs) stable" | tee /etc/apt/sources.list.d/docker.list > /dev/null

    # Update package index again
    apt-get update

    # Install Docker Engine
    apt-get install -y docker-ce docker-ce-cli containerd.io docker-compose-plugin

    # Start and enable Docker
    systemctl start docker
    systemctl enable docker

    log "Docker installed successfully"
    docker --version
}

# Install ngrok
install_ngrok() {
    log "Installing ngrok..."

    # Check if ngrok is already installed
    if command -v ngrok &> /dev/null; then
        log "ngrok is already installed"
        ngrok version
        return
    fi

    # Download and install ngrok
    curl -s https://ngrok-agent.s3.amazonaws.com/ngrok.asc | tee /etc/apt/trusted.gpg.d/ngrok.asc >/dev/null
    echo "deb https://ngrok-agent.s3.amazonaws.com buster main" | tee /etc/apt/sources.list.d/ngrok.list

    apt-get update
    apt-get install -y ngrok

    log "ngrok installed successfully"
    ngrok version
}

# Configure ngrok authentication
configure_ngrok() {
    log "Configuring ngrok..."

    if [[ -z "${NGROK_AUTHTOKEN}" ]]; then
        warn "NGROK_AUTHTOKEN environment variable not set"
        warn "You'll need to run: ngrok authtoken YOUR_TOKEN_HERE"
        warn "Get your token from: https://dashboard.ngrok.com/get-started/your-authtoken"
    else
        log "Setting up ngrok authtoken..."
        ngrok authtoken "${NGROK_AUTHTOKEN}"
    fi
}

# Deploy n8n with Docker
deploy_n8n() {
    local ngrok_url="$1"

    log "Deploying n8n with Docker..."

    if [[ -z "$ngrok_url" ]]; then
        warn "No ngrok URL provided. n8n will use default webhook URL."
        warn "You can update it later using the update_n8n_webhook.sh script"
    else
        log "Using ngrok URL: $ngrok_url"
    fi

    # Create n8n data directory
    mkdir -p /root/.n8n

    # Stop existing n8n container if running
    if docker ps -a | grep -q "n8n-container"; then
        log "Stopping existing n8n container..."
        docker stop n8n-container 2>/dev/null || true
        docker rm n8n-container 2>/dev/null || true
    fi

    # Build docker run command
    local docker_cmd="docker run -d \
        --name n8n-container \
        --restart unless-stopped \
        -p 5678:5678 \
        -v /root/.n8n:/home/node/.n8n \
        -e N8N_HOST=\"0.0.0.0\" \
        -e N8N_PORT=5678 \
        -e N8N_PROTOCOL=http \
        -e N8N_RUNNERS_ENABLED=true \
        -e N8N_BLOCK_ENV_ACCESS_IN_NODE=false \
        -e EXECUTIONS_DATA_PRUNE=true \
        -e EXECUTIONS_DATA_MAX_AGE=168 \
        -e DB_SQLITE_POOL_SIZE=10"

    # Add webhook URL if provided
    if [[ -n "$ngrok_url" ]]; then
        docker_cmd="$docker_cmd \
        -e WEBHOOK_URL=\"$ngrok_url\" \
        -e N8N_EDITOR_BASE_URL=\"$ngrok_url\""
    fi

    docker_cmd="$docker_cmd n8nio/n8n"

    # Run n8n container
    eval "$docker_cmd"

    log "n8n container started successfully"

    # Wait for n8n to start
    log "Waiting for n8n to start..."
    sleep 10

    # Check if n8n is running
    if docker ps | grep -q "n8n-container"; then
        log "n8n is running on port 5678"
    else
        error "Failed to start n8n container"
        exit 1
    fi
}

# Start ngrok tunnel and return the URL
start_ngrok() {
    log "Starting ngrok tunnel..."

    # Kill existing ngrok processes
    pkill ngrok 2>/dev/null || true
    sleep 2

    # Start ngrok in background
    ngrok http 5678 --log=stdout > /tmp/ngrok.log 2>&1 &

    # Wait for ngrok to start
    sleep 5

    # Get ngrok public URL
    local ngrok_url=""
    for i in {1..10}; do
        ngrok_url=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -o '"public_url":"https://[^"]*"' | grep -o 'https://[^"]*' | head -1)
        if [[ -n "$ngrok_url" ]]; then
            break
        fi
        sleep 2
    done

    if [[ -n "$ngrok_url" ]]; then
        log "ngrok tunnel started successfully!"
        log "Public URL: $ngrok_url"
        echo "$ngrok_url"
        return 0
    else
        error "Failed to get ngrok public URL"
        error "Check ngrok logs: tail -f /tmp/ngrok.log"
        return 1
    fi
}

# Show status
show_status() {
    echo
    log "=== Deployment Status ==="

    # Docker status
    if command -v docker &> /dev/null; then
        echo -e "${GREEN}✓ Docker: $(docker --version)${NC}"
    else
        echo -e "${RED}✗ Docker: Not installed${NC}"
    fi

    # ngrok status
    if command -v ngrok &> /dev/null; then
        echo -e "${GREEN}✓ ngrok: $(ngrok version | head -1)${NC}"
    else
        echo -e "${RED}✗ ngrok: Not installed${NC}"
    fi

    # n8n container status
    if docker ps | grep -q "n8n-container"; then
        echo -e "${GREEN}✓ n8n: Running on port 5678${NC}"
    else
        echo -e "${RED}✗ n8n: Not running${NC}"
    fi

    # ngrok tunnel status
    local tunnel_url=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -o 'https://[^"]*\.ngrok-free\.app' | head -1)
    if [[ -n "$tunnel_url" ]]; then
        echo -e "${GREEN}✓ Public URL: $tunnel_url${NC}"
    else
        echo -e "${RED}✗ ngrok tunnel: Not active${NC}"
    fi

    echo
    log "=== Next Steps ==="
    echo "1. If ngrok authtoken not set, run: ngrok authtoken YOUR_TOKEN"
    echo "2. Visit your public URL to access n8n"
    echo "3. Set up your n8n admin account"
    echo
}

# Main execution
main() {
    log "Starting n8n deployment process..."

    check_root
    install_docker
    install_ngrok
    configure_ngrok

    # Start ngrok first to get the public URL
    log "Starting ngrok to get public URL..."
    local ngrok_url=$(start_ngrok)

    if [[ -z "$ngrok_url" ]]; then
        warn "Could not get ngrok URL, deploying n8n without webhook URL"
        warn "You can update it later with: /root/update_n8n_webhook.sh"
    fi

    # Deploy n8n with the ngrok URL
    deploy_n8n "$ngrok_url"

    show_status

    log "Deployment completed!"

    if [[ -n "$ngrok_url" ]]; then
        echo
        log "=== n8n OAuth2 Callback URL ==="
        echo "Use this URL for OAuth2 integrations:"
        echo "${ngrok_url}/rest/oauth2-credential/callback"
        echo
    fi
}

# Run main function if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi