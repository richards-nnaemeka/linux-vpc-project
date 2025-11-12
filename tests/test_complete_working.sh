#!/bin/bash
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

log_success() { echo -e "${GREEN}✓ $1${NC}"; }
log_error() { echo -e "${RED}✗ $1${NC}"; }
log_info() { echo -e "${BLUE}➜ $1${NC}"; }

echo "========================================"
echo "    Linux VPC Complete Working Test"
echo "========================================"

# Cleanup first
log_info "Cleaning up previous resources..."
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo
echo "=== TEST 1: VPC Creation ==="
log_info "Creating VPC..."
sudo vpcctl create-vpc --name demo --cidr 10.100.0.0/16
sudo vpcctl add-subnet --vpc demo --name web --cidr 10.100.1.0/24 --type public
sudo vpcctl add-subnet --vpc demo --name app --cidr 10.100.2.0/24 --type private

log_info "Listing VPCs..."
sudo vpcctl list-vpcs

echo
echo "=== TEST 2: Network Debugging ==="
log_info "Checking network setup..."
echo "Bridge details:"
ip addr show br-demo
echo ""
echo "Namespaces:"
ip netns list
echo ""
echo "Web namespace network:"
sudo ip netns exec ns-demo-web ip addr show
echo ""
echo "App namespace network:"
sudo ip netns exec ns-demo-app ip addr show
echo ""
echo "Web namespace routes:"
sudo ip netns exec ns-demo-web ip route
echo ""
echo "App namespace routes:"
sudo ip netns exec ns-demo-app ip route

echo
echo "=== TEST 3: Basic Connectivity ==="
log_info "Testing gateway connectivity..."

# Test web namespace to its gateway
if sudo ip netns exec ns-demo-web ping -c 2 -W 1 10.100.1.1 > /dev/null 2>&1; then
    log_success "Web namespace can reach its gateway"
else
    log_error "Web namespace cannot reach its gateway"
fi

# Test app namespace to its gateway  
if sudo ip netns exec ns-demo-app ping -c 2 -W 1 10.100.2.1 > /dev/null 2>&1; then
    log_success "App namespace can reach its gateway"
else
    log_error "App namespace cannot reach its gateway"
fi

echo
echo "=== TEST 4: Inter-Subnet Connectivity ==="
log_info "Testing connectivity between subnets..."

# Test from web to app
if sudo ip netns exec ns-demo-web ping -c 2 -W 1 10.100.2.2 > /dev/null 2>&1; then
    log_success "Web subnet can reach app subnet"
else
    log_error "Web cannot reach app subnet"
    # Debug: Try with verbose output
    echo "Debug - Web to App:"
    sudo ip netns exec ns-demo-web ping -c 1 10.100.2.2 || true
fi

# Test from app to web  
if sudo ip netns exec ns-demo-app ping -c 2 -W 1 10.100.1.2 > /dev/null 2>&1; then
    log_success "App subnet can reach web subnet"
else
    log_error "App cannot reach web subnet"
    # Debug: Try with verbose output
    echo "Debug - App to Web:"
    sudo ip netns exec ns-demo-app ping -c 1 10.100.1.2 || true
fi

echo
echo "=== TEST 5: Web Server Deployment ==="
log_info "Starting web servers..."
sudo vpcctl deploy-web --vpc demo --subnet web --port 8080
sudo vpcctl deploy-web --vpc demo --subnet app --port 8081

sleep 3

log_info "Testing web server connectivity..."
# Test from app to web server
if sudo ip netns exec ns-demo-app curl -s --connect-timeout 3 http://10.100.1.2:8080 > /dev/null; then
    log_success "App can access web server"
else
    log_error "App cannot access web server"
    # Check if servers are running
    echo "Web server status:"
    sudo ip netns exec ns-demo-web ps aux | grep http.server || true
    echo "App server status:"
    sudo ip netns exec ns-demo-app ps aux | grep http.server || true
fi

echo
echo "=== TEST 6: VPC Isolation ==="
log_info "Creating second VPC..."
sudo vpcctl create-vpc --name demo2 --cidr 172.16.0.0/16
sudo vpcctl add-subnet --vpc demo2 --name front --cidr 172.16.1.0/24 --type public

log_info "Testing VPC isolation..."
if sudo ip netns exec ns-demo-web ping -c 2 -W 1 172.16.1.2 > /dev/null 2>&1; then
    log_error "VPC isolation failed - VPC1 can reach VPC2"
else
    log_success "VPCs are properly isolated"
fi

echo
echo "=== TEST 7: Cleanup ==="
log_info "Deleting VPCs..."
sudo vpcctl delete-vpc --name demo
sudo vpcctl delete-vpc --name demo2
log_success "VPCs deleted"

echo
echo "========================================"
log_success "All tests completed!"
echo "========================================"
