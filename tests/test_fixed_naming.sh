#!/bin/bash

echo "=== VPC TEST WITH FIXED NAMING ==="

# Clean up first
echo "1. Cleaning up..."
sudo ./vpcctl delete-vpc --name fixed-test 2>/dev/null || true
sleep 2

# Create test VPC
echo "2. Creating test VPC..."
sudo ./vpcctl create-vpc --name fixed-test --cidr 10.5.0.0/16

# Create subnets with SHORT names to avoid truncation
echo "3. Creating subnets with short names..."
sudo ./vpcctl add-subnet --vpc fixed-test --name pub --cidr 10.5.1.0/24 --type public
sudo ./vpcctl add-subnet --vpc fixed-test --name priv --cidr 10.5.2.0/24 --type private

# Wait for network to settle
sleep 2

# Verify creation
echo "4. Verifying creation..."
echo "   Network namespaces:"
ip netns list
echo "   Bridges:"
ip link show type bridge | grep br-

# Test connectivity
echo "5. Testing connectivity..."

# Test gateway connectivity first
echo "   Testing gateway access:"
sudo ip netns exec ns-fixed-test-pub ping -c 2 -W 1 10.5.1.1 && echo "   ✅ Public can reach gateway" || echo "   ❌ Public cannot reach gateway"
sudo ip netns exec ns-fixed-test-priv ping -c 2 -W 1 10.5.2.1 && echo "   ✅ Private can reach gateway" || echo "   ❌ Private cannot reach gateway"

# Test inter-subnet connectivity
echo "   Testing inter-subnet connectivity:"
sudo ip netns exec ns-fixed-test-pub ping -c 2 -W 1 10.5.2.2 && echo "   ✅ Public can reach private" || echo "   ❌ Public cannot reach private"
sudo ip netns exec ns-fixed-test-priv ping -c 2 -W 1 10.5.1.2 && echo "   ✅ Private can reach public" || echo "   ❌ Private cannot reach public"

# Show final state
echo "6. Final VPC state:"
sudo ./vpcctl list-vpcs

# Cleanup
echo "7. Cleaning up..."
sudo ./vpcctl delete-vpc --name fixed-test

echo "=== TEST COMPLETE ==="
