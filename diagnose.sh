#!/bin/bash
echo "=== Network Diagnostic ==="

echo "1. Bridges:"
ip link show type bridge
echo ""

echo "2. Bridge details:"
for bridge in $(ip link show type bridge | grep -o 'br-[^:]*'); do
    echo "Bridge $bridge:"
    ip addr show dev $bridge
    echo "---"
done
echo ""

echo "3. Namespaces:"
ip netns list
echo ""

echo "4. Namespace network config:"
for ns in $(ip netns list); do
    echo "Namespace $ns:"
    echo "  Interfaces:"
    sudo ip netns exec $ns ip addr show
    echo "  Routes:"
    sudo ip netns exec $ns ip route
    echo "---"
done
echo ""

echo "5. Global routes:"
ip route
echo ""

echo "6. iptables in namespaces:"
for ns in $(ip netns list); do
    echo "Namespace $ns iptables:"
    sudo ip netns exec $ns iptables -L -n
    echo "---"
done
