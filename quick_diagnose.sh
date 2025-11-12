#!/bin/bash

echo "🔍 QUICK DIAGNOSE"
echo "================="

echo -e "\n1. Checking bridges:"
ip link show type bridge 2>/dev/null | grep "br-"

echo -e "\n2. Checking namespaces:"
ip netns list

echo -e "\n3. Checking veth pairs:"
ip link show 2>/dev/null | grep "veth-" | head -10

echo -e "\n4. Checking routes in namespaces:"
for ns in $(ip netns list); do
    echo -e "\nNamespace: $ns"
    echo "IP addresses:"
    sudo ip netns exec $ns ip addr show | grep "inet " | awk '{print "  "$2}'
    echo "Routes:"
    sudo ip netns exec $ns ip route 2>/dev/null | sed 's/^/  /'
done

echo -e "\n5. Testing connectivity:"
WEB_NS=$(ip netns list | grep web | head -1)
APP_NS=$(ip netns list | grep app | head -1)

if [ -n "$WEB_NS" ] && [ -n "$APP_NS" ]; then
    WEB_IP=$(sudo ip netns exec $WEB_NS ip addr show | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    APP_IP=$(sudo ip netns exec $APP_NS ip addr show | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
    
    echo "Web IP: $WEB_IP, App IP: $APP_IP"
    echo -n "Web -> App: "
    sudo ip netns exec $WEB_NS ping -c 1 -W 1 $APP_IP >/dev/null 2>&1 && echo "✅" || echo "❌"
fi
