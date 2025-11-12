#!/bin/bash

echo "=== VPC Peering Test ==="

# Cleanup
sudo ./scripts/cleanup.sh

echo "1. Creating two VPCs..."
sudo vpcctl create-vpc --name vpc1 --cidr 10.1.0.0/16
sudo vpcctl create-vpc --name vpc2 --cidr 10.2.0.0/16

echo "2. Adding subnets..."
sudo vpcctl add-subnet --vpc vpc1 --name web --cidr 10.1.1.0/24 --type public
sudo vpcctl add-subnet --vpc vpc2 --name web --cidr 10.2.1.0/24 --type public

echo "3. Testing isolation (should fail)..."
echo "VPC1 -> VPC2 before peering:"
sudo ip netns exec ns-vpc1-web ping -c 2 10.2.1.2 && echo "UNEXPECTED" || echo "FAILED as expected"

echo "4. Creating peering..."
sudo vpcctl create-peering --vpc1 vpc1 --vpc2 vpc2 --cidrs 10.1.1.0/24 10.2.1.0/24

echo "5. Testing connectivity after peering..."
echo "VPC1 -> VPC2 after peering:"
sudo ip netns exec ns-vpc1-web ping -c 2 10.2.1.2 && echo "SUCCESS" || echo "FAILED"

echo "6. Cleanup..."
sudo ./scripts/cleanup.sh

echo "=== Peering Test Complete ==="
