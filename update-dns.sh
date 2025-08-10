#!/bin/bash
set -e

# Check for required environment variables
if [ -z "$GODADDY_KEY" ] || [ -z "$GODADDY_SECRET" ] || [ -z "$DOMAIN" ] || [ -z "$RECORD_NAME" ]; then
  echo "Error: Missing required environment variables (GODADDY_KEY, GODADDY_SECRET, DOMAIN, RECORD_NAME)"
  exit 1
fi

# Default values
RECORD_TYPE="${RECORD_TYPE:-A}"
TTL="${TTL:-600}"
CHECK_INTERVAL="${CHECK_INTERVAL:-300}" # Sleep interval in seconds (default: 5 minutes)
IP_FILE="/tmp/last_ip.txt"

# Convert comma-separated RECORD_NAME into an array
IFS=',' read -ra RECORD_NAMES <<< "$RECORD_NAME"

# List of IP detection services (all return plain IP)
IP_SERVICES=(
  "https://checkip.amazonaws.com/"
  "https://api.ipify.org"
  "https://ifconfig.me/ip"
  "https://ipinfo.io/ip"
)

# Function to get current public IP
get_public_ip() {
  for service in "${IP_SERVICES[@]}"; do
    ip=$(curl -s "$service")
    # Validate IP (basic check for IPv4)
    if echo "$ip" | grep -E '^[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3}$' >/dev/null; then
      echo "$ip"
      return 0
    fi
    echo "$(date): Failed to fetch valid IP from $service, trying next service..."
  done
  echo "$(date): Error: All IP services failed"
  return 1
}

# Function to update GoDaddy DNS record for each RECORD_NAME
update_dns() {
  local new_ip=$1
  local success=0
  for record_name in "${RECORD_NAMES[@]}"; do
    response=$(curl -s -X PUT "https://api.godaddy.com/v1/domains/${DOMAIN}/records/${RECORD_TYPE}/${record_name}" \
      -H "Authorization: sso-key ${GODADDY_KEY}:${GODADDY_SECRET}" \
      -H "Content-Type: application/json" \
      -d "[{\"data\": \"${new_ip}\", \"ttl\": ${TTL}}]")

    if [ -z "$response" ]; then
      echo "$(date): DNS record updated successfully for ${record_name}.${DOMAIN} to ${new_ip}"
      success=1
    else
      echo "$(date): Error updating DNS record for ${record_name}.${DOMAIN}: $response"
    fi
  done
  # Update IP file only if at least one update succeeded
  if [ $success -eq 1 ]; then
    echo "$new_ip" > "$IP_FILE"
    return 0
  else
    return 1
  fi
}

# Main loop
echo "$(date): Starting DNS update service for domain ${DOMAIN}"
while true; do
  current_ip=$(get_public_ip) || {
    echo "$(date): Retrying in $CHECK_INTERVAL seconds..."
    sleep "$CHECK_INTERVAL"
    continue
  }

  # Trim whitespace from IP
  current_ip=$(echo "$current_ip" | tr -d '[:space:]')

  # Check if IP has changed
  last_ip=""
  [ -f "$IP_FILE" ] && last_ip=$(cat "$IP_FILE")

  if [ "$current_ip" != "$last_ip" ]; then
    echo "$(date): Public IP changed to $current_ip"
    update_dns "$current_ip" || {
      echo "$(date): Retrying in $CHECK_INTERVAL seconds..."
      sleep "$CHECK_INTERVAL"
      continue
    }
  else
    echo "$(date): No IP change detected (current: $current_ip)"
  fi

  sleep "$CHECK_INTERVAL"
done