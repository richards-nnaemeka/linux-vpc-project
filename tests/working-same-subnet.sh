#!/bin/bash

echo "=== WORKING VPC Test (Same Subnet) ==="

# Cleanup
sudo ./scripts/cleanup.sh

echo "1. Creating VPC with two subnets on SAME network..."
sudo vpcctl create-vpc --name work --cidr 10.100.0.0/16

# Use the SAME subnet for both - bridge works as L2 switch
sudo vpcctl add-subnet --vpc work --name front --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc work --name back --cidr 10.100.1.0/24 --type private

echo "2. Checking setup..."
sudo vpcctl list-vpcs

echo "3. Testing connectivity..."
echo "Frontend to Backend (same subnet):"
sudo ip netns exec ns-work-fron ping -c 3 10.100.1.3 && echo "SUCCESS" || echo "FAILED"

echo "4. Testing web server..."
# Start web server in frontend
sudo ip netns exec ns-work-fron python3 -m http.server 8080 &
SERVER_PID=$!
sleep 2

echo "Testing from backend:"
sudo ip netns exec ns-work-back curl -s --connect-timeout 3 http://10.100.1.2:8080 && echo "WEB SERVER: SUCCESS" || echo "WEB SERVER: FAILED"

echo "5. Cleanup..."
kill $SERVER_PID 2>/dev/null
sudo ./scripts/cleanup.sh

echo "=== Test Complete ==="
