#!/bin/bash

echo "🎬 COMPLETE VPC DEMONSTRATION"
echo "=============================="
echo "This demonstrates ALL task requirements..."
echo ""

# Clean slate
echo "🧹 Step 1: Clean everything"
sudo ./vpcctl nuke

echo ""
echo "🏗️ Step 2: Create Multiple VPCs"
echo "------------------------------"
sudo ./vpcctl create production 10.100.0.0/16
sudo ./vpcctl create development 10.200.0.0/16

echo ""
echo "🌐 Step 3: Add Subnets with Different Types"
echo "------------------------------------------"
# Production VPC
sudo ./vpcctl add production public-web 10.100.1.0/24 public
sudo ./vpcctl add production private-app 10.100.2.0/24 private  
sudo ./vpcctl add production private-db 10.100.3.0/24 private

# Development VPC
sudo ./vpcctl add development public-web 10.200.1.0/24 public
sudo ./vpcctl add development private-app 10.200.2.0/24 private

echo ""
echo "🛣️ Step 4: Setup Routing"
echo "-----------------------"
sudo ./vpcctl setup production
sudo ./vpcctl setup development

echo ""
echo "🌍 Step 5: Setup NAT for Public Subnets"
echo "--------------------------------------"
sudo ./vpcctl nat production public-web
sudo ./vpcctl nat development public-web

echo ""
echo "🧪 Step 6: Test Intra-VPC Connectivity"
echo "-------------------------------------"
echo "Testing Production VPC:"
sudo ./vpcctl test production

echo ""
echo "Testing Development VPC:"
sudo ./vpcctl test development

echo ""
echo "🚀 Step 7: Deploy Applications"
echo "-----------------------------"
sudo ./vpcctl deploy production public-web 8080
sudo ./vpcctl deploy production private-app 8081
sudo ./vpcctl deploy development public-web 8080

sleep 2

echo ""
echo "🔗 Step 8: Test Application Connectivity"
echo "---------------------------------------"
sudo ./vpcctl test-app production
sudo ./vpcctl test-app development

echo ""
echo "🚫 Step 9: Demonstrate VPC Isolation"
echo "-----------------------------------"
PROD_WEB_IP=$(sudo ./vpcctl state production | grep "public-web" -A 2 | grep "IP:" | awk '{print $2}' | cut -d'/' -f1)
DEV_WEB_IP=$(sudo ./vpcctl state development | grep "public-web" -A 2 | grep "IP:" | awk '{print $2}' | cut -d'/' -f1)

echo "Production Web IP: $PROD_WEB_IP"
echo "Development Web IP: $DEV_WEB_IP"
echo ""
echo "Testing cross-VPC connectivity (should fail):"
sudo ip netns exec $(ip netns list | grep production | grep public-web) ping -c 2 -W 1 $DEV_WEB_IP && echo "❌ Isolation broken!" || echo "✅ Isolation working correctly!"

echo ""
echo "🤝 Step 10: Create VPC Peering"
echo "-----------------------------"
sudo ./vpcctl peer production development

echo ""
echo "🔍 Step 11: Show VPC States"
echo "--------------------------"
echo "Production VPC:"
sudo ./vpcctl state production

echo ""
echo "Development VPC:"
sudo ./vpcctl state development

echo ""
echo "📋 Step 12: Show Operation Logs"
echo "------------------------------"
sudo ./vpcctl logs | tail -20

echo ""
echo "🛡️ Step 13: Security Groups (Example)"
echo "-----------------------------------"
if [ -f "configs/sg_web.json" ]; then
    echo "Security group configuration available:"
    cat configs/sg_web.json | head -10
else
    echo "Create security group configs for production use"
fi

echo ""
echo "🧹 Step 14: Cleanup Demonstration"
echo "-------------------------------"
sudo ./vpcctl clean production
sudo ./vpcctl clean development

echo ""
echo "🎉 DEMONSTRATION COMPLETE!"
echo "=========================="
echo ""
echo "✅ All Task Requirements Demonstrated:"
echo "  - VPC creation and management"
echo "  - Public/private subnets" 
echo "  - Inter-subnet routing"
echo "  - NAT gateway"
echo "  - VPC isolation"
echo "  - VPC peering"
echo "  - Application deployment"
echo "  - Connectivity testing"
echo "  - Clean resource management"
echo ""
echo "📹 Record this demonstration for your submission!"
