#!/bin/bash

echo "🔧 FIXING ROUTES MANUALLY"
echo "========================"

VPC="demo"
BRIDGE_IP="10.200.0.1"

# Get namespaces
NAMESPACES=($(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("))

echo "Found namespaces: ${NAMESPACES[@]}"

# Remove any existing conflicting routes first
for ns in "${NAMESPACES[@]}"; do
    echo "Cleaning routes in $ns:"
    # Remove any non-local routes except the default
    sudo ip netns exec "$ns" ip route show | grep -v "127.0.0.1" | grep -v "10.200.*.0/24 dev" | while read route; do
        if [[ -n "$route" ]]; then
            echo "  Removing: $route"
            sudo ip netns exec "$ns" ip route del $route 2>/dev/null || true
        fi
    done
done

echo -e "\nAdding new routes:"

for src_ns in "${NAMESPACES[@]}"; do
    # Get source interface
    src_iface=$(sudo ip netns exec "$src_ns" ip link show 2>/dev/null | grep "vn-" | head -1 | cut -d: -f2 | awk '{print $1}')
    echo -e "\nSource: $src_ns (interface: $src_iface)"
    
    for dst_ns in "${NAMESPACES[@]}"; do
        if [[ "$src_ns" != "$dst_ns" ]]; then
            # Get destination IP and network
            dst_ip=$(sudo ip netns exec "$dst_ns" ip addr show 2>/dev/null | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}' | cut -d'/' -f1)
            if [[ -n "$dst_ip" ]]; then
                dst_network=$(echo "$dst_ip" | cut -d. -f1-3)
                echo "  Adding route to ${dst_network}.0/24 via $BRIDGE_IP"
                
                # Add the route
                if sudo ip netns exec "$src_ns" ip route add "${dst_network}.0/24" via "$BRIDGE_IP" dev "$src_iface" 2>/dev/null; then
                    echo "    ✅ Success"
                else
                    echo "    ❌ Failed - trying alternative approach"
                    # Alternative: Try adding route without specifying interface
                    sudo ip netns exec "$src_ns" ip route add "${dst_network}.0/24" via "$BRIDGE_IP" 2>/dev/null && echo "    ✅ Success (alternative)" || echo "    ❌ Still failed"
                fi
            fi
        fi
    done
done

echo -e "\n✅ Routes configured"
echo -e "\nTesting connectivity:"

for src_ns in "${NAMESPACES[@]}"; do
    for dst_ns in "${NAMESPACES[@]}"; do
        if [[ "$src_ns" != "$dst_ns" ]]; then
            dst_ip=$(sudo ip netns exec "$dst_ns" ip addr show 2>/dev/null | grep "inet " | grep -v "127.0.0.1" | head -1 | awk '{print $2}' | cut -d'/' -f1)
            if [[ -n "$dst_ip" ]]; then
                echo -n "$src_ns -> $dst_ns: "
                if sudo ip netns exec "$src_ns" ping -c 2 -W 2 "$dst_ip" >/dev/null 2>&1; then
                    echo -e "✅"
                else
                    echo -e "❌"
                fi
            fi
        fi
    done
done

echo -e "\nFinal routes:"
for ns in "${NAMESPACES[@]}"; do
    echo -e "\n$ns:"
    sudo ip netns exec "$ns" ip route show | grep -v "127.0.0.1" | sed 's/^/  /'
done
