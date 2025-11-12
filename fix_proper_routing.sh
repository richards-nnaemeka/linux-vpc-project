#!/bin/bash

echo "=== PROPER ROUTING FIX ==="

# Create test VPC
sudo ./vpcctl delete-vpc --name properfix 2>/dev/null || true
sudo ./vpcctl create-vpc --name properfix --cidr 10.50.0.0/16

# Create subnets
sudo ./vpcctl add-subnet --vpc properfix --name net1 --cidr 10.50.1.0/24 --type public
sudo ./vpcctl add-subnet --vpc properfix --name net2 --cidr 10.50.2.0/24 --type private

sleep 2

echo "1. Current state:"
echo "   Bridge IPs:"
ip addr show br-properfix
echo "   Namespace routes:"
sudo ip netns exec ns-properfix-net ip route show
sudo ip netns exec ns-properfix-net ip route show

echo "2. Fixing bridge configuration..."
# Remove all IPs from bridge
ip addr flush dev br-properfix

# Add IPs for EACH subnet on the bridge (acting as router)
ip addr add 10.50.1.1/24 dev br-properfix
ip addr add 10.50.2.1/24 dev br-properfix

echo "3. Updated bridge configuration:"
ip addr show br-properfix

echo "4. Testing connectivity with proper gateway setup..."
sudo ip netns exec ns-properfix-net ping -c 3 -W 1 10.50.2.2 && echo "   ✅ SUCCESS: net1 can reach net2" || echo "   ❌ FAILED: net1 cannot reach net2"

# If still failing, let's debug further
if ! sudo ip netns exec ns-properfix-net ping -c 1 -W 1 10.50.2.2 >/dev/null 2>&1; then
    echo "5. Debugging further..."
    echo "   Checking ARP tables:"
    sudo ip netns exec ns-properfix-net ip neigh show
    sudo ip netns exec ns-properfix-net ip neigh show
    
    echo "   Bridge forwarding:"
    bridge fdb show br-properfix
    
    echo "   Trying manual ARP entries..."
    # Get MAC addresses
    MAC1=$(sudo ip netns exec ns-properfix-net ip link show vn-properfix-net | grep link/ether | awk '{print $2}')
    MAC2=$(sudo ip netns exec ns-properfix-net ip link show vn-properfix-net | grep link/ether | awk '{print $2}')
    
    # Add static forwarding
    bridge fdb add $MAC2 dev vh-properfix-net
    bridge fdb add $MAC1 dev vh-properfix-net
fi

# Cleanup
sudo ./vpcctl delete-vpc --name properfix
echo "=== FIX COMPLETE ==="
