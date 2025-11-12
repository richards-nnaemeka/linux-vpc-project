#!/bin/bash

echo "=== Working VPC Test ==="

# Cleanup
sudo ./scripts/cleanup.sh

echo "1. Creating VPC with two subnets..."
sudo vpcctl create-vpc --name myvpc --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc myvpc --name public --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc myvpc --name private --cidr 10.100.2.0/24 --type private

echo "2. Checking setup..."
sudo vpcctl list-vpcs

echo "3. Testing gateway connectivity..."
echo "Public subnet to gateway:"
sudo ip netns exec ns-myvpc-public ping -c 2 10.100.1.1 && echo "SUCCESS" || echo "FAILED"

echo "Private subnet to gateway:"
sudo ip netns exec ns-myvpc-private ping -c 2 10.100.2.1 && echo "SUCCESS" || echo "FAILED"

echo "4. Testing inter-subnet communication..."
echo "Public to private subnet:"
sudo ip netns exec ns-myvpc-public ping -c 2 10.100.2.2 && echo "SUCCESS" || echo "FAILED"

echo "5. Applying firewall rules..."
sudo vpcctl apply-firewall --vpc myvpc --subnet public --rules-file configs/web-server-rules.json

echo "6. Testing web server deployment..."
# Start a simple web server in public subnet
sudo ip netns exec ns-myvpc-public python3 -m http.server 8080 &
SERVER_PID=$!
sleep 2

echo "Testing web server from private subnet:"
sudo ip netns exec ns-myvpc-private curl -s --connect-timeout 3 http://10.100.1.2:8080 && echo "WEB SERVER: SUCCESS" || echo "WEB SERVER: FAILED"

echo "7. Testing NAT functionality..."
echo "Public subnet internet test (may fail without host routing):"
sudo ip netns exec ns-myvpc-public curl -s --connect-timeout 3 http://google.com && echo "INTERNET: SUCCESS" || echo "INTERNET: FAILED (expected without host config)"

echo "8. Cleanup..."
kill $SERVER_PID 2>/dev/null
sudo ./scripts/cleanup.sh

echo "=== Test Complete ==="
