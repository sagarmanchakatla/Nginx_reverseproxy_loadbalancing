#!/usr/bin/env bash

set -euo pipefail

ALPHA_NS="alpha"
BETA_NS="beta"

ALPHA_IP="192.168.100.10"
BETA_IP="192.168.100.20"

ALPHA_DIR="/srv/alpha"
BETA_DIR="/srv/beta"

PORT=8080

echo "========================================"
echo " Phase 3 - Web Services"
echo "========================================"
echo

#---------------------------------------------------
# Create web directories
#---------------------------------------------------

echo "[1/6] Creating web directories..."

sudo mkdir -p "$ALPHA_DIR" "$BETA_DIR"

echo "Hello from ALPHA - $ALPHA_IP" | sudo tee "$ALPHA_DIR/index.html" >/dev/null
echo "Hello from BETA - $BETA_IP" | sudo tee "$BETA_DIR/index.html" >/dev/null

echo "Done."
echo

#---------------------------------------------------
# Start Alpha server
#---------------------------------------------------

echo "[2/6] Starting Alpha HTTP server..."

sudo ip netns exec "$ALPHA_NS" bash -c "
# pkill -f 'python3 -m http.server $PORT' 2>/dev/null || true
cd $ALPHA_DIR
nohup python3 -m http.server $PORT --bind $ALPHA_IP >/tmp/alpha.log 2>&1 &
"

echo "Alpha server started."
echo

#---------------------------------------------------
# Start Beta server
#---------------------------------------------------

echo "[3/6] Starting Beta HTTP server..."

sudo ip netns exec "$BETA_NS" bash -c "
# pkill -f 'python3 -m http.server $PORT' 2>/dev/null || true
cd $BETA_DIR
nohup python3 -m http.server $PORT --bind $BETA_IP >/tmp/beta.log 2>&1 &
"

echo "Beta server started."
echo

sleep 2

#---------------------------------------------------
# Verify listeners
#---------------------------------------------------

echo "[4/6] Listening sockets (Alpha)"
sudo ip netns exec "$ALPHA_NS" ss -tlnp

echo
echo "[4/6] Listening sockets (Beta)"
sudo ip netns exec "$BETA_NS" ss -tlnp

echo

#---------------------------------------------------
# Test from host
#---------------------------------------------------

echo "[5/6] Testing from host..."

echo
echo "Alpha Response:"
curl "http://$ALPHA_IP:$PORT"

echo
echo
echo "Beta Response:"
curl "http://$BETA_IP:$PORT"

echo
echo

#---------------------------------------------------
# Cross-test
#---------------------------------------------------

echo "[6/6] Alpha -> Beta"

sudo ip netns exec "$ALPHA_NS" curl "http://$BETA_IP:$PORT"

echo
echo
echo "========================================"
echo "Web services deployed successfully!"
echo
echo "Endpoints:"
echo "  http://$ALPHA_IP:$PORT"
echo "  http://$BETA_IP:$PORT"
echo "========================================"
