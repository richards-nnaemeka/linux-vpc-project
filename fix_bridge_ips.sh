#!/bin/bash

echo "=== FIXING BRIDGE IP CONFIGURATION ==="

# Create test VPC
sudo ./vpcctl delete-vpc --name ipfix 2>/dev/null || true
sudo ./vpcctl create-vpc --name ipfix --cidr 10.13.0.0/16

# Create subnets
sudo ./vpcctl add-subnet --vpc ipfix --name net1 --cidr 10.13.1.0/24 --type public
sudo ./vpcctl add-subnet --vpc ipfix --name net2 --cidr 10.13.2.0/24 --type private

sleep 2

echo "1. Current bridge IP configuration:"
ip addr show br-ipfix

echo "2. Fixing bridge IP configuration..."
# Remove all IPs from bridge - bridge should be Layer 2 only
ip addr flush dev br-ipfix

# Add only ONE IP to the bridge for management
ip addr add 10.13.0.1/16 dev br-ipfix

echo "3. Updated bridge IP configuration:"
ip addr show br-ipfix

echo "4. Testing connectivity after fix..."
sudo ip netns exec ns-ipfix-net1 ping -c 3 -W 1 10.13.2.2 && echo "   ✅ SUCCESS: net1 can reach net2" || echo "   ❌ FAILED: net1 cannot reach net2"

# Cleanup
sudo ./vpcctl delete-vpc --name ipfix
echo "=== FIX COMPLETE ==="
