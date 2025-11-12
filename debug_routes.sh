#!/bin/bash

echo "🔍 DEBUGGING ROUTE ISSUES"
echo "========================"

# Test current setup
echo "1. Testing manual route addition:"

NS1="ns-de-fr-cb3"
NS2="ns-de-ba-790"
BRIDGE_IP="10.200.0.1"

echo -e "\n2. Checking interfaces:"
echo "Namespace $NS1 interfaces:"
sudo ip netns exec "$NS1" ip link show | grep -E "(vn-|state)"

echo -e "\nNamespace $NS2 interfaces:"
sudo ip netns exec "$NS2" ip link show | grep -E "(vn-|state)"

echo -e "\n3. Testing route command manually:"
IFACE1=$(sudo ip netns exec "$NS1" ip link show | grep "vn-" | head -1 | cut -d: -f2 | awk '{print $1}')
IFACE2=$(sudo ip netns exec "$NS2" ip link show | grep "vn-" | head -1 | cut -d: -f2 | awk '{print $1}')

echo "Interface in $NS1: $IFACE1"
echo "Interface in $NS2: $IFACE2"

echo -e "\n4. Trying to add route from $NS1 to $NS2:"
sudo ip netns exec "$NS1" ip route add "10.200.2.0/24" via "$BRIDGE_IP" dev "$IFACE1"
if [ $? -eq 0 ]; then
    echo "✅ Route added successfully!"
else
    echo "❌ Route addition failed"
    # Try with different syntax
    echo "Trying alternative syntax..."
    sudo ip netns exec "$NS1" ip route show
fi

echo -e "\n5. Current routes in namespaces:"
echo "Routes in $NS1:"
sudo ip netns exec "$NS1" ip route show

echo -e "\nRoutes in $NS2:"
sudo ip netns exec "$NS2" ip route show

echo -e "\n6. Testing ARP:"
echo "ARP table in $NS1:"
sudo ip netns exec "$NS1" arp -a

echo -e "\nARP table in $NS2:"
sudo ip netns exec "$NS2" arp -a
