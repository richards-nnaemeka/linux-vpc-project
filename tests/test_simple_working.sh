#!/bin/bash

echo "🧪 SIMPLE WORKING VPC TEST"
echo "=========================="

# Clean up
echo "Step 1: Clean"
./vpcctl_fixed nuke

# Create VPC
echo -e "\nStep 2: Create VPC"
./vpcctl_fixed create myvpc 10.100.0.0/16

# Add subnets
echo -e "\nStep 3: Add subnets"
./vpcctl_fixed add myvpc web 10.100.1.0/24
./vpcctl_fixed add myvpc app 10.100.2.0/24
./vpcctl_fixed add myvpc db 10.100.3.0/24

# Setup routing
echo -e "\nStep 4: Setup routing"
./vpcctl_fixed setup myvpc

# Test connectivity
echo -e "\nStep 5: Test connectivity"
./vpcctl_fixed test myvpc

# Deploy apps
echo -e "\nStep 6: Deploy applications"
./vpcctl_fixed deploy myvpc web 8080
./vpcctl_fixed deploy myvpc app 8081

# Show state
echo -e "\nStep 7: Show state"
./vpcctl_fixed state myvpc

# Test manually
echo -e "\nStep 8: Manual tests"
WEB_IP="10.100.1.10"
APP_IP="10.100.2.10"

echo "Testing web server:"
curl -s --connect-timeout 3 http://$WEB_IP:8080 || echo "Web server not reachable"

echo -e "\nTesting app server from web namespace:"
WEB_NS=$(ip netns list | grep web | head -1)
sudo ip netns exec $WEB_NS curl -s --connect-timeout 3 http://$APP_IP:8081 && echo "✅ App reachable" || echo "❌ App not reachable"

echo -e "\n🎉 Test completed!"
