#!/bin/bash
echo "=== Simple VPC Test - Fixed Version ==="

# Cleanup first
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo "1. Creating VPC..."
sudo vpcctl create-vpc --name test --cidr 10.100.0.0/16

echo "2. Adding subnets..."
sudo vpcctl add-subnet --vpc test --name public --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc test --name private --cidr 10.100.2.0/24 --type private

echo "3. Listing VPCs..."
sudo vpcctl list-vpcs

echo "4. Testing connectivity..."
echo "   From public to private:"
sudo ip netns exec ns-test-public ping -c 2 10.100.2.2 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "   From private to public:"
sudo ip netns exec ns-test-private ping -c 2 10.100.1.2 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "5. Testing web servers..."
sudo vpcctl deploy-web --vpc test --subnet public --port 8080
sudo vpcctl deploy-web --vpc test --subnet private --port 8081

sleep 2

echo "   Testing public web server:"
sudo ip netns exec ns-test-private curl -s --connect-timeout 3 http://10.100.1.2:8080 && echo "✓ SUCCESS" || echo "✗ FAILED"

echo "6. Cleanup..."
sudo vpcctl delete-vpc --name test

echo "=== Test Complete ==="
