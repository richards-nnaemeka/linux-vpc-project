#!/bin/bash

echo "🔍 CHECKING ROUTES AND CONNECTIVITY"
echo "==================================="

VPC="test"

echo -e "\n1. Bridge status:"
sudo ip addr show br-$VPC 2>/dev/null || echo "Bridge br-$VPC not found"

echo -e "\n2. Namespaces:"
sudo ip netns list

echo -e "\n3. Checking each namespace:"
for ns in $(sudo ip netns list); do
    echo -e "\n--- $ns ---"
    echo "IP addresses:"
    sudo ip netns exec $ns ip addr show | grep "inet " | awk '{print "  "$2}'
    echo "Routes:"
    sudo ip netns exec $ns ip route 2>/dev/null | sed 's/^/  /'
    echo "Interfaces:"
    sudo ip netns exec $ns ip link show | grep -E "(vn-|state)" | head -5
done

echo -e "\n4. Testing connectivity manually:"
NS1=$(sudo ip netns list | head -1)
NS2=$(sudo ip netns list | tail -1)

if [[ -n "$NS1" && -n "$NS2" ]]; then
    IP1=$(sudo ip netns exec $NS1 ip addr show | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    IP2=$(sudo ip netns exec $NS2 ip addr show | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    
    echo "Namespace 1: $NS1 -> $IP1"
    echo "Namespace 2: $NS2 -> $IP2"
    
    echo -n "Ping $NS1 -> $NS2: "
    sudo ip netns exec $NS1 ping -c 1 -W 2 $IP2 >/dev/null 2>&1 && echo "✅" || echo "❌"
    
    echo -n "Ping $NS2 -> $NS1: "
    sudo ip netns exec $NS2 ping -c 1 -W 2 $IP1 >/dev/null 2>&1 && echo "✅" || echo "❌"
fi

echo -e "\n5. Bridge connections:"
sudo bridge link show 2>/dev/null | grep -A2 "br-$VPC" || echo "No bridge connections"
