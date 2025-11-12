#!/bin/bash

echo "🎯 MINIMAL WORKING TEST"
echo "======================"

# Clean everything
sudo ip netns delete min1 2>/dev/null || true
sudo ip netns delete min2 2>/dev/null || true
sudo ip link delete br-min 2>/dev/null || true

# Create bridge with simple setup
echo "1. Creating bridge..."
sudo ip link add br-min type bridge
sudo ip link set br-min up
sudo ip addr add 10.50.0.1/24 dev br-min

# Create namespaces
echo "2. Creating namespaces..."
sudo ip netns add min1
sudo ip netns add min2

# Create simple veth pairs
echo "3. Creating veth pairs..."
sudo ip link add vh-min1 type veth peer name vn-min1
sudo ip link add vh-min2 type veth peer name vn-min2

# Connect to bridge
echo "4. Connecting to bridge..."
sudo ip link set vh-min1 master br-min
sudo ip link set vh-min2 master br-min
sudo ip link set vh-min1 up
sudo ip link set vh-min2 up

# Move to namespaces
echo "5. Moving to namespaces..."
sudo ip link set vn-min1 netns min1
sudo ip link set vn-min2 netns min2

# Configure namespaces
echo "6. Configuring namespaces..."
sudo ip netns exec min1 ip link set lo up
sudo ip netns exec min1 ip link set vn-min1 up
sudo ip netns exec min1 ip addr add 10.50.1.10/24 dev vn-min1

sudo ip netns exec min2 ip link set lo up
sudo ip netns exec min2 ip link set vn-min2 up
sudo ip netns exec min2 ip addr add 10.50.2.10/24 dev vn-min2

# Enable IP forwarding
echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward > /dev/null

echo -e "\n7. Testing connectivity BEFORE routes..."
echo -n "min1 -> min2: "
sudo ip netns exec min1 ping -c 1 -W 1 10.50.2.10 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo -e "\n8. Adding routes..."
echo -n "Adding route min1 -> min2: "
sudo ip netns exec min1 ip route add 10.50.2.0/24 via 10.50.0.1
if [ $? -eq 0 ]; then
    echo "✅ SUCCESS!"
else
    echo "❌ FAILED"
    # Show the error
    sudo ip netns exec min1 ip route add 10.50.2.0/24 via 10.50.0.1 2>&1
fi

echo -n "Adding route min2 -> min1: "
sudo ip netns exec min2 ip route add 10.50.1.0/24 via 10.50.0.1
if [ $? -eq 0 ]; then
    echo "✅ SUCCESS!"
else
    echo "❌ FAILED"
    # Show the error
    sudo ip netns exec min2 ip route add 10.50.1.0/24 via 10.50.0.1 2>&1
fi

echo -e "\n9. Testing connectivity AFTER routes..."
echo -n "min1 -> min2: "
sudo ip netns exec min1 ping -c 2 -W 2 10.50.2.10 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo -n "min2 -> min1: "
sudo ip netns exec min2 ping -c 2 -W 2 10.50.1.10 >/dev/null 2>&1 && echo "✅" || echo "❌"

echo -e "\n10. Final routes:"
echo "min1:"
sudo ip netns exec min1 ip route show
echo "min2:"
sudo ip netns exec min2 ip route show

echo -e "\n🎉 Minimal test complete!"
