FROM debian:bookworm-slim

ENV DEBIAN_FRONTEND=noninteractive
ENV HOME=/home/irssi

# Install all required packages from repositories
RUN apt-get update && apt-get install -y --no-install-recommends \
    irssi \
    proxychains4 \
    tor \
    privoxy \
    screen \
    ca-certificates \
    curl \
    dnsmasq \
    netcat-openbsd \
    && rm -rf /var/lib/apt/lists/*

# Create irssi user
RUN useradd -m -s /bin/bash irssi

# Create configuration directories
RUN mkdir -p /config/tor \
    && mkdir -p /config/privoxy \
    && mkdir -p /config/proxychains \
    && mkdir -p /config/irssi \
    && mkdir -p /home/irssi/.irssi \
    && mkdir -p /home/irssi/.config/tor \
    && chown -R irssi:irssi /home/irssi

# Copy configuration templates from new structure
COPY config/tor/torrc /config/tor/torrc
COPY config/privoxy/privoxy.conf /config/privoxy/privoxy.conf
COPY config/proxychains/proxychains.conf /config/proxychains/proxychains.conf
COPY config/irssi/irssi.conf /config/irssi/irssi.conf

# Copy entrypoint script
COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

# Copy irssi-proxychains wrapper script
COPY irssi-proxychains.sh /usr/local/bin/irssi-proxychains
RUN chmod +x /usr/local/bin/irssi-proxychains

# Create tor and privoxy state directories
RUN mkdir -p /var/run/tor \
    && mkdir -p /var/log/privoxy \
    && mkdir -p /var/log/tor \
    && mkdir -p /var/cache/privoxy \
    && chmod -R 777 /var/lib/tor \
    && chmod -R 777 /var/run/tor \
    && chmod -R 777 /var/log/tor \
    && chmod -R 777 /var/log/privoxy \
    && chmod -R 777 /var/cache/privoxy

WORKDIR /home/irssi

ENTRYPOINT ["/entrypoint.sh"]
