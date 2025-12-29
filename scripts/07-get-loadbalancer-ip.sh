#!/bin/bash
#===============================================================================
# Script: 07-get-loadbalancer-ip.sh
# Description: Gets the Load Balancer IP for GitLab CI/CD configuration
# Usage: ./07-get-loadbalancer-ip.sh
#
# AWS Load Balancers use DNS names (not static IPs), so we need to
# resolve the DNS name to get the IP address for GitLab configuration.
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Getting Load Balancer IP for Auto DevOps            ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Configuration
INGRESS_NAMESPACE="ingress-nginx"

# Get the Load Balancer hostname
echo ""
echo "Fetching Load Balancer hostname..."

EXTERNAL_HOST=$(kubectl get svc ingress-nginx-controller \
    -n "${INGRESS_NAMESPACE}" \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null)

if [ -z "${EXTERNAL_HOST}" ]; then
    echo "Error: Load Balancer hostname not found."
    echo ""
    echo "Check if Nginx Ingress is installed:"
    kubectl get svc -n "${INGRESS_NAMESPACE}"
    exit 1
fi

echo "Load Balancer DNS: ${EXTERNAL_HOST}"
echo ""

# Resolve DNS to IP
echo "Resolving DNS to IP address..."
echo ""

# Try multiple methods to resolve DNS
IP_ADDRESS=""

if command -v nslookup &> /dev/null; then
    # Using nslookup (works on most systems)
    echo "Using nslookup:"
    nslookup "${EXTERNAL_HOST}" || true
    echo ""

    # Extract first IP from nslookup output
    IP_ADDRESS=$(nslookup "${EXTERNAL_HOST}" 2>/dev/null | grep -A 1 "Name:" | grep "Address:" | head -1 | awk '{print $2}')

    # Alternative parsing for different nslookup output formats
    if [ -z "${IP_ADDRESS}" ]; then
        IP_ADDRESS=$(nslookup "${EXTERNAL_HOST}" 2>/dev/null | grep "^Address:" | tail -1 | awk '{print $2}')
    fi

    # Another format (non-authoritative answer section)
    if [ -z "${IP_ADDRESS}" ]; then
        IP_ADDRESS=$(nslookup "${EXTERNAL_HOST}" 2>/dev/null | awk '/^Name:/{getline; print $2}' | head -1)
    fi
fi

# Fallback to dig if nslookup didn't work
if [ -z "${IP_ADDRESS}" ] && command -v dig &> /dev/null; then
    echo "Using dig:"
    IP_ADDRESS=$(dig +short "${EXTERNAL_HOST}" | head -1)
fi

# Fallback to host command
if [ -z "${IP_ADDRESS}" ] && command -v host &> /dev/null; then
    echo "Using host:"
    IP_ADDRESS=$(host "${EXTERNAL_HOST}" | awk '/has address/ {print $4}' | head -1)
fi

# Fallback to getent
if [ -z "${IP_ADDRESS}" ] && command -v getent &> /dev/null; then
    echo "Using getent:"
    IP_ADDRESS=$(getent hosts "${EXTERNAL_HOST}" | awk '{print $1}' | head -1)
fi

echo ""
echo "═══════════════════════════════════════════════════════════════"

if [ -n "${IP_ADDRESS}" ]; then
    echo "✓ Load Balancer IP Address: ${IP_ADDRESS}"
    echo ""
    echo "KUBE_INGRESS_BASE_DOMAIN value:"
    echo ""
    echo "  ${IP_ADDRESS}.nip.io"
    echo ""
    echo "═══════════════════════════════════════════════════════════════"
    echo ""
    echo "GitLab CI/CD Variables to configure:"
    echo "Go to: Settings > CI/CD > Variables"
    echo ""
    echo "  ┌──────────────────────────┬───────────────────────────────┐"
    echo "  │ Variable                 │ Value                         │"
    echo "  ├──────────────────────────┼───────────────────────────────┤"
    echo "  │ KUBE_CONTEXT             │ username/project:agent        │"
    echo "  │ KUBE_INGRESS_BASE_DOMAIN │ ${IP_ADDRESS}.nip.io       │"
    echo "  │ KUBE_NAMESPACE           │ default                       │"
    echo "  └──────────────────────────┴───────────────────────────────┘"
    echo ""
    echo "Note: Make sure variables are NOT protected (uncheck 'Protect variable')"
else
    echo "Could not resolve Load Balancer IP."
    echo ""
    echo "The DNS hostname is: ${EXTERNAL_HOST}"
    echo ""
    echo "Try running this command manually:"
    echo "  nslookup ${EXTERNAL_HOST}"
    echo ""
    echo "Or use the AWS Console:"
    echo "  EC2 > Load Balancers > Find your ELB > Get the DNS name"
fi

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "All Kubernetes resources:"
echo "═══════════════════════════════════════════════════════════════"
echo ""
kubectl get all -n "${INGRESS_NAMESPACE}"

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "Kubernetes namespaces:"
echo "═══════════════════════════════════════════════════════════════"
echo ""
kubectl get ns
