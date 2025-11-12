#!/bin/bash

echo "=== Setting up VPC Environment ==="

# Check if running as root
if [ "$EUID" -ne 0 ]; then
    echo "Please run as root or with sudo"
    exit 1
fi

# Install required packages
echo "Installing required packages..."
apt update
apt install -y python3 curl iptables

# Make scripts executable
chmod +x vpcctl
chmod +x scripts/*.sh
chmod +x test_complete.sh

# Install vpcctl globally
cp vpcctl /usr/local/bin/

echo "=== Setup complete ==="
echo "You can now run: sudo ./test_complete.sh"
