#!/bin/bash

echo "=== Linux VPC Test Suite ==="

# Cleanup any existing resources
sudo ./scripts/cleanup.sh

echo "1. Creating VPCs..."
sudo vpcctl create-vpc --name vpca --cidr 10.0.0.0/16
sudo vpcctl create-vpc --name vpcb --cidr 10.1.0.0/16

echo "2. Adding subnets..."
# VPC A subnets - using /24 subnets within the VPC CIDR
sudo vpcctl add-subnet --vpc vpca --name web --cidr 10.0.1.0/24 --type public
sudo vpcctl add-subnet --vpc vpca --name db --cidr 10.0.2.0/24 --type private

# VPC B subnets  
sudo vpcctl add-subnet --vpc vpcb --name web --cidr 10.1.1.0/24 --type public
sudo vpcctl add-subnet --vpc vpcb --name db --cidr 10.1.2.0/24 --type private

echo "3. Applying firewall rules..."
sudo vpcctl apply-firewall --vpc vpca --subnet web --rules-file configs/web-server-rules.json
sudo vpcctl apply-firewall --vpc vpca --subnet db --rules-file configs/db-rules.json

echo "4. Testing connectivity..."
echo "=== Testing VPC Isolation ==="

# Test within same VPC (should work)
echo "Within VPC A web->db (should work):"
sudo ip netns exec ns-vpca-web ping -c 2 10.0.2.2 && echo "Ping: SUCCESS" || echo "Ping: FAILED"

# Test cross VPC (should fail)
echo "Cross VPC A->B (should fail):"
sudo ip netns exec ns-vpca-web ping -c 2 10.1.1.2 && echo "UNEXPECTED" || echo "Failed as expected"

echo "5. Creating VPC peering..."
sudo vpcctl create-peering --vpc1 vpca --vpc2 vpcb --cidrs 10.0.1.0/24 10.1.1.0/24

echo "6. Testing after peering..."
echo "After peering VPC A->B (should work):"
sudo ip netns exec ns-vpca-web ping -c 2 10.1.1.2 && echo "Ping: SUCCESS" || echo "Ping: FAILED"

echo "7. Testing NAT functionality..."
echo "Testing public subnet internet access:"
sudo ip netns exec ns-vpca-web curl -s --connect-timeout 3 http://google.com && echo "Internet access: SUCCESS" || echo "Internet access: FAILED (may be expected without host internet config)"

echo "Testing private subnet internet access:"
sudo ip netns exec ns-vpca-db curl -s --connect-timeout 3 http://google.com && echo "Internet access: UNEXPECTED" || echo "No internet access: EXPECTED"

echo "8. Cleanup..."
sudo ./scripts/cleanup.sh

echo "=== Test Complete ==="
