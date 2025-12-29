#!/bin/bash
#===============================================================================
# Script: 04-configure-aws.sh
# Description: Configures AWS CLI for EKS access
# Usage: ./04-configure-aws.sh
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Configuring AWS CLI for Auto DevOps                  ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Check if AWS CLI is installed
if ! command -v aws &> /dev/null; then
    echo "AWS CLI is not installed. Installing..."

    OS="$(uname -s)"
    case "${OS}" in
        Linux*)
            curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
            unzip awscliv2.zip
            sudo ./aws/install
            rm -rf aws awscliv2.zip
            ;;
        Darwin*)
            if command -v brew &> /dev/null; then
                brew install awscli
            else
                curl "https://awscli.amazonaws.com/AWSCLIV2.pkg" -o "AWSCLIV2.pkg"
                sudo installer -pkg AWSCLIV2.pkg -target /
                rm AWSCLIV2.pkg
            fi
            ;;
        *)
            echo "Please install AWS CLI manually from:"
            echo "https://docs.aws.amazon.com/cli/latest/userguide/install-cliv2.html"
            exit 1
            ;;
    esac
fi

# Verify AWS CLI version
echo ""
echo "AWS CLI Version:"
aws --version

# Check if already configured
if aws sts get-caller-identity &> /dev/null; then
    echo ""
    echo "AWS CLI is already configured:"
    aws sts get-caller-identity
    echo ""
    read -p "Reconfigure? (y/N): " reconfigure
    if [[ ! "${reconfigure}" =~ ^[Yy]$ ]]; then
        echo "Keeping existing configuration."
        exit 0
    fi
fi

# Configure AWS CLI
echo ""
echo "Configuring AWS CLI..."
echo "You will need your AWS Access Key ID and Secret Access Key."
echo "Get them from: AWS Console > IAM > Users > Your User > Security Credentials"
echo ""

aws configure

# Verify configuration
echo ""
echo "Verifying AWS configuration..."
aws sts get-caller-identity

# Configure kubectl for EKS
echo ""
read -p "Configure kubectl for EKS cluster? (Y/n): " configure_eks
if [[ ! "${configure_eks}" =~ ^[Nn]$ ]]; then
    read -p "Cluster name [autodevops]: " cluster_name
    cluster_name="${cluster_name:-autodevops}"

    read -p "Region [us-east-1]: " region
    region="${region:-us-east-1}"

    echo "Updating kubeconfig..."
    aws eks update-kubeconfig --name "${cluster_name}" --region "${region}"

    echo ""
    echo "Verifying EKS connection..."
    kubectl get nodes
fi

echo ""
echo "✓ AWS CLI configured successfully!"
echo ""
echo "Next steps:"
echo "1. Create EKS cluster (if not exists): ./01-create-eks-cluster.sh"
echo "2. Deploy GitLab Agent: ./05-deploy-gitlab-agent.sh"
echo "3. Install Nginx Ingress: ./06-install-nginx-ingress.sh"
