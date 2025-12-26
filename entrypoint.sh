#!/bin/bash

# Simplified Irssi + Tor + Privoxy + Proxychains entrypoint
# This script starts all services and provides an interactive bash shell
# User can manually run: irssi-proxychains to start irssi behind the proxy chain

# Don't exit on errors - let services continue
set +e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

# Create necessary directories with proper permissions
mkdir -p /home/irssi/.irssi
mkdir -p /home/irssi/.config/tor
mkdir -p /var/lib/tor
mkdir -p /var/run/tor
mkdir -p /var/log/tor
mkdir -p /var/log/privoxy
mkdir -p /var/cache/privoxy

# Fix permissions for root-created directories - make them world accessible for now
chmod -R 777 /var/lib/tor 2>/dev/null || true
chmod -R 777 /var/run/tor 2>/dev/null || true
chmod -R 755 /var/log/tor 2>/dev/null || true
chmod -R 755 /var/log/privoxy 2>/dev/null || true
chmod -R 755 /var/cache/privoxy 2>/dev/null || true

# Set proper user ownership for irssi home
chown -R irssi:irssi /home/irssi 2>/dev/null || true

# Ensure /etc/tor is readable
chmod 755 /etc/tor 2>/dev/null || true

log_header "Starting Irssi Tor Stack"

# Configure and start Tor
log_info "Configuring Tor..."
cp /config/tor/torrc /etc/tor/torrc
chmod 644 /etc/tor/torrc
chown debian-tor:debian-tor /etc/tor/torrc

log_info "Starting Tor service..."
# Run Tor directly - permissions already fixed above
tor -f /etc/tor/torrc > /var/log/tor/notices.log 2>&1 &
TOR_PID=$!
log_info "Tor PID: $TOR_PID"

log_info "Waiting for Tor to be ready on port 9050 (this may take up to 120 seconds)..."
TIMEOUT=120
ELAPSED=0
while [ $ELAPSED -lt $TIMEOUT ]; do
    if nc -z 127.0.0.1 9050 2>/dev/null; then
        log_info "✓ Tor is ready!"
        break
    fi
    if [ $((ELAPSED % 10)) -eq 0 ] && [ $ELAPSED -ne 0 ]; then
        log_info "Still waiting for Tor... ($ELAPSED/${TIMEOUT}s)"
    fi
    if [ $ELAPSED -eq $((TIMEOUT - 1)) ]; then
        log_warn "Tor startup timeout after $TIMEOUT seconds. Checking logs..."
        log_warn "Last Tor log entries:"
        tail -5 /var/log/tor/notices.log 2>/dev/null || echo "No logs available"
    fi
    sleep 1
    ELAPSED=$((ELAPSED + 1))
done

# Configure and start Privoxy
log_info "Configuring Privoxy..."
cp /config/privoxy/privoxy.conf /etc/privoxy/config

log_info "Starting Privoxy service..."
privoxy --pidfile /var/run/privoxy.pid /etc/privoxy/config > /var/log/privoxy/privoxy.log 2>&1 &
PRIVOXY_PID=$!
log_info "Privoxy PID: $PRIVOXY_PID"

log_info "Waiting for Privoxy to be ready on port 8118..."
for i in {1..10}; do
    if nc -z 127.0.0.1 8118 2>/dev/null; then
        log_info "✓ Privoxy is ready!"
        break
    fi
    if [ $i -eq 10 ]; then
        log_warn "Privoxy may not be ready yet, but continuing anyway"
    fi
    sleep 1
done

# Configure Proxychains
log_info "Configuring Proxychains..."
mkdir -p /etc/proxychains4
cp /config/proxychains/proxychains.conf /etc/proxychains4/proxychains.conf
chmod 644 /etc/proxychains4/proxychains.conf

# Also update the system proxychains config as default
cp /config/proxychains/proxychains.conf /etc/proxychains4.conf
chmod 644 /etc/proxychains4.conf

log_info "✓ Proxychains configuration ready"

# Configure Irssi
log_info "Configuring Irssi..."
if [ ! -f /home/irssi/.irssi/config ]; then
    log_info "Creating default irssi configuration"
    cp /config/irssi/irssi.conf /home/irssi/.irssi/config
else
    log_info "Using existing irssi configuration"
fi

mkdir -p /home/irssi/.irssi/scripts
chown -R irssi:irssi /home/irssi/.irssi

log_header "All Services Started"
log_info ""
log_info "Tor SOCKS5 port: 127.0.0.1:9050"
log_info "Privoxy HTTP port: 127.0.0.1:8118"
log_info "Proxychains: Configured and ready"
log_info ""
log_info "Complete proxy chain: IRC Client -> Proxychains -> Privoxy -> Tor"
log_info ""
log_info "To start irssi behind Tor anonymity, run:"
log_info "  irssi-proxychains"
log_info ""
log_info "For testing, you can run:"
log_info "  proxychains4 -q curl https://icanhazip.com"
log_info ""

# Start interactive bash shell
# If arguments are provided, run them; otherwise just start bash
if [ $# -gt 0 ]; then
    # Run the provided command in bash
    bash -c "$*"
else
    # No command provided, start interactive bash
    exec /bin/bash
fi
