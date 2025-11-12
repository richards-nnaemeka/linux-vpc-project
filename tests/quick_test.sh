#!/bin/bash

echo "🚀 QUICK VPC TEST"
echo "================="

# Clean
sudo ./vpcctl nuke

# Create VPC with 2 subnets
sudo ./vpcctl create demo 10.200.0.0/16
sudo ./vpcctl add demo frontend 10.200.1.0/24
sudo ./vpcctl add demo backend 10.200.2.0/24

# Setup and test
sudo ./vpcctl setup demo
sudo ./vpcctl test demo

# Show final state
sudo ./vpcctl state demo

echo -e "\n🎉 TEST COMPLETE!"
