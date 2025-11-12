#!/bin/bash

echo "🧪 SIMPLE VPC TEST"
echo "=================="

# Clean first
echo "Step 1: Clean"
sudo ./vpcctl nuke

# Create VPC
echo -e "\nStep 2: Create VPC"
sudo ./vpcctl create test 10.100.0.0/16

# Add just 2 subnets first
echo -e "\nStep 3: Add subnets"
sudo ./vpcctl add test web 10.100.1.0/24
sudo ./vpcctl add test app 10.100.2.0/24

# Setup routing
echo -e "\nStep 4: Setup routing"
sudo ./vpcctl setup test

# Test connectivity
echo -e "\nStep 5: Test connectivity"
sudo ./vpcctl test test

# Show state
echo -e "\nStep 6: Show state"
sudo ./vpcctl state test

echo -e "\n🎉 BASIC TEST COMPLETE!"
