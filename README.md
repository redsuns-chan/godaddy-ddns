# GoDaddy DNS Updater

## Description

This project provides a lightweight, Docker-deployable Bash script for automatically updating DNS records on GoDaddy. It fetches the host's public IP address from multiple reliable sources and updates the specified A records (or other types) only when the IP changes. This is useful for dynamic DNS (DDNS) setups, such as pointing subdomains to a home server with a changing public IP.

Key features:
- Runs in the background as a Docker container with periodic checks (default: every 5 minutes).
- Supports updating multiple subdomains simultaneously (e.g., `home.example.com` and `www.example.com`).
- Uses fallback IP detection services to avoid reliance on a single provider.
- Secure: API credentials are passed via environment variables (no hardcoding).
- Lightweight: Based on Alpine Linux (~7MB image size) and Bash with `curl`.

The script uses the GoDaddy API to update DNS records and public IP APIs like AWS Check IP, ipify, ifconfig.me, and ipinfo.io.

## Required Parameters

The script requires environment variables to configure the GoDaddy API, domain, and update settings. These can be set directly in the `docker run` command or via a `.env` file.

| Variable          | Description                                                                 | Required | Default    | Example                  |
|-------------------|-----------------------------------------------------------------------------|----------|------------|--------------------------|
| `GODADDY_KEY`    | GoDaddy API key.                                                            | Yes     | N/A       | `your_api_key`          |
| `GODADDY_SECRET` | GoDaddy API secret.                                                         | Yes     | N/A       | `your_api_secret`       |
| `DOMAIN`         | The root domain to update (e.g., `example.com`).                            | Yes     | N/A       | `example.com`           |
| `RECORD_NAME`    | Comma-separated list of record names (subdomains or `@` for root).          | No     | `@`       | `home,www` (updates `home.example.com` and `www.example.com`) |
| `RECORD_TYPE`    | DNS record type.                                                            | No      | `A`       | `A` (for IPv4) or `AAAA` (for IPv6) |
| `TTL`            | Time-to-live for the DNS record (in seconds).                               | No      | `600`     | `600`                   |
| `CHECK_INTERVAL` | Interval between IP checks (in seconds).                                    | No      | `300`     | `300` (5 minutes)       |

**Notes**:
- For the root domain, use `RECORD_NAME=@`.
- Ensure your GoDaddy API key has permissions for DNS updates.
- IPv6 support: Set `RECORD_TYPE=AAAA` and ensure IP services return IPv6 (may require script adjustments for validation).

## Installation Steps

### Prerequisites
- Docker installed on your host machine (e.g., your PC).
- A GoDaddy account with API key and secret (generate at [developer.godaddy.com](https://developer.godaddy.com/keys)).
- Basic command-line knowledge.

### Step 1: Clone the Repository and Set Up Environment Variables
Clone this repository to your local machine:
```
git clone https://github.com/RedSuns/godaddy-ddns.git
cd godaddy-ddns
``` 

Create a `.env` file in the project directory to configure the required environment variables.  
Then use the `example.env` file provided in the repository as a template to update the values in `.env` with your actual GoDaddy API credentials and desired settings.

### Step 2: Build the Docker Image
Navigate to the project directory and run:
```
docker build -t godaddy-ddns .
```

This builds a lightweight image named `godaddy-ddns`.

### Step 3: Run the Docker Container
Run the container in detached mode (background) using the `.env` file:
```
docker run -d --name godaddy-ddns --env-file .env godaddy-ddns
```

- Alternatively, pass variables directly (without `.env`):
  ```
  docker run -d --name dns-updater \
    -e GODADDY_KEY="your_api_key" \
    -e GODADDY_SECRET="your_api_secret" \
    -e DOMAIN="example.com" \
    -e RECORD_NAME="home,www" \
    godaddy-ddns
  ```

The container will start checking and updating DNS records periodically.

### Step 4: Monitor and Manage
- View logs:
  ```
  docker logs dns-updater
  ```
- Stop the container:
  ```
  docker stop dns-updater
  ```
- Restart:
  ```
  docker start dns-updater
  ```
- Remove (if needed):
  ```
  docker rm dns-updater
  ```

### Troubleshooting
- **API Errors**: Check logs for GoDaddy API responses. Verify credentials and domain ownership.
- **IP Fetch Failures**: The script uses multiple services; if all fail, ensure internet access.
- **Persistence**: The last IP is stored in `/tmp/last_ip.txt` (resets on container restart). For persistence, add a volume: `-v /path/to/storage:/tmp`.
- **Testing Locally**: Run the script outside Docker:
  ```
  export GODADDY_KEY="your_api_key"
  export GODADDY_SECRET="your_api_secret"
  export DOMAIN="your_domain_here"
  ./update-dns.sh
  ```

## License
This project is open-source and licensed under the Apache License 2.0. You can find the full license text in the LICENSE file included in this repository.

For questions or contributions, contact redsunschan@gmail.com.
