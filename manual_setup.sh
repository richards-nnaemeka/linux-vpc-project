#!/bin/bash

echo "🔧 MANUAL VPC SETUP"
echo "==================="

# Cleanup
echo "1. Cleaning..."
sudo ip netns delete ns1 2>/dev/null || true
sudo ip netns delete ns2 2>/dev/null || true
sudo ip link delete br-test 2>/dev/null || true
sudo ip link delete veth1-host 2>/dev/null || true
sudo ip link delete veth2-host 2>/dev/null || true

# Create bridge
echo "2. Creating bridge..."
sudo ip link add br-test type bridge
sudo ip link set br-test up

# Create namespaces
echo "3. Creating namespaces..."
sudo ip netns add ns1
sudo ip netns add ns2

# Create veth pairs
echo "4. Creating veth pairs..."
sudo ip link add veth1-host type veth peer name veth1-ns
sudo ip link add veth2-host type veth peer name veth2-ns

# Connect to bridge
echo "5. Connecting to bridge..."
sudo ip link set veth1-host up
sudo ip link set veth2-host up
sudo ip link set veth1-host master br-test
sudo ip link set veth2-host master br-test

# Move to namespaces
echo "6. Moving to namespaces..."
sudo ip link set veth1-ns netns ns1
sudo ip link set veth2-ns netns ns2

# Configure namespaces
echo "7. Configuring namespaces..."
sudo ip netns exec ns1 ip link set lo up
sudo ip netns exec ns1 ip link set veth1-ns up
sudo ip netns exec ns1 ip addr add 10.1.1.10/24 dev veth1-ns

sudo ip netns exec ns2 ip link set lo up
sudo ip netns exec ns2 ip link set veth2-ns up
sudo ip netns exec ns2 ip addr add 10.1.2.10/24 dev veth2-ns

# Add routes
echo "8. Adding routes..."
sudo ip netns exec ns1 ip route add 10.1.2.0/24 via 10.1.2.10 dev veth1-ns
sudo ip netns exec ns2 ip route add 10.1.1.0/24 via 10.1.1.10 dev veth2-ns

# Test
echo "9. Testing..."
sudo ip netns exec ns1 ping -c 2 10.1.2.10 && echo "✅ Connectivity working!" || echo "❌ Failed"

echo -e "\n🎉 Manual setup complete!"
echo "Namespaces: ns1 (10.1.1.10), ns2 (10.1.2.10)"
echo "Test with: sudo ip netns exec ns1 ping 10.1.2.10"
