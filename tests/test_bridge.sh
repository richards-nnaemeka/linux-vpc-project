#!/bin/bash

echo "🌉 TESTING BRIDGE CONNECTIVITY"
echo "=============================="

# Clean up any existing setup
sudo ip netns delete ns1 2>/dev/null || true
sudo ip netns delete ns2 2>/dev/null || true
sudo ip link delete br0 2>/dev/null || true
sudo ip link delete veth1 2>/dev/null || true
sudo ip link delete veth2 2>/dev/null || true

echo "1. Creating simple bridge setup..."

# Create bridge
sudo ip link add br0 type bridge
sudo ip link set br0 up
sudo ip addr add 10.1.1.1/24 dev br0

# Create namespaces
sudo ip netns add ns1
sudo ip netns add ns2

# Create veth pairs
sudo ip link add veth1 type veth peer name vpeer1
sudo ip link add veth2 type veth peer name vpeer2

# Connect to bridge
sudo ip link set veth1 master br0
sudo ip link set veth2 master br0
sudo ip link set veth1 up
sudo ip link set veth2 up

# Move peers to namespaces
sudo ip link set vpeer1 netns ns1
sudo ip link set vpeer2 netns ns2

# Configure namespaces
sudo ip netns exec ns1 ip link set lo up
sudo ip netns exec ns1 ip link set vpeer1 up
sudo ip netns exec ns1 ip addr add 10.1.1.10/24 dev vpeer1

sudo ip netns exec ns2 ip link set lo up
sudo ip netns exec ns2 ip link set vpeer2 up
sudo ip netns exec ns2 ip addr add 10.1.1.20/24 dev vpeer2

echo "2. Testing connectivity without routes..."
echo -n "ns1 -> ns2: "
sudo ip netns exec ns1 ping -c 1 -W 1 10.1.1.20 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo -n "ns2 -> ns1: "
sudo ip netns exec ns2 ping -c 1 -W 1 10.1.1.10 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo "3. Testing with bridge as gateway..."
# Add routes via bridge
sudo ip netns exec ns1 ip route add 10.1.2.0/24 via 10.1.1.1 dev vpeer1 2>/dev/null || true
sudo ip netns exec ns2 ip route add 10.1.1.0/24 via 10.1.1.1 dev vpeer2 2>/dev/null || true

echo -n "ns1 -> ns2 (with route): "
sudo ip netns exec ns1 ping -c 1 -W 1 10.1.1.20 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo -e "\n4. Bridge status:"
sudo bridge link show br0

echo -e "\n🎉 Simple bridge test complete!"
