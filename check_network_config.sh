#!/bin/bash

echo "🔍 CHECKING NETWORK CONFIGURATION"
echo "================================"

echo "1. Bridge configuration:"
sudo ip addr show br-final

echo -e "\n2. Namespace configurations:"
for ns in $(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("); do
    echo "--- $ns ---"
    sudo ip netns exec "$ns" ip addr show | grep -E "(vn-|inet)" | head -5
    echo ""
done

echo -e "\n3. Bridge connections:"
sudo bridge link show br-final 2>/dev/null || echo "No bridge connections"

echo -e "\n4. ARP tables:"
for ns in $(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("); do
    echo "--- $ns ARP ---"
    sudo ip netns exec "$ns" arp -a 2>/dev/null || echo "No ARP entries"
    echo ""
done

echo -e "\n5. IP forwarding:"
cat /proc/sys/net/ipv4/ip_forward
