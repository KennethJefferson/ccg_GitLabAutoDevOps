#!/bin/bash
#===============================================================================
# Script: 06-install-nginx-ingress.sh
# Description: Installs Nginx Ingress Controller for Auto DevOps
# Usage: ./06-install-nginx-ingress.sh
#
# The Nginx Ingress Controller acts as a load balancer and routes
# traffic to deployed applications in the Kubernetes cluster.
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Installing Nginx Ingress Controller                 ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Configuration
INGRESS_NAMESPACE="ingress-nginx"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl is not installed."
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo "Error: helm is not installed."
    exit 1
fi

# Verify cluster connection
echo "Checking cluster connection..."
kubectl cluster-info &> /dev/null || { echo "Cannot connect to cluster"; exit 1; }

# Add ingress-nginx Helm repository
echo ""
echo "Adding ingress-nginx Helm repository..."
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

# Create namespace
echo ""
echo "Creating namespace '${INGRESS_NAMESPACE}'..."
kubectl create namespace "${INGRESS_NAMESPACE}" 2>/dev/null || echo "Namespace already exists"

# Install Nginx Ingress Controller
echo ""
echo "Installing Nginx Ingress Controller..."
echo "This will create an AWS Classic Load Balancer."
echo ""

helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
    --namespace "${INGRESS_NAMESPACE}" \
    --set controller.replicaCount=2 \
    --set controller.nodeSelector."kubernetes\.io/os"=linux \
    --set defaultBackend.nodeSelector."kubernetes\.io/os"=linux \
    --set controller.service.annotations."service\.beta\.kubernetes\.io/aws-load-balancer-type"="nlb" \
    --set controller.service.annotations."service\.beta\.kubernetes\.io/aws-load-balancer-cross-zone-load-balancing-enabled"="true"

# Wait for ingress controller to be ready
echo ""
echo "Waiting for Nginx Ingress Controller to be ready..."
kubectl rollout status deployment/ingress-nginx-controller -n "${INGRESS_NAMESPACE}" --timeout=180s

# Get the Load Balancer DNS
echo ""
echo "Getting Load Balancer information..."
echo ""

# Wait for external IP/hostname
echo "Waiting for Load Balancer to be provisioned..."
COUNTER=0
while [ $COUNTER -lt 30 ]; do
    EXTERNAL_HOST=$(kubectl get svc ingress-nginx-controller -n "${INGRESS_NAMESPACE}" -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)
    if [ -n "${EXTERNAL_HOST}" ]; then
        break
    fi
    echo -n "."
    sleep 5
    COUNTER=$((COUNTER + 1))
done
echo ""

if [ -z "${EXTERNAL_HOST}" ]; then
    echo "Warning: Load Balancer hostname not yet available."
    echo "Run this command to check status:"
    echo "  kubectl get svc ingress-nginx-controller -n ${INGRESS_NAMESPACE}"
else
    echo "═══════════════════════════════════════════════════════════════"
    echo "Load Balancer Hostname:"
    echo "${EXTERNAL_HOST}"
    echo "═══════════════════════════════════════════════════════════════"

    # Get IP using nslookup
    echo ""
    echo "Getting IP address using nslookup..."
    echo "(AWS Load Balancers use DNS names instead of static IPs)"
    echo ""

    if command -v nslookup &> /dev/null; then
        nslookup "${EXTERNAL_HOST}" || true
    elif command -v dig &> /dev/null; then
        dig +short "${EXTERNAL_HOST}" || true
    elif command -v host &> /dev/null; then
        host "${EXTERNAL_HOST}" || true
    fi
fi

echo ""
echo "✓ Nginx Ingress Controller installed successfully!"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "Next Steps - Configure GitLab CI/CD Variables"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "1. Get the Load Balancer IP:"
echo "   ./07-get-loadbalancer-ip.sh"
echo ""
echo "2. Add these CI/CD variables in GitLab:"
echo "   Settings > CI/CD > Variables"
echo ""
echo "   ┌────────────────────────┬─────────────────────────────────┐"
echo "   │ Variable               │ Value                           │"
echo "   ├────────────────────────┼─────────────────────────────────┤"
echo "   │ KUBE_CONTEXT           │ username/project:agent          │"
echo "   │ KUBE_INGRESS_BASE_DOMAIN│ <IP>.nip.io                    │"
echo "   │ KUBE_NAMESPACE         │ default                         │"
echo "   └────────────────────────┴─────────────────────────────────┘"
echo ""
echo "3. Enable Auto DevOps:"
echo "   Settings > CI/CD > Auto DevOps"
echo "   Check 'Default to Auto DevOps pipeline'"
