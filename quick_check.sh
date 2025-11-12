#!/bin/bash

echo "=== QUICK VPC CHECK ==="

# Check current state
echo "1. Current system state:"
echo "Bridges:"
ip link show type bridge 2>/dev/null | grep -E "^[0-9]+:" || echo "   None"
echo "Namespaces:"
ip netns list || echo "   None"

# Test basic vpcctl functionality
echo ""
echo "2. Testing vpcctl basic commands..."
if ./vpcctl --help >/dev/null 2>&1 || ./vpcctl -h >/dev/null 2>&1; then
    echo "   ✅ vpcctl executable"
else
    echo "   ❌ vpcctl not working"
fi

# Try to create a test VPC
echo ""
echo "3. Testing VPC creation..."
./vpcctl create-vpc quick-test 192.168.200.0/24 eth0 2>&1 | head -5

if ip link show br-quick-test >/dev/null 2>&1; then
    echo "   ✅ VPC creation successful"
    
    # Test subnet creation
    ./vpcctl create-subnet quick-test test-sub 192.168.200.0/24 public 2>&1 | head -5
    
    if ip netns list | grep -q ns-quick-test-test-sub; then
        echo "   ✅ Subnet creation successful"
        
        # Test connectivity
        if ip netns exec ns-quick-test-test-sub ping -c 1 -W 1 192.168.200.1 >/dev/null 2>&1; then
            echo "   ✅ Basic connectivity working"
        else
            echo "   ❌ Connectivity test failed"
        fi
    else
        echo "   ❌ Subnet creation failed"
    fi
    
    # Cleanup
    ./vpcctl delete-vpc quick-test 2>/dev/null || true
else
    echo "   ❌ VPC creation failed"
fi

echo ""
echo "=== CHECK COMPLETE ==="
