#!/bin/bash

echo "=== FIXING INTER-SUBNET CONNECTIVITY ==="

# Create test VPC
sudo ./vpcctl delete-vpc --name fix-test 2>/dev/null || true
sudo ./vpcctl create-vpc --name fix-test --cidr 10.8.0.0/16

# Create subnets
sudo ./vpcctl add-subnet --vpc fix-test --name a --cidr 10.8.1.0/24 --type public
sudo ./vpcctl add-subnet --vpc fix-test --name b --cidr 10.8.2.0/24 --type private

sleep 2

echo "1. Current bridge state:"
bridge link show br-fix-test

echo "2. Applying inter-subnet fixes..."

# Enable proxy ARP on the bridge to help with routing
echo 1 > /proc/sys/net/ipv4/conf/br-fix-test/proxy_arp

# Disable bridge filtering
echo 0 > /proc/sys/net/bridge/bridge-nf-call-iptables

# Add routes if needed (sometimes the bridge needs explicit routes)
ip route add 10.8.1.0/24 dev br-fix-test scope link 2>/dev/null || true
ip route add 10.8.2.0/24 dev br-fix-test scope link 2>/dev/null || true

echo "3. Testing connectivity after fixes..."

# Test A -> B
echo "   Testing A -> B:"
sudo ip netns exec ns-fix-test-a ping -c 3 -W 1 10.8.2.2 && echo "   ✅ SUCCESS: A can reach B" || echo "   ❌ FAILED: A cannot reach B"

# Test B -> A  
echo "   Testing B -> A:"
sudo ip netns exec ns-fix-test-b ping -c 3 -W 1 10.8.1.2 && echo "   ✅ SUCCESS: B can reach A" || echo "   ❌ FAILED: B cannot reach A"

# If still failing, let's debug further
if ! sudo ip netns exec ns-fix-test-a ping -c 1 -W 1 10.8.2.2 >/dev/null 2>&1; then
    echo "4. Debugging the issue..."
    
    echo "   Checking ARP tables:"
    echo "   Subnet A ARP:"
    sudo ip netns exec ns-fix-test-a ip neigh show
    echo "   Subnet B ARP:"
    sudo ip netns exec ns-fix-test-b ip neigh show
    
    echo "   Trying to add static ARP entries..."
    sudo ip netns exec ns-fix-test-a arp -s 10.8.2.2 12:3d:a4:6c:0d:7c 2>/dev/null || echo "   Could not set static ARP"
    sudo ip netns exec ns-fix-test-b arp -s 10.8.1.2 12:3d:a4:6c:0d:7c 2>/dev/null || echo "   Could not set static ARP"
    
    echo "   Testing with static ARP:"
    sudo ip netns exec ns-fix-test-a ping -c 2 -W 1 10.8.2.2
fi

# Cleanup
sudo ./vpcctl delete-vpc --name fix-test
echo "=== FIX COMPLETE ==="
