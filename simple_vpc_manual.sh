#!/bin/bash

echo "=== SIMPLE MANUAL VPC ==="

# Clean up
sudo ip netns delete ns-vpc1 2>/dev/null || true
sudo ip netns delete ns-vpc2 2>/dev/null || true
sudo ip link delete br-vpc1 2>/dev/null || true
sudo ip link delete veth1 2>/dev/null || true
sudo ip link delete veth2 2>/dev/null || true

# Create bridge
echo "1. Creating bridge..."
sudo ip link add br-vpc1 type bridge
sudo ip link set br-vpc1 up

# Create namespaces
echo "2. Creating namespaces..."
sudo ip netns add ns-vpc1
sudo ip netns add ns-vpc2

# Create veth pairs
echo "3. Creating veth pairs..."
sudo ip link add veth1 type veth peer name vpeer1
sudo ip link add veth2 type veth peer name vpeer2

# Move peers to namespaces
sudo ip link set vpeer1 netns ns-vpc1
sudo ip link set vpeer2 netns ns-vpc2

# Connect hosts to bridge
sudo ip link set veth1 master br-vpc1
sudo ip link set veth2 master br-vpc1

# Bring up interfaces
sudo ip link set veth1 up
sudo ip link set veth2 up
sudo ip netns exec ns-vpc1 ip link set vpeer1 up
sudo ip netns exec ns-vpc2 ip link set vpeer2 up

# Assign IPs
echo "4. Assigning IPs..."
sudo ip netns exec ns-vpc1 ip addr add 10.200.1.2/24 dev vpeer1
sudo ip netns exec ns-vpc2 ip addr add 10.200.2.2/24 dev vpeer2

# Add IP to bridge for routing
sudo ip addr add 10.200.0.1/16 dev br-vpc1

# Set routes in namespaces
sudo ip netns exec ns-vpc1 ip route add default via 10.200.0.1
sudo ip netns exec ns-vpc2 ip route add default via 10.200.0.1

echo "5. Testing connectivity..."
sudo ip netns exec ns-vpc1 ping -c 3 10.200.0.1 && echo "   ✅ VPC1 can reach gateway" || echo "   ❌ VPC1 cannot reach gateway"
sudo ip netns exec ns-vpc2 ping -c 3 10.200.0.1 && echo "   ✅ VPC2 can reach gateway" || echo "   ❌ VPC2 cannot reach gateway"
sudo ip netns exec ns-vpc1 ping -c 3 10.200.2.2 && echo "   ✅ SUCCESS: VPC1 can reach VPC2!" || echo "   ❌ FAILED: VPC1 cannot reach VPC2"

echo "6. Network state:"
echo "   Namespaces:"
ip netns list
echo "   Bridge:"
ip addr show br-vpc1
echo "   Routes:"
ip route show | grep 10.200

# Cleanup
echo "7. Cleaning up..."
sudo ip netns delete ns-vpc1
sudo ip netns delete ns-vpc2
sudo ip link delete br-vpc1

echo "=== MANUAL VPC COMPLETE ==="
