#!/bin/bash

echo "🧪 VPC TEST - WITH SUDO"
echo "======================="

# Clean up
echo "Step 1: Clean everything"
sudo ./vpcctl nuke

# Create VPC
echo -e "\nStep 2: Create VPC"
sudo ./vpcctl create myvpc 10.100.0.0/16

# Add subnets
echo -e "\nStep 3: Add subnets"
sudo ./vpcctl add myvpc web 10.100.1.0/24
sudo ./vpcctl add myvpc app 10.100.2.0/24
sudo ./vpcctl add myvpc db 10.100.3.0/24

# Setup routing
echo -e "\nStep 4: Setup routing"
sudo ./vpcctl setup myvpc

# Test connectivity
echo -e "\nStep 5: Test connectivity"
sudo ./vpcctl test myvpc

# Deploy apps
echo -e "\nStep 6: Deploy applications"
sudo ./vpcctl deploy myvpc web 8080
sudo ./vpcctl deploy myvpc app 8081

# Show state
echo -e "\nStep 7: Show state"
sudo ./vpcctl state myvpc

# Manual tests
echo -e "\nStep 8: Manual connectivity tests"
WEB_IP="10.100.1.10"
APP_IP="10.100.2.10"

echo "Testing web server from host:"
curl -s --connect-timeout 3 http://$WEB_IP:8080 || echo "Cannot reach from host (expected)"

echo -e "\nTesting app server from web namespace:"
WEB_NS=$(sudo ip netns list | grep web | head -1)
if [ -n "$WEB_NS" ]; then
    sudo ip netns exec $WEB_NS curl -s --connect-timeout 3 http://$APP_IP:8081 && echo "✅ App reachable from web" || echo "❌ App not reachable"
else
    echo "❌ Web namespace not found"
fi

echo -e "\n🎉 TEST COMPLETED!"
echo -e "\nTo test manually:"
echo "  curl http://10.100.1.10:8080"
echo "  sudo ip netns exec [web-ns] curl http://10.100.2.10:8081"
