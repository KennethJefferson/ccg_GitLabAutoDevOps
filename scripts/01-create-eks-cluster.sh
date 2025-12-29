#!/bin/bash
#===============================================================================
# Script: 01-create-eks-cluster.sh
# Description: Creates an AWS EKS cluster for GitLab Auto DevOps
# Usage: ./01-create-eks-cluster.sh [cluster-name] [region]
#===============================================================================

set -e

# Configuration
CLUSTER_NAME="${1:-autodevops}"
REGION="${2:-us-east-1}"
K8S_VERSION="1.28"
NODE_TYPE="t3.medium"
NODE_COUNT=2
NODE_MIN=1
NODE_MAX=4

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Creating EKS Cluster for Auto DevOps                 ║"
echo "╠════════════════════════════════════════════════════════════════╣"
echo "║  Cluster Name: ${CLUSTER_NAME}"
echo "║  Region:       ${REGION}"
echo "║  K8s Version:  ${K8S_VERSION}"
echo "╚════════════════════════════════════════════════════════════════╝"

# Check if eksctl is installed
if ! command -v eksctl &> /dev/null; then
    echo "eksctl is not installed. Installing..."

    # For Linux
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
        sudo mv /tmp/eksctl /usr/local/bin
    # For macOS
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        brew install eksctl
    fi
fi

# Check if cluster already exists
if eksctl get cluster --name "${CLUSTER_NAME}" --region "${REGION}" 2>/dev/null; then
    echo "Cluster ${CLUSTER_NAME} already exists!"
    exit 0
fi

# Create EKS cluster using eksctl (recommended method)
echo "Creating EKS cluster with eksctl..."

eksctl create cluster \
    --name "${CLUSTER_NAME}" \
    --region "${REGION}" \
    --version "${K8S_VERSION}" \
    --nodegroup-name "workers" \
    --node-type "${NODE_TYPE}" \
    --nodes "${NODE_COUNT}" \
    --nodes-min "${NODE_MIN}" \
    --nodes-max "${NODE_MAX}" \
    --managed \
    --asg-access \
    --spot

# Alternative: Create using AWS CLI (basic method)
# aws eks create-cluster \
#     --name "${CLUSTER_NAME}" \
#     --region "${REGION}" \
#     --kubernetes-version "${K8S_VERSION}" \
#     --role-arn "arn:aws:iam::ACCOUNT_ID:role/EKSClusterRole" \
#     --resources-vpc-config subnetIds=subnet-xxx,subnet-yyy,securityGroupIds=sg-xxx

echo ""
echo "✓ EKS Cluster '${CLUSTER_NAME}' created successfully!"
echo ""
echo "Next steps:"
echo "1. Update kubeconfig: aws eks update-kubeconfig --name ${CLUSTER_NAME} --region ${REGION}"
echo "2. Verify connection: kubectl get nodes"
echo "3. Deploy GitLab Agent: ./05-deploy-gitlab-agent.sh"
