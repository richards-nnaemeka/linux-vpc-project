#!/bin/bash

echo "=== FIXING VPC ROUTING ==="

# Disable ICMP redirects which are causing issues
echo "1. Disabling ICMP redirects..."
sysctl -w net.ipv4.conf.all.send_redirects=0
sysctl -w net.ipv4.conf.default.send_redirects=0

# For each bridge, disable redirects on the bridge interface
for bridge in $(ip link show type bridge | grep -E "br-" | awk -F: '{print $2}' | tr -d ' '); do
    echo "   Disabling redirects on $bridge"
    sysctl -w net.ipv4.conf.$bridge.send_redirects=0
done

# Enable proxy ARP to help with routing between subnets
echo "2. Enabling proxy ARP on bridges..."
for bridge in $(ip link show type bridge | grep -E "br-" | awk -F: '{print $2}' | tr -d ' '); do
    echo "   Enabling proxy ARP on $bridge"
    echo 1 > /proc/sys/net/ipv4/conf/$bridge/proxy_arp
done

# Add proper forwarding rules
echo "3. Setting up forwarding rules..."
echo 1 > /proc/sys/net/ipv4/ip_forward

# Clear any existing problematic routes
echo "4. Checking bridge configurations..."
for bridge in $(ip link show type bridge | grep -E "br-" | awk -F: '{print $2}' | tr -d ' '); do
    echo "   Bridge $bridge configuration:"
    ip addr show dev $bridge
done

echo "=== ROUTING FIX APPLIED ==="
