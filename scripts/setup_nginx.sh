#!/usr/bin/env bash

set -euo pipefail

NGINX_AVAILABLE="/etc/nginx/sites-available"
NGINX_ENABLED="/etc/nginx/sites-enabled"

CONFIG_NAME="loadbalancer.conf"

echo "========================================"
echo " Phase 4 - Nginx Reverse Proxy & Load Balancer"
echo "========================================"
echo

#---------------------------------------------------
# Install Nginx
#---------------------------------------------------

echo "[1/6] Installing Nginx..."

sudo apt update
sudo apt install -y nginx

echo

#---------------------------------------------------
# Backup default config
#---------------------------------------------------

echo "[2/6] Backing up default configuration..."

if [ ! -f "${NGINX_AVAILABLE}/default.bak" ]; then
    sudo cp "${NGINX_AVAILABLE}/default" "${NGINX_AVAILABLE}/default.bak"
    echo "Backup created."
else
    echo "Backup already exists."
fi

echo

#---------------------------------------------------
# Create Load Balancer Config
#---------------------------------------------------

echo "[3/6] Creating load balancer configuration..."

sudo tee "${NGINX_AVAILABLE}/${CONFIG_NAME}" >/dev/null <<'EOF'
upstream backend_pool {
    server 192.168.100.10:8080;
    server 192.168.100.20:8080;
}

server {
    listen 8888;

    location / {
        proxy_pass http://backend_pool;

        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

echo

#---------------------------------------------------
# Enable Site
#---------------------------------------------------

echo "[4/6] Enabling site..."

if [ ! -L "${NGINX_ENABLED}/${CONFIG_NAME}" ]; then
    sudo ln -s "${NGINX_AVAILABLE}/${CONFIG_NAME}" "${NGINX_ENABLED}/${CONFIG_NAME}"
fi

sudo rm -f "${NGINX_ENABLED}/default"

echo

#---------------------------------------------------
# Validate & Reload
#---------------------------------------------------

echo "[5/6] Testing Nginx configuration..."

sudo nginx -t

echo
echo "Reloading Nginx..."

sudo systemctl reload nginx

echo

#---------------------------------------------------
# Test Load Balancing
#---------------------------------------------------

echo "[6/6] Sending requests through the load balancer..."
echo

for i in {1..10}; do
    printf "Request %2d -> " "$i"
    curl -s http://localhost:8888
    echo
done

echo
echo "========================================"
echo "Nginx Load Balancer Ready!"
echo
echo "Client"
echo "   │"
echo "   ▼"
echo "localhost:8888"
echo "   │"
echo "   ▼"
echo "Nginx Reverse Proxy"
echo "   │"
echo "   ├────► 192.168.100.10:8080 (Alpha)"
echo "   │"
echo "   └────► 192.168.100.20:8080 (Beta)"
echo
echo "Refresh or curl repeatedly to observe"
echo "round-robin load balancing."
echo "========================================"
