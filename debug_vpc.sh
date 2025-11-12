#!/bin/bash
echo "=== VPC Debug Information ==="

# Create a simple VPC
sudo vpcctl create-vpc --name debug --cidr 10.200.0.0/16
sudo vpcctl add-subnet --vpc debug --name net1 --cidr 10.200.1.0/24 --type public

echo "1. Bridge status:"
ip link show br-debug
echo ""

echo "2. Bridge IP addresses:"
ip addr show br-debug
echo ""

echo "3. Namespace status:"
ip netns list
echo ""

echo "4. Namespace network:"
sudo ip netns exec ns-debug-net1 ip addr show
echo ""

echo "5. Namespace routes:"
sudo ip netns exec ns-debug-net1 ip route
echo ""

echo "6. Global routes:"
ip route | grep -E "10.200|169.254"
echo ""

echo "7. Ping test from namespace to bridge:"
sudo ip netns exec ns-debug-net1 ping -c 2 10.200.1.1
echo ""

echo "8. Ping test from host to namespace:"
ping -c 2 10.200.1.2
echo ""

# Cleanup
sudo vpcctl delete-vpc --name debug
