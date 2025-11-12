#!/bin/bash

echo "=== FINAL VPC TEST WITH CORRECT SYNTAX ==="

# Clean up first
echo "1. Cleaning up..."
sudo ./vpcctl delete-vpc --name final-test 2>/dev/null || true
sleep 2

# Apply routing fix
echo "2. Applying routing fix..."
sudo ./fix_routing.sh

# Create test VPC
echo "3. Creating test VPC..."
sudo ./vpcctl create-vpc --name final-test --cidr 10.100.0.0/16

# Create subnets with CORRECT syntax
echo "4. Creating subnets..."
sudo ./vpcctl add-subnet --vpc final-test --name public --cidr 10.100.1.0/24 --type public
sudo ./vpcctl add-subnet --vpc final-test --name private --cidr 10.100.2.0/24 --type private

# Wait for network to settle
sleep 2

# Verify creation
echo "5. Verifying creation..."
echo "   Network namespaces:"
ip netns list
echo "   Bridges:"
ip link show type bridge | grep br-

# Test connectivity
echo "6. Testing connectivity..."

# Test gateway connectivity first
echo "   Testing gateway access:"
sudo ip netns exec ns-final-test-public ping -c 2 -W 1 10.100.1.1 && echo "   ✅ Public can reach gateway" || echo "   ❌ Public cannot reach gateway"
sudo ip netns exec ns-final-test-private ping -c 2 -W 1 10.100.2.1 && echo "   ✅ Private can reach gateway" || echo "   ❌ Private cannot reach gateway"

# Test inter-subnet connectivity
echo "   Testing inter-subnet connectivity:"
sudo ip netns exec ns-final-test-public ping -c 2 -W 1 10.100.2.2 && echo "   ✅ Public can reach private" || echo "   ❌ Public cannot reach private"
sudo ip netns exec ns-final-test-private ping -c 2 -W 1 10.100.1.2 && echo "   ✅ Private can reach public" || echo "   ❌ Private cannot reach public"

# Test web servers
echo "7. Testing web servers..."
sudo ./vpcctl deploy-web --vpc final-test --subnet public --port 8080
sudo ./vpcctl deploy-web --vpc final-test --subnet private --port 8081

sleep 3

echo "8. Testing web connectivity..."
# Check if web servers are running
echo "   Web server processes:"
ps aux | grep "http.server" | grep -v grep || echo "   No web servers found"

# Test web access
if sudo ip netns exec ns-final-test-private curl -s --connect-timeout 3 http://10.100.1.2:8080 >/dev/null 2>&1; then
    echo "   ✅ Private can access public web server"
else
    echo "   ❌ Private cannot access public web server"
    # Try alternative method
    echo "   Alternative test:"
    sudo ip netns exec ns-final-test-private wget -q -O- --timeout=3 http://10.100.1.2:8080 && echo "   ✅ wget succeeded" || echo "   ❌ wget failed"
fi

# Show final state
echo "9. Final VPC state:"
sudo ./vpcctl list-vpcs

# Cleanup
echo "10. Cleaning up..."
sudo ./vpcctl delete-vpc --name final-test

echo "=== TEST COMPLETE ==="
