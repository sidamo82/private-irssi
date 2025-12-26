#!/bin/bash
# Wrapper script to run irssi behind Tor via Privoxy and Proxychains
# Proxy chain: irssi -> proxychains -> privoxy (port 8118) -> tor (port 9050)

# Ensure proxychains config is accessible
if [ ! -f /etc/proxychains4.conf ]; then
    echo "Error: Proxychains configuration not found at /etc/proxychains4.conf"
    exit 1
fi

# Run irssi with proxychains
# proxychains4 will intercept socket calls and route them through privoxy
exec proxychains4 irssi "$@"

