#!/bin/bash

echo "🔍 DEBUGGING ROUTE COMMAND"
echo "=========================="

NS1="ns-wo-we-0bb"
NS2="ns-wo-ap-d12"
BRIDGE_IP="10.100.0.1"

echo "1. Testing manual route addition:"
echo "Source: $NS1"
echo "Destination network: 10.100.2.0/24"
echo "Gateway: $BRIDGE_IP"

# Get the clean interface name
IFACE1=$(sudo ip netns exec "$NS1" ip link show 2>/dev/null | grep "vn-" | head -1 | cut -d: -f2 | awk '{print $1}' | cut -d'@' -f1)
echo "Interface: $IFACE1"

echo -e "\n2. Trying route command:"
echo "Command: sudo ip netns exec $NS1 ip route add 10.100.2.0/24 via $BRIDGE_IP dev $IFACE1"
sudo ip netns exec "$NS1" ip route add "10.100.2.0/24" via "$BRIDGE_IP" dev "$IFACE1"

if [ $? -ne 0 ]; then
    echo -e "\n❌ Command failed. Let's check why:"
    
    echo -e "\n3. Checking if interface exists and is up:"
    sudo ip netns exec "$NS1" ip link show dev "$IFACE1"
    
    echo -e "\n4. Checking if gateway is reachable:"
    sudo ip netns exec "$NS1" ping -c 1 -W 1 "$BRIDGE_IP"
    
    echo -e "\n5. Checking current ARP table:"
    sudo ip netns exec "$NS1" arp -a
    
    echo -e "\n6. Alternative: Try without specifying interface:"
    sudo ip netns exec "$NS1" ip route add "10.100.2.0/24" via "$BRIDGE_IP"
fi

echo -e "\n7. Current routes in namespaces:"
echo "$NS1 routes:"
sudo ip netns exec "$NS1" ip route show

echo -e "\n$NS2 routes:"
sudo ip netns exec "$NS2" ip route show
