#!/bin/bash

echo "=== TESTING VPC WITH PROPER SYNTAX ==="

# Clean up first
echo "1. Cleaning up..."
sudo ./vpcctl delete-vpc --name test-fix 2>/dev/null || true
sudo ./vpcctl delete-vpc --name test-vpc 2>/dev/null || true
sleep 2

# Apply routing fix
echo "2. Applying routing fix..."
sudo ./fix_routing.sh

# Create test VPC with proper syntax
echo "3. Creating test VPC..."
sudo ./vpcctl create-vpc --name test-fix --cidr 10.200.0.0/16

# Create subnets with proper syntax
echo "4. Creating subnets..."
sudo ./vpcctl add-subnet --vpc test-fix --subnet subnet-a --cidr 10.200.1.0/24
sudo ./vpcctl add-subnet --vpc test-fix --subnet subnet-b --cidr 10.200.2.0/24

# Wait for network to settle
sleep 2

# Test connectivity
echo "5. Testing connectivity..."

# Get IP addresses
IP_A=$(sudo ip netns exec ns-test-fix-subnet-a ip addr show | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d/ -f1)
IP_B=$(sudo ip netns exec ns-test-fix-subnet-b ip addr show | grep 'inet ' | grep -v '127.0.0.1' | awk '{print $2}' | cut -d/ -f1)

echo "   Subnet A IP: $IP_A"
echo "   Subnet B IP: $IP_B"

echo "6. Testing A -> B connectivity..."
if sudo ip netns exec ns-test-fix-subnet-a ping -c 3 -W 1 $IP_B >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet A can reach Subnet B"
else
    echo "   ❌ FAILED: Subnet A cannot reach Subnet B"
    echo "   Debug output:"
    sudo ip netns exec ns-test-fix-subnet-a ping -c 2 -W 1 $IP_B
fi

echo "7. Testing B -> A connectivity..."
if sudo ip netns exec ns-test-fix-subnet-b ping -c 3 -W 1 $IP_A >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet B can reach Subnet A"
else
    echo "   ❌ FAILED: Subnet B cannot reach Subnet A"
    echo "   Debug output:"
    sudo ip netns exec ns-test-fix-subnet-b ping -c 2 -W 1 $IP_A
fi

# Test web server deployment
echo "8. Testing web server deployment..."
sudo ./vpcctl deploy-web --vpc test-fix --subnet subnet-a --port 8080
sudo ./vpcctl deploy-web --vpc test-fix --subnet subnet-b --port 8081

sleep 3

echo "9. Testing web server connectivity..."
if sudo ip netns exec ns-test-fix-subnet-b curl -s --connect-timeout 3 http://$IP_A:8080 >/dev/null 2>&1; then
    echo "   ✅ SUCCESS: Subnet B can access Subnet A web server"
else
    echo "   ❌ FAILED: Subnet B cannot access Subnet A web server"
    echo "   Trying with wget:"
    sudo ip netns exec ns-test-fix-subnet-b wget -q -O- --timeout=3 http://$IP_A:8080 && echo "   ✅ wget succeeded" || echo "   ❌ wget failed"
fi

# List current VPCs
echo "10. Current VPC state:"
sudo ./vpcctl list-vpcs

# Cleanup
echo "11. Cleaning up..."
sudo ./vpcctl delete-vpc --name test-fix

echo "=== TEST COMPLETE ==="
