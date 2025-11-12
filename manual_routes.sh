#!/bin/bash

echo "🔧 MANUALLY ADDING ROUTES"
echo "========================"

# Get bridge IP
BRIDGE_IP="10.100.0.1"

# Get clean namespace names
NAMESPACES=($(sudo ip netns list 2>/dev/null | awk '{print $1}' | grep -v "^("))

echo "Found namespaces: ${NAMESPACES[@]}"

for src_ns in "${NAMESPACES[@]}"; do
    echo "Processing source: $src_ns"
    
    # Get source interface
    src_iface=$(sudo ip netns exec "$src_ns" ip link show 2>/dev/null | grep "vn-" | cut -d: -f2 | tr -d ' ' | head -1)
    echo "  Source interface: $src_iface"
    
    for dst_ns in "${NAMESPACES[@]}"; do
        if [[ "$src_ns" != "$dst_ns" ]]; then
            # Get destination IP
            dst_ip=$(sudo ip netns exec "$dst_ns" ip addr show 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
            if [[ -n "$dst_ip" ]]; then
                dst_network=$(echo "$dst_ip" | cut -d. -f1-3)
                echo "  Adding route to $dst_network.0/24 via $BRIDGE_IP"
                
                # Add the route
                sudo ip netns exec "$src_ns" ip route add "${dst_network}.0/24" via "$BRIDGE_IP" dev "$src_iface"
            fi
        fi
    done
done

echo -e "\n✅ Manual routes added"
echo -e "\nTesting connectivity:"

for src_ns in "${NAMESPACES[@]}"; do
    for dst_ns in "${NAMESPACES[@]}"; do
        if [[ "$src_ns" != "$dst_ns" ]]; then
            dst_ip=$(sudo ip netns exec "$dst_ns" ip addr show 2>/dev/null | grep "inet " | awk '{print $2}' | cut -d'/' -f1 | head -1)
            if [[ -n "$dst_ip" ]]; then
                echo -n "$src_ns -> $dst_ns ($dst_ip): "
                if sudo ip netns exec "$src_ns" ping -c 1 -W 1 "$dst_ip" >/dev/null 2>&1; then
                    echo -e "✅"
                else
                    echo -e "❌"
                fi
            fi
        fi
    done
done
