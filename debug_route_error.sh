#!/bin/bash

echo "🔍 GETTING EXACT ROUTE ERROR"
echo "============================"

NS1="ns-fi-we-a4c"
NS2="ns-fi-ap-753"
BRIDGE_IP="10.100.0.1"

echo "1. Testing route command and capturing exact error:"
echo "Command: sudo ip netns exec $NS1 ip route add 10.100.2.0/24 via $BRIDGE_IP"
sudo ip netns exec "$NS1" ip route add "10.100.2.0/24" via "$BRIDGE_IP"

echo -e "\n2. Testing with interface specified:"
IFACE1=$(sudo ip netns exec "$NS1" ip link show 2>/dev/null | grep "vn-" | head -1 | cut -d: -f2 | awk '{print $1}' | cut -d'@' -f1)
echo "Interface: $IFACE1"
echo "Command: sudo ip netns exec $NS1 ip route add 10.100.2.0/24 via $BRIDGE_IP dev $IFACE1"
sudo ip netns exec "$NS1" ip route add "10.100.2.0/24" via "$BRIDGE_IP" dev "$IFACE1"

echo -e "\n3. Checking current routes:"
echo "Routes in $NS1:"
sudo ip netns exec "$NS1" ip route show

echo -e "\n4. Checking if there's a conflicting route:"
echo "Checking for existing 10.100.2.0/24 route:"
sudo ip netns exec "$NS1" ip route show | grep "10.100.2.0/24" || echo "No existing route"

echo -e "\n5. Testing basic connectivity:"
echo -n "Can $NS1 reach bridge ($BRIDGE_IP)? "
sudo ip netns exec "$NS1" ping -c 1 -W 1 "$BRIDGE_IP" >/dev/null 2>&1 && echo "✅" || echo "❌"
