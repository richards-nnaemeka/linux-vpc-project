#!/bin/bash

echo "🔍 CURRENT VPC INFRASTRUCTURE STATUS"
echo "===================================="

# Check bridges
echo ""
echo "🌉 BRIDGES (VPC ROUTERS):"
ip link show type bridge 2>/dev/null | grep "br-" | while read line; do
    bridge=$(echo $line | cut -d: -f2 | tr -d ' ')
    state=$(echo $line | grep -o "state [A-Z]*" | cut -d' ' -f2)
    echo "  🔗 $bridge - State: $state"
done

# Check namespaces
echo ""
echo "📦 NETWORK NAMESPACES (SUBNETS):"
ip netns list 2>/dev/null | while read ns; do
    echo "  📁 $ns"
    
    # Show IP addresses in namespace
    ips=$(sudo ip netns exec $ns ip addr show 2>/dev/null | grep "inet " | awk '{print $2}')
    for ip in $ips; do
        echo "    📍 $ip"
    done
    
    # Show routes
    echo "    🛣️ Routes:"
    sudo ip netns exec $ns ip route 2>/dev/null | sed 's/^/      /'
done

# Check veth pairs
echo ""
echo "🔗 VETH PAIRS:"
ip link show 2>/dev/null | grep "veth-" | while read line; do
    veth=$(echo $line | cut -d: -f2 | tr -d ' ')
    state=$(echo $line | grep -o "state [A-Z]*" | cut -d' ' -f2)
    master=$(echo $line | grep -o "master [^ ]*" | cut -d' ' -f2 || echo "none")
    echo "  🔌 $veth - State: $state - Master: $master"
done

# Check running processes in namespaces
echo ""
echo "🚀 RUNNING APPLICATIONS:"
ip netns list 2>/dev/null | while read ns; do
    processes=$(sudo ip netns exec $ns ps aux 2>/dev/null | grep -E "(http.server|python)" | grep -v grep || true)
    if [ -n "$processes" ]; then
        echo "  🖥️ $ns:"
        echo "$processes" | sed 's/^/    /'
    fi
done

# Check iptables rules
echo ""
echo "🛡️ FIREWALL RULES (NAT):"
sudo iptables -t nat -L -n -v 2>/dev/null | grep -E "(MASQUERADE|br-)" | head -10 | sed 's/^/  /'

echo ""
echo "📊 SUMMARY:"
echo "  Bridges: $(ip link show type bridge 2>/dev/null | grep -c "br-")"
echo "  Namespaces: $(ip netns list 2>/dev/null | wc -l)"
echo "  Veth pairs: $(ip link show 2>/dev/null | grep -c "veth-")"
