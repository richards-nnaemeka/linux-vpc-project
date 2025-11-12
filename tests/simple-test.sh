#!/bin/bash

echo "=== Simple VPC Test ==="

# Cleanup
sudo ./scripts/cleanup.sh

echo "1. Creating VPC with two subnets..."
sudo vpcctl create-vpc --name myvpc --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc myvpc --name web --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc myvpc --name app --cidr 10.100.2.0/24 --type private

echo "2. Checking setup..."
sudo vpcctl list-vpcs

echo "3. Testing gateway connectivity..."
echo "Web subnet to gateway:"
sudo ip netns exec ns-myvpc-web ping -c 2 10.100.1.1 && echo "SUCCESS" || echo "FAILED"

echo "App subnet to gateway:"
sudo ip netns exec ns-myvpc-app ping -c 2 10.100.2.1 && echo "SUCCESS" || echo "FAILED"

echo "4. Testing inter-subnet communication..."
echo "Web to app subnet:"
sudo ip netns exec ns-myvpc-web ping -c 2 10.100.2.2 && echo "SUCCESS" || echo "FAILED"

echo "5. Cleanup..."
sudo ./scripts/cleanup.sh

echo "=== Test Complete ==="
