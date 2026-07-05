#!/usr/bin/env bash

set -euo pipefail

ALPHA="alpha"
BETA="beta"

echo "Creating namespaces..."

if ! sudo ip netns list | grep "$ALPHA"; then
	sudo ip netns add "$ALPHA"
	echo "Created namespace '$ALPHA'"
else
	echo "Namespace '$ALPHA' already exists"
fi

if ! sudo ip netns list | grep "$BETA"; then
	sudo ip netns add "$BETA"
	echo "Created namespace '$BETA'"
else
	echo "Namespace '$BETA' already exists"
fi

echo

echo "Current Namespaces..."
sudo ip netns list
echo


echo "Network interfaces inside '$ALPHA':"
sudo ip netns exec "$ALPHA" ip link show
echo

echo "Attempting to ping loopback before enabling it..."
set +e
sudo ip netns exec "$ALPHA" ping -c 2 127.0.0.1
set -e
echo

echo "Bringing loopback interface UP inside '$ALPHA'..."
sudo ip netns exec "$ALPHA" ip link set lo up

echo "Retrying ping..."
sudo ip netns exec "$ALPHA" ping -c 2 127.0.0.1
echo

echo "Repeating for '$BETA'..."

echo "Interfaces:"
sudo ip netns exec "$BETA" ip link show
echo

echo "Bringing loopback interface UP inside '$BETA'..."
sudo ip netns exec "$BETA" ip link set lo up

echo "Testing loopback..."
sudo ip netns exec "$BETA" ping -c 2 127.0.0.1
echo

echo "Proving namespace isolation..."
echo "Running 'ping 127.0.0.1' from inside '$BETA'..."
sudo ip netns exec "$BETA" ping -c 2 -W 1 127.0.0.1
