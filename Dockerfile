# Use lightweight Alpine base image
FROM alpine:latest

# Install curl
RUN apk add --no-cache bash curl

# Copy the script into the container and convert line endings
COPY update-dns.sh /update-dns.sh

# Set the entrypoint to the script
ENTRYPOINT ["/update-dns.sh"]