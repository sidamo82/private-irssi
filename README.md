# Irssi with Tor, Privoxy, and Proxychains

A streamlined Docker setup for running **irssi** IRC client with anonymous browsing through Tor, using Privoxy and Proxychains to route all IRC connections through an anonymity chain.

## Architecture

```
┌──────────────────────────────────────────────┐
│         Irssi IRC Client                     │
│  (run with: irssi-proxychains)               │
└────────────────┬─────────────────────────────┘
                 │
                 ↓ (Proxychains + LD_PRELOAD)
┌──────────────────────────────────────────────┐
│         Tor (SOCKS5 Port 9050)               │
│  (anonymity network)                         │
└────────────────┬─────────────────────────────┘
                 │
                 ↓
         Internet (anonymized)
```

## Features

- **Irssi** - Lightweight, scriptable IRC client with full Perl support
- **Tor** - Anonymity network with automatic circuit management
- **Privoxy** - HTTP/HTTPS proxy (included for future expansion)
- **Proxychains** - Intercepts socket calls to route through Tor
- **Simple Setup** - No complex options or modes
- **Interactive Shell** - Bash shell with all services running
- **Pre-built Wrapper** - Easy command to start irssi through proxychains
- **Docker Compose** - Optional easy multi-container management

## Prerequisites

- Docker installed
- For Windows: Docker Desktop for Windows

## Quick Start

### Build the image

```bash
docker build -t private-irssi .
```

### Run the container

```bash
docker run -it --rm private-irssi
```

This will start all services (Tor, Privoxy, Proxychains) and drop you to an interactive bash shell. All services run in the background.

### Start Irssi with Tor anonymity

From inside the bash shell, simply run:

```bash
irssi-proxychains
```

This starts irssi with all connections routed through Tor.

## Usage Workflow

**Step 1: Start the container**

```bash
docker run -it --rm private-irssi
```

**Step 2: Wait for services to initialize** (you'll see green [INFO] messages)

**Step 3: Start irssi behind Tor**

```bash
irssi-proxychains
```

**Step 4: In irssi, connect to an IRC server**

```
/connect irc.libera.chat
/join #channel
```

**Step 5: Check your public IP through Tor**

```
/eval exec -o curl https://icanhazip.com
```

This will show your IP address as seen through the Tor network (different from your real IP).

**Step 6: Exit irssi**

```
/quit
```

## Configuration

### Default Configurations

All configurations are pre-set and ready to use. They're located in the `config/` directory:

- `config/tor/torrc` - Tor settings (SOCKS5 port 9050)
- `config/privoxy/privoxy.conf` - Privoxy settings (port 8118)
- `config/proxychains/proxychains.conf` - Proxychains routing rules
- `config/irssi/irssi.conf` - Irssi server and channel configuration

### Customize Irssi Configuration

**Option 1: Mount your own config directory**

```bash
docker run -it --rm \
  -v /path/to/your/irssi/config:/home/irssi/.irssi/config \
  private-irssi
```

**Option 2: Edit config inside container**

The irssi configuration is persistent if you mount a volume:

```bash
docker run -it --rm \
  -v irssi-data:/home/irssi/.irssi \
  private-irssi
```

Then edit `~/.irssi/config` from inside bash and use `irssi-proxychains` to run irssi with your settings.

## Docker Compose

Optionally, you can use docker-compose for easier management:

**docker-compose.yml:**

```yaml
version: '3.8'

services:
  irssi:
    build: .
    container_name: private-irssi
    stdin_open: true
    tty: true
    volumes:
      - irssi-data:/home/irssi/.irssi
    environment:
      - TERM=xterm-256color

volumes:
  irssi-data:
```

**Start with docker-compose:**

```bash
docker-compose up -d
docker-compose exec irssi bash
```

Inside the shell:

```bash
irssi-proxychains
```

## Bash Commands for Testing/Debugging

Once inside the container bash, you can use these commands:

### Test Tor connectivity

```bash
# Check if Tor is accessible
nc -zv 127.0.0.1 9050

# Get your IP through Tor (should be different from your real IP)
proxychains4 -q curl https://icanhazip.com

# Compare with your real IP (will fail through Tor, that's normal)
curl https://icanhazip.com
```

### View service logs

```bash
# Tor logs
tail -f /var/log/tor/notices.log

# Privoxy logs
tail -f /var/log/privoxy/privoxy.log

# Proxychains debug (test a connection)
proxychains4 curl https://example.com
```

### Test IRC connectivity

```bash
# Connect to an IRC server through Tor
proxychains4 nc irc.libera.chat 6667
```

### Irssi data

```bash
# View irssi config
cat ~/.irssi/config

# View irssi data directory
ls -la ~/.irssi/

# View channel logs (if configured)
ls -la ~/.irssi/logs/
```

## Irssi Commands for Checking Anonymity

Inside irssi, check your IP through Tor:

```
/eval exec -o curl https://icanhazip.com
```

This displays your Tor exit node IP in irssi output. Compare it with:

```bash
# From container bash (without irssi-proxychains)
curl https://icanhazip.com
```

Or use a dedicated irssi script:

```
/script load
/exec -o curl https://icanhazip.com
```

## Troubleshooting

### Container fails to start

Check the Docker logs:

```bash
docker logs <container-id>
```

### Tor won't start

Check Tor logs from inside bash:

```bash
tail -f /var/log/tor/notices.log
```

Common issues:
- Port 9050 already in use
- Check Tor configuration syntax

### Irssi says "no valid proxy found"

This happens if you try to run `irssi` directly instead of `irssi-proxychains`. Always use:

```bash
irssi-proxychains
```

### Can't connect to IRC servers

**From bash, test the connection first:**

```bash
proxychains4 nc irc.libera.chat 6667
```

If that works, then from inside irssi use:

```
/connect irc.libera.chat
```

And ensure proxychains is enabled (which it is via the wrapper).

### Need direct access without proxychains

You can run plain irssi (without Tor) from bash:

```bash
irssi
```

This connects directly without anonymity, useful for testing configuration.

## File Locations (Inside Container)

| Path | Purpose |
|------|---------|
| `/home/irssi/.irssi/config` | Irssi configuration |
| `/home/irssi/.irssi/logs/` | IRC channel logs |
| `/home/irssi/.irssi/scripts/` | Irssi Perl scripts |
| `/home/irssi/.proxychains.conf` | Proxychains config |
| `/etc/tor/torrc` | Active Tor config |
| `/etc/privoxy/config` | Active Privoxy config |
| `/var/lib/tor/` | Tor data and circuits |
| `/var/log/tor/` | Tor logs |
| `/var/log/privoxy/` | Privoxy logs |
| `/config/tor/` | Tor config templates |
| `/config/privoxy/` | Privoxy config templates |
| `/config/proxychains/` | Proxychains config templates |
| `/config/irssi/` | Irssi config templates |

## Security Considerations

1. **Process isolation** - Irssi runs as the 'irssi' user, not root
2. **Service isolation** - Each service has its own configuration
3. **Minimal image** - Only essential packages installed
4. **Tor anonymity** - Provides IRC-level anonymity only
5. **Keep updated** - Rebuild regularly: `docker build --no-cache -t private-irssi .`

⚠️ **Important Security Notes:**

- This setup provides IRC-level anonymity only
- Understand Tor's limitations and legal implications
- Use HTTPS IRC servers (port 6697) when available
- Never share files via DCC while using Tor
- Be aware of timezone/language-based identification
- Tor circuits may drop; irssi will reconnect automatically

## References

- [Irssi Documentation](https://irssi.org/documentation/)
- [Tor Project](https://www.torproject.org/)
- [Proxychains GitHub](https://github.com/rofl0r/proxychains-ng)
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)

## License

This Docker configuration is provided as-is. Tor, Privoxy, Proxychains, and Irssi have their own licenses.
