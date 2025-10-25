#!/bin/bash

# N8N Webhook URL Update Script
# This script updates n8n's webhook URL when ngrok URL changes
# Usage: ./update_n8n_webhook.sh [optional_ngrok_url]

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

warn() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
}

info() {
    echo -e "${BLUE}[INFO] $1${NC}"
}

# Get current ngrok URL
get_ngrok_url() {
    local ngrok_url=""

    # Try to get URL from ngrok API
    for i in {1..5}; do
        ngrok_url=$(curl -s http://127.0.0.1:4040/api/tunnels 2>/dev/null | grep -o '"public_url":"https://[^"]*"' | grep -o 'https://[^"]*' | head -1)
        if [[ -n "$ngrok_url" ]]; then
            break
        fi
        sleep 1
    done

    echo "$ngrok_url"
}

# Check if ngrok is running
check_ngrok() {
    if ! pgrep -x "ngrok" > /dev/null; then
        error "ngrok is not running!"
        error "Please start ngrok first: ngrok http 5678 --log=stdout &"
        exit 1
    fi
    log "ngrok is running"
}

# Check if n8n container exists
check_n8n() {
    if ! docker ps -a | grep -q "n8n-container"; then
        error "n8n container not found!"
        error "Please deploy n8n first: /root/deploy_n8n.sh"
        exit 1
    fi
    log "n8n container found"
}

# Update n8n webhook URL
update_webhook() {
    local ngrok_url="$1"

    if [[ -z "$ngrok_url" ]]; then
        error "No ngrok URL provided"
        exit 1
    fi

    log "Updating n8n webhook URL to: $ngrok_url"

    # Stop the current container
    log "Stopping n8n container..."
    docker stop n8n-container > /dev/null 2>&1

    # Remove the container
    log "Removing old n8n container..."
    docker rm n8n-container > /dev/null 2>&1

    # Start new container with updated webhook URL
    log "Starting n8n with new webhook URL..."
    docker run -d \
        --name n8n-container \
        --restart unless-stopped \
        -p 5678:5678 \
        -v /root/.n8n:/home/node/.n8n \
        -e N8N_HOST="0.0.0.0" \
        -e N8N_PORT=5678 \
        -e N8N_PROTOCOL=http \
        -e WEBHOOK_URL="$ngrok_url" \
        -e N8N_EDITOR_BASE_URL="$ngrok_url" \
        -e N8N_RUNNERS_ENABLED=true \
        -e N8N_BLOCK_ENV_ACCESS_IN_NODE=false \
        -e EXECUTIONS_DATA_PRUNE=true \
        -e EXECUTIONS_DATA_MAX_AGE=168 \
        -e DB_SQLITE_POOL_SIZE=10 \
        n8nio/n8n > /dev/null 2>&1

    # Wait for n8n to start
    log "Waiting for n8n to start..."
    sleep 8

    # Verify n8n is running
    if docker ps | grep -q "n8n-container"; then
        log "n8n container restarted successfully!"
    else
        error "Failed to restart n8n container"
        error "Check logs: docker logs n8n-container"
        exit 1
    fi
}

# Show final status
show_status() {
    local ngrok_url="$1"

    echo
    log "=== Update Complete ==="
    echo
    info "n8n Public URL: $ngrok_url"
    echo
    info "OAuth2 Callback URL:"
    echo -e "${BLUE}${ngrok_url}/rest/oauth2-credential/callback${NC}"
    echo
    info "Webhook URL:"
    echo -e "${BLUE}${ngrok_url}/webhook/[your-webhook-path]${NC}"
    echo
    log "You can now use these URLs in your OAuth2 and webhook integrations!"
    echo
}

# Main execution
main() {
    log "Starting n8n webhook URL update..."
    echo

    # Check prerequisites
    check_ngrok
    check_n8n

    # Get ngrok URL (from parameter or auto-detect)
    local ngrok_url="$1"

    if [[ -z "$ngrok_url" ]]; then
        log "Auto-detecting ngrok URL..."
        ngrok_url=$(get_ngrok_url)
    fi

    if [[ -z "$ngrok_url" ]]; then
        error "Could not detect ngrok URL!"
        error "Please provide the URL manually:"
        error "./update_n8n_webhook.sh https://your-domain.ngrok-free.dev"
        exit 1
    fi

    # Validate URL format
    if [[ ! "$ngrok_url" =~ ^https:// ]]; then
        error "Invalid URL format. Must start with https://"
        error "Example: https://your-domain.ngrok-free.dev"
        exit 1
    fi

    # Update the webhook URL
    update_webhook "$ngrok_url"

    # Show status
    show_status "$ngrok_url"

    log "Update completed successfully!"
}

# Run main function
main "$@"
