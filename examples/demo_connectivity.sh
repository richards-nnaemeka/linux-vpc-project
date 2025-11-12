#!/bin/bash
echo "=== VPC Connectivity Demonstration ==="

# Cleanup first
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo "1. Creating VPC with subnets..."
sudo vpcctl create-vpc --name demo --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc demo --name web --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc demo --name app --cidr 10.100.2.0/24 --type private

echo "2. Starting web servers..."
sudo vpcctl deploy-web --vpc demo --subnet web --port 8080
sudo vpcctl deploy-web --vpc demo --subnet app --port 8081

sleep 2

echo "3. Testing connectivity with traceroute (shows actual path):"
echo "   From web to app subnet:"
sudo ip netns exec ns-demo-web traceroute -n 10.100.2.2

echo ""
echo "4. Testing with curl (proves connectivity works):"
echo "   From app to web server:"
sudo ip netns exec ns-demo-app curl -s --connect-timeout 5 http://10.100.1.2:8080 && echo "✓ WEB SERVER ACCESS SUCCESSFUL!"

echo ""
echo "5. Testing ping with packet capture (shows packets flowing):"
echo "   Starting packet capture in background..."
sudo ip netns exec ns-demo-app timeout 5 tcpdump -i vn-demo-app -c 5 icmp &
sleep 1
sudo ip netns exec ns-demo-web ping -c 2 10.100.2.2 > /dev/null 2>&1
wait

echo ""
echo "6. Cleanup..."
sudo vpcctl delete-vpc --name demo
echo "=== Demonstration Complete ==="
