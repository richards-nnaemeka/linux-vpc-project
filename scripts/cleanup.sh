#!/bin/bash

echo "=== Cleaning up all VPC resources ==="

# Stop all web servers
pkill -f "python3 -m http.server" 2>/dev/null || true

# Delete all namespaces
for ns in $(ip netns list 2>/dev/null | awk '{print $1}'); do
    echo "Removing namespace: $ns"
    ip netns del "$ns" 2>/dev/null || true
done

# Delete all bridges
for bridge in $(ip link show type bridge 2>/dev/null | grep -o 'br-[^:]*' | uniq); do
    echo "Removing bridge: $bridge"
    ip link set "$bridge" down 2>/dev/null
    ip link del "$bridge" 2>/dev/null || true
done

# Delete all veth interfaces
for iface in $(ip link show 2>/dev/null | grep -E 'vh-|vn-|peer-' | grep -o '[^:]*:' | tr -d ':'); do
    echo "Removing interface: $iface"
    ip link del "$iface" 2>/dev/null || true
done

# Cleanup iptables
iptables -F 2>/dev/null || true
iptables -t nat -F 2>/dev/null || true

# Remove config directory
rm -rf ~/.vpcctl

echo "=== Cleanup complete ==="
