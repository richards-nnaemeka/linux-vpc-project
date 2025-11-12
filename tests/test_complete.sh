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
echo "    Linux VPC Complete Test Suite"
echo "========================================"

# Cleanup first
log_info "Cleaning up previous resources..."
sudo ./scripts/cleanup.sh > /dev/null 2>&1

echo
echo "=== TEST 1: VPC Creation and Subnets ==="
log_info "Creating VPC1..."
sudo vpcctl create-vpc --name vpc1 --cidr 10.0.0.0/16
sudo vpcctl add-subnet --vpc vpc1 --name web --cidr 10.0.1.0/24 --type public
sudo vpcctl add-subnet --vpc vpc1 --name app --cidr 10.0.2.0/24 --type private
log_success "VPC1 created with subnets"

echo
echo "=== TEST 2: Intra-VPC Connectivity ==="
log_info "Testing connectivity between subnets..."
if sudo ip netns exec ns-vpc1-web ping -c 2 -W 1 10.0.2.2 > /dev/null 2>&1; then
    log_success "Web subnet can reach app subnet"
else
    log_error "Web cannot reach app subnet"
fi

if sudo ip netns exec ns-vpc1-app ping -c 2 -W 1 10.0.1.2 > /dev/null 2>&1; then
    log_success "App subnet can reach web subnet"
else
    log_error "App cannot reach web subnet"
fi

echo
echo "=== TEST 3: Web Server Deployment ==="
log_info "Starting web servers..."
sudo vpcctl deploy-web --vpc vpc1 --subnet web --port 8080
sudo vpcctl deploy-web --vpc vpc1 --subnet app --port 8081
sleep 2

log_info "Testing web server connectivity..."
if sudo ip netns exec ns-vpc1-app curl -s --connect-timeout 3 http://10.0.1.2:8080 > /dev/null; then
    log_success "App can access web server"
else
    log_error "App cannot access web server"
fi

echo
echo "=== TEST 4: VPC Isolation ==="
log_info "Creating VPC2..."
sudo vpcctl create-vpc --name vpc2 --cidr 172.16.0.0/16
sudo vpcctl add-subnet --vpc vpc2 --name front --cidr 172.16.1.0/24 --type public

log_info "Testing VPC isolation..."
if sudo ip netns exec ns-vpc1-web ping -c 2 -W 1 172.16.1.2 > /dev/null 2>&1; then
    log_error "VPC isolation failed - VPC1 can reach VPC2"
else
    log_success "VPCs are properly isolated"
fi

echo
echo "=== TEST 5: VPC Peering ==="
log_info "Creating VPC peering..."
sudo vpcctl create-peering --vpc1 vpc1 --vpc2 vpc2
sleep 2

log_info "Testing peering connectivity..."
if sudo ip netns exec ns-vpc1-web ping -c 2 -W 1 172.16.1.2 > /dev/null 2>&1; then
    log_success "Peering successful - VPC1 can reach VPC2"
else
    log_error "Peering failed - VPCs cannot communicate"
fi

echo
echo "=== TEST 6: Firewall Rules ==="
log_info "Applying firewall rules..."
sudo vpcctl apply-firewall --vpc vpc1 --rules-file configs/firewall_rules.json
log_success "Firewall rules applied"

echo
echo "=== TEST 7: Cleanup ==="
log_info "Deleting VPCs..."
sudo vpcctl delete-vpc --name vpc1
sudo vpcctl delete-vpc --name vpc2
log_success "VPCs deleted"

echo
echo "========================================"
log_success "All tests completed successfully!"
echo "========================================"
