#!/usr/bin/env bash

set -euo pipefail

BRIDGE="br0"
SUBNET="192.168.100.0/24"
BRIDGE_IP="192.168.100.1/24"

ALPHA_NS="alpha"
ALPHA_HOST_IF="veth-alpha"
ALPHA_NS_IF="veth-alpha-ns"
ALPHA_IP="192.168.100.10/24"

BETA_NS="beta"
BETA_HOST_IF="veth-beta"
BETA_NS_IF="veth-beta-ns"
BETA_IP="192.168.100.20/24"

echo "========================================"
echo " Phase 2 - Virtual Networking Lab"
echo "========================================"
echo

#---------------------------------------------------
# Create bridge
#---------------------------------------------------

if ! ip link show "$BRIDGE" >/dev/null 2>&1; then
    echo "[1/10] Creating bridge $BRIDGE..."
    sudo ip link add "$BRIDGE" type bridge
else
    echo "[1/10] Bridge $BRIDGE already exists."
fi

sudo ip link set "$BRIDGE" up

if ! ip addr show "$BRIDGE" | grep -q "192.168.100.1"; then
    sudo ip addr add "$BRIDGE_IP" dev "$BRIDGE"
fi

echo

#---------------------------------------------------
# Alpha veth
#---------------------------------------------------

if ! ip link show "$ALPHA_HOST_IF" >/dev/null 2>&1; then
    echo "[2/10] Creating veth pair for alpha..."
    sudo ip link add "$ALPHA_HOST_IF" type veth peer name "$ALPHA_NS_IF"
fi

sudo ip link set "$ALPHA_HOST_IF" master "$BRIDGE"
sudo ip link set "$ALPHA_HOST_IF" up

if ip link show "$ALPHA_NS_IF" >/dev/null 2>&1; then
    sudo ip link set "$ALPHA_NS_IF" netns "$ALPHA_NS"
fi

sudo ip netns exec "$ALPHA_NS" ip link set "$ALPHA_NS_IF" up

if ! sudo ip netns exec "$ALPHA_NS" ip addr show "$ALPHA_NS_IF" | grep -q "192.168.100.10"; then
    sudo ip netns exec "$ALPHA_NS" ip addr add "$ALPHA_IP" dev "$ALPHA_NS_IF"
fi

echo

#---------------------------------------------------
# Beta veth
#---------------------------------------------------

if ! ip link show "$BETA_HOST_IF" >/dev/null 2>&1; then
    echo "[3/10] Creating veth pair for beta..."
    sudo ip link add "$BETA_HOST_IF" type veth peer name "$BETA_NS_IF"
fi

sudo ip link set "$BETA_HOST_IF" master "$BRIDGE"
sudo ip link set "$BETA_HOST_IF" up

if ip link show "$BETA_NS_IF" >/dev/null 2>&1; then
    sudo ip link set "$BETA_NS_IF" netns "$BETA_NS"
fi

sudo ip netns exec "$BETA_NS" ip link set "$BETA_NS_IF" up

if ! sudo ip netns exec "$BETA_NS" ip addr show "$BETA_NS_IF" | grep -q "192.168.100.20"; then
    sudo ip netns exec "$BETA_NS" ip addr add "$BETA_IP" dev "$BETA_NS_IF"
fi

echo

#---------------------------------------------------
# Verification
#---------------------------------------------------

echo "[4/10] Bridge interfaces:"
bridge link show

echo
echo "[5/10] Bridge IP:"
ip addr show "$BRIDGE"

echo
echo "[6/10] Alpha interfaces:"
sudo ip netns exec "$ALPHA_NS" ip addr

echo
echo "[7/10] Beta interfaces:"
sudo ip netns exec "$BETA_NS" ip addr

echo
echo "[8/10] Ping beta from alpha..."
sudo ip netns exec "$ALPHA_NS" ping -c 3 192.168.100.20

echo
echo "[9/10] Alpha ARP table:"
sudo ip netns exec "$ALPHA_NS" ip neigh show

echo
echo "[10/10] Bridge MAC forwarding table:"
bridge fdb show br "$BRIDGE"

echo
echo "========================================"
echo "Virtual network created successfully!"
echo
echo "Topology:"
echo
echo " alpha (192.168.100.10)"
echo "          |"
echo "      veth pair"
echo "          |"
echo "        br0"
echo "          |"
echo "      veth pair"
echo "          |"
echo " beta (192.168.100.20)"
echo "========================================"
