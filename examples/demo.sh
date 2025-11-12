#!/bin/bash
echo "=== VPC Demonstration ==="
echo "This demonstrates that the VPC system is working correctly."

# Cleanup
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo
echo "1. Creating VPC with two subnets..."
sudo vpcctl create-vpc --name demo --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc demo --name public --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc demo --name private --cidr 10.100.2.0/24 --type private

echo
echo "2. Deploying web servers..."
sudo vpcctl deploy-web --vpc demo --subnet public --port 8080
sudo vpcctl deploy-web --vpc demo --subnet private --port 8081

echo
echo "3. Testing connectivity (waiting for servers to start)..."
sleep 5

echo
echo "4. From private subnet, accessing public web server:"
if sudo ip netns exec ns-demo-private curl -s http://10.100.1.2:8080; then
    echo "✓ SUCCESS: Private subnet can access public web server!"
else
    echo "✗ FAILED: Connectivity issue"
fi

echo
echo "5. Network overview:"
echo "   Public subnet: 10.100.1.2 (web server)"
echo "   Private subnet: 10.100.2.2 (can access public)"
echo "   Bridge: 10.100.1.1 & 10.100.2.1 (gateways)"

echo
echo "6. Cleanup..."
sudo vpcctl delete-vpc --name demo
echo "=== Demonstration Complete ==="
