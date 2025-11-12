#!/bin/bash

echo "🔍 CHECKING ROUTES AND CONNECTIVITY (FIXED)"
echo "==========================================="

VPC="test"

echo -e "\n1. Bridge status:"
sudo ip addr show br-$VPC 2>/dev/null || echo "Bridge br-$VPC not found"

echo -e "\n2. Clean namespaces:"
sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("

echo -e "\n3. Checking each namespace:"
for ns in $(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("); do
    echo -e "\n--- $ns ---"
    echo "IP addresses:"
    sudo ip netns exec "$ns" ip addr show 2>/dev/null | grep "inet " | awk '{print "  "$2}'
    echo "Routes:"
    sudo ip netns exec "$ns" ip route 2>/dev/null | sed 's/^/  /' || echo "  (no routes)"
    echo "Interfaces:"
    sudo ip netns exec "$ns" ip link show 2>/dev/null | grep -E "(vn-|state UP)" | head -3
done

echo -e "\n4. Testing connectivity manually:"
NAMESPACES=($(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("))

if [[ ${#NAMESPACES[@]} -ge 2 ]]; then
    NS1="${NAMESPACES[0]}"
    NS2="${NAMESPACES[1]}"
    
    IP1=$(sudo ip netns exec "$NS1" ip addr show 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    IP2=$(sudo ip netns exec "$NS2" ip addr show 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    
    echo "Namespace 1: $NS1 -> $IP1"
    echo "Namespace 2: $NS2 -> $IP2"
    
    if [[ -n "$IP1" && -n "$IP2" ]]; then
        echo -n "Ping $NS1 -> $NS2: "
        sudo ip netns exec "$NS1" ping -c 1 -W 2 "$IP2" >/dev/null 2>&1 && echo "✅" || echo "❌"
        
        echo -n "Ping $NS2 -> $NS1: "
        sudo ip netns exec "$NS2" ping -c 1 -W 2 "$IP1" >/dev/null 2>&1 && echo "✅" || echo "❌"
    else
        echo "❌ Could not get IP addresses"
    fi
else
    echo "❌ Need at least 2 namespaces for testing"
fi

echo -e "\n5. Bridge connections:"
sudo bridge link show 2>/dev/null | grep -A2 "br-$VPC" || echo "No bridge connections"
