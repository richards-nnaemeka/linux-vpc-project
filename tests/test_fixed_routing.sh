#!/bin/bash

echo "=== TESTING FIXED VPC ROUTING ==="

# Clean up first
./vpcctl delete-vpc test-fix 2>/dev/null || true
sleep 2

# Apply the routing fix
sudo ./fix_routing.sh

# Create test VPC
echo "1. Creating test VPC..."
./vpcctl create-vpc test-fix 10.200.0.0/16

# Create subnets
echo "2. Creating subnets..."
./vpcctl create-subnet test-fix subnet-a 10.200.1.0/24 public
./vpcctl create-subnet test-fix subnet-b 10.200.2.0/24 private

# Wait for network to settle
sleep 2

# Test connectivity
echo "3. Testing connectivity..."

# Get IP addresses
IP_A=$(ip netns exec ns-test-fix-subnet-a ip addr show | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d/ -f1)
IP_B=$(ip netns exec ns-test-fix-subnet-b ip addr show | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d/ -f1)

echo "   Subnet A IP: $IP_A"
echo "   Subnet B IP: $IP_B"

echo "4. Testing A -> B connectivity..."
if ip netns exec ns-test-fix-subnet-a ping -c 3 -W 1 $IP_B >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet A can reach Subnet B"
else
    echo "   ❌ FAILED: Subnet A cannot reach Subnet B"
    # Show what's happening
    echo "   Debug output:"
    ip netns exec ns-test-fix-subnet-a ping -c 2 -W 1 $IP_B
fi

echo "5. Testing B -> A connectivity..."
if ip netns exec ns-test-fix-subnet-b ping -c 3 -W 1 $IP_A >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet B can reach Subnet A"
else
    echo "   ❌ FAILED: Subnet B cannot reach Subnet A"
    # Show what's happening
    echo "   Debug output:"
    ip netns exec ns-test-fix-subnet-b ping -c 2 -W 1 $IP_A
fi

# Test web server deployment
echo "6. Testing web server deployment..."
./vpcctl deploy-web test-fix subnet-a 8080
./vpcctl deploy-web test-fix subnet-b 8081

sleep 2

echo "7. Testing web server connectivity..."
if ip netns exec ns-test-fix-subnet-b curl -s --connect-timeout 3 http://$IP_A:8080 >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet B can access Subnet A web server"
else
    echo "   ❌ FAILED: Subnet B cannot access Subnet A web server"
fi

# Cleanup
echo "8. Cleaning up..."
./vpcctl delete-vpc test-fix

echo "=== TEST COMPLETE ==="
