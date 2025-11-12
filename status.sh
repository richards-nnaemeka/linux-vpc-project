#!/bin/bash

echo "🔍 CURRENT STATUS"
echo "================"

echo -e "\n🌉 Bridges:"
sudo ip link show type bridge 2>/dev/null | grep "br-" || echo "  None"

echo -e "\n📦 Namespaces:"
sudo ip netns list || echo "  None"

echo -e "\n🔗 Veth pairs:"
sudo ip link show 2>/dev/null | grep "veth-" | head -5 || echo "  None"

echo -e "\n🖥️ Running servers:"
ps aux | grep "http.server" | grep -v grep || echo "  None"

echo -e "\n🌐 IP Forwarding:"
cat /proc/sys/net/ipv4/ip_forward
