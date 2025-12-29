#!/bin/bash
#===============================================================================
# Script: 08-cleanup.sh
# Description: Cleans up all Auto DevOps resources
# Usage: ./08-cleanup.sh
#
# WARNING: This will delete:
# - Nginx Ingress Controller
# - GitLab Kubernetes Agent
# - EKS Cluster (optional)
# - All deployed applications
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Auto DevOps Resource Cleanup                        ║"
echo "╠════════════════════════════════════════════════════════════════╣"
echo "║  WARNING: This will delete all Auto DevOps resources!         ║"
echo "╚════════════════════════════════════════════════════════════════╝"
echo ""

read -p "Are you sure you want to proceed? (yes/no): " confirm
if [[ "${confirm}" != "yes" ]]; then
    echo "Cleanup cancelled."
    exit 0
fi

echo ""

# Configuration
CLUSTER_NAME="${1:-autodevops}"
REGION="${2:-us-east-1}"

# Step 1: Delete deployed applications
echo "Step 1: Deleting deployed applications..."
echo "─────────────────────────────────────────"

# List deployments in default namespace
kubectl get deployments -n default 2>/dev/null || true

read -p "Delete all deployments in default namespace? (y/N): " delete_deployments
if [[ "${delete_deployments}" =~ ^[Yy]$ ]]; then
    kubectl delete deployments --all -n default 2>/dev/null || true
    kubectl delete services --all -n default 2>/dev/null || true
    kubectl delete ingress --all -n default 2>/dev/null || true
    echo "✓ Deployments deleted"
fi

echo ""

# Step 2: Remove Nginx Ingress Controller
echo "Step 2: Removing Nginx Ingress Controller..."
echo "─────────────────────────────────────────────"

if helm list -n ingress-nginx 2>/dev/null | grep -q "ingress-nginx"; then
    helm uninstall ingress-nginx -n ingress-nginx 2>/dev/null || true
    kubectl delete namespace ingress-nginx 2>/dev/null || true
    echo "✓ Nginx Ingress removed"
else
    echo "Nginx Ingress not found"
fi

echo ""

# Step 3: Remove GitLab Agent
echo "Step 3: Removing GitLab Kubernetes Agent..."
echo "────────────────────────────────────────────"

if helm list -n gitlab-agent 2>/dev/null | grep -q "agent"; then
    helm uninstall agent -n gitlab-agent 2>/dev/null || true
    kubectl delete namespace gitlab-agent 2>/dev/null || true
    echo "✓ GitLab Agent removed"
else
    echo "GitLab Agent not found"
fi

echo ""

# Step 4: Delete EKS Cluster (optional)
echo "Step 4: EKS Cluster Deletion (Optional)"
echo "───────────────────────────────────────"
echo ""
echo "Cluster Name: ${CLUSTER_NAME}"
echo "Region: ${REGION}"
echo ""

read -p "Delete the EKS cluster '${CLUSTER_NAME}'? (yes/no): " delete_cluster
if [[ "${delete_cluster}" == "yes" ]]; then
    echo "Deleting EKS cluster..."
    echo "This may take 10-15 minutes..."

    if command -v eksctl &> /dev/null; then
        eksctl delete cluster --name "${CLUSTER_NAME}" --region "${REGION}" || true
    else
        echo "eksctl not found. Use AWS Console to delete the cluster."
        echo "Or install eksctl and run:"
        echo "  eksctl delete cluster --name ${CLUSTER_NAME} --region ${REGION}"
    fi
fi

echo ""

# Step 5: Clean up local kubeconfig
echo "Step 5: Cleaning up kubeconfig..."
echo "─────────────────────────────────"

read -p "Remove EKS context from kubeconfig? (y/N): " clean_kubeconfig
if [[ "${clean_kubeconfig}" =~ ^[Yy]$ ]]; then
    kubectl config delete-context "arn:aws:eks:${REGION}:*:cluster/${CLUSTER_NAME}" 2>/dev/null || true
    kubectl config unset "clusters.arn:aws:eks:${REGION}:*:cluster/${CLUSTER_NAME}" 2>/dev/null || true
    echo "✓ Kubeconfig cleaned"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "Cleanup Summary"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "✓ Deployed applications removed"
echo "✓ Nginx Ingress Controller removed"
echo "✓ GitLab Kubernetes Agent removed"
if [[ "${delete_cluster}" == "yes" ]]; then
    echo "✓ EKS Cluster deletion initiated"
else
    echo "○ EKS Cluster retained"
fi
echo ""
echo "Don't forget to:"
echo "1. Remove the agent from GitLab: Operate > Kubernetes clusters"
echo "2. Delete CI/CD variables if no longer needed"
echo "3. Disable Auto DevOps if not using"
echo ""
echo "Cleanup complete!"
