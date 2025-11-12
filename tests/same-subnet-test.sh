#!/bin/bash

echo "=== Same Subnet VPC Test ==="

# Cleanup
sudo ./scripts/cleanup.sh

echo "1. Creating VPC with two subnets on SAME network..."
sudo vpcctl create-vpc --name test --cidr 10.200.0.0/16

# Use the SAME subnet for both - this should work with bridge
sudo vpcctl add-subnet --vpc test --name net1 --cidr 10.200.1.0/24 --type public
sudo vpcctl add-subnet --vpc test --name net2 --cidr 10.200.1.0/24 --type private

echo "2. Checking setup..."
sudo vpcctl list-vpcs

echo "3. Testing connectivity..."
echo "Net1 to Net2 (same subnet):"
sudo ip netns exec ns-test-net1 ping -c 3 10.200.1.3 && echo "SUCCESS" || echo "FAILED"

echo "4. Testing routes..."
echo "Net1 routes:"
sudo ip netns exec ns-test-net1 ip route

echo "Net2 routes:"
sudo ip netns exec ns-test-net2 ip route

echo "5. Cleanup..."
sudo ./scripts/cleanup.sh

echo "=== Test Complete ==="
