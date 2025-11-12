#!/bin/bash

set -e

echo "=== Simple VPC Test ==="

# Cleanup first
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo "1. Creating VPC and subnets..."
sudo vpcctl create-vpc --name test --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc test --name public --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc test --name private --cidr 10.100.2.0/24 --type private

echo "2. Listing VPCs..."
sudo vpcctl list-vpcs

echo "3. Testing connectivity..."
echo "   From public to private:"
sudo ip netns exec ns-test-public ping -c 2 10.100.2.2 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "   From private to public:"
sudo ip netns exec ns-test-private ping -c 2 10.100.1.2 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "4. Checking network configuration..."
echo "   Bridges:"
ip link show type bridge

echo "   Namespaces:"
ip netns list

echo "   Routes in public namespace:"
sudo ip netns exec ns-test-public ip route

echo "   Routes in private namespace:"
sudo ip netns exec ns-test-private ip route

echo "5. Testing web servers..."
sudo vpcctl deploy-web --vpc test --subnet public --port 8080
sudo vpcctl deploy-web --vpc test --subnet private --port 8081

sleep 2

echo "   Testing public web server:"
sudo ip netns exec ns-test-private curl -s --connect-timeout 3 http://10.100.1.2:8080 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "6. Cleanup..."
sudo vpcctl delete-vpc --name test

echo "=== Test Complete ==="
