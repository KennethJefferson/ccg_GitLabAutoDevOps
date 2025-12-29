#!/bin/bash
#===============================================================================
# Script: 05-deploy-gitlab-agent.sh
# Description: Deploys GitLab Kubernetes Agent for Auto DevOps
# Usage: ./05-deploy-gitlab-agent.sh
#
# Prerequisites:
# 1. EKS cluster is running
# 2. kubectl is configured for the cluster
# 3. Agent is registered in GitLab (Settings > Infrastructure > Kubernetes clusters)
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Deploying GitLab Kubernetes Agent                   ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Configuration
AGENT_NAME="${1:-agent}"
AGENT_NAMESPACE="${2:-gitlab-agent}"

# Check if kubectl is available
if ! command -v kubectl &> /dev/null; then
    echo "Error: kubectl is not installed. Run ./02-setup-kubectl.sh first."
    exit 1
fi

# Check if helm is available
if ! command -v helm &> /dev/null; then
    echo "Error: helm is not installed. Run ./03-install-helm.sh first."
    exit 1
fi

# Verify cluster connection
echo "Checking cluster connection..."
if ! kubectl cluster-info &> /dev/null; then
    echo "Error: Cannot connect to Kubernetes cluster."
    echo "Make sure your kubeconfig is properly configured."
    exit 1
fi

echo ""
echo "Connected to cluster:"
kubectl cluster-info | head -1

# Create namespace for agent
echo ""
echo "Creating namespace '${AGENT_NAMESPACE}'..."
kubectl create namespace "${AGENT_NAMESPACE}" 2>/dev/null || echo "Namespace already exists"

# Add GitLab Helm repository
echo ""
echo "Adding GitLab Helm repository..."
helm repo add gitlab https://charts.gitlab.io
helm repo update

# Prompt for agent token
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "To get the agent token:"
echo "1. Go to your GitLab project"
echo "2. Navigate to: Operate > Kubernetes clusters"
echo "3. Click 'Connect a cluster'"
echo "4. Enter agent name: ${AGENT_NAME}"
echo "5. Click 'Register'"
echo "6. Copy the Helm command (contains the token)"
echo "═══════════════════════════════════════════════════════════════"
echo ""

read -p "Enter the Agent Token from GitLab: " AGENT_TOKEN

if [[ -z "${AGENT_TOKEN}" ]]; then
    echo "Error: Agent token is required."
    exit 1
fi

# Get GitLab KAS address
read -p "GitLab KAS Address [wss://kas.gitlab.com]: " KAS_ADDRESS
KAS_ADDRESS="${KAS_ADDRESS:-wss://kas.gitlab.com}"

# Deploy the agent using Helm
echo ""
echo "Deploying GitLab Agent..."

helm upgrade --install "${AGENT_NAME}" gitlab/gitlab-agent \
    --namespace "${AGENT_NAMESPACE}" \
    --set image.tag=v17.0.0 \
    --set config.token="${AGENT_TOKEN}" \
    --set config.kasAddress="${KAS_ADDRESS}"

# Wait for agent to be ready
echo ""
echo "Waiting for agent to be ready..."
kubectl rollout status deployment/"${AGENT_NAME}-gitlab-agent" -n "${AGENT_NAMESPACE}" --timeout=120s

# Verify agent is running
echo ""
echo "Verifying agent deployment..."
kubectl get pods -n "${AGENT_NAMESPACE}"

echo ""
echo "✓ GitLab Agent deployed successfully!"
echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "IMPORTANT: Agent Configuration Required"
echo "═══════════════════════════════════════════════════════════════"
echo ""
echo "Create the agent configuration file in your GitLab repository:"
echo ""
echo "File: .gitlab/agents/${AGENT_NAME}/config.yaml"
echo ""
echo "Content:"
echo "───────────────────────────────────────────────────────────────"
cat << 'EOF'
ci_access:
  projects:
    - id: username/autodevops  # Replace with your project path

user_access:
  projects:
    - id: username/autodevops  # Replace with your project path
EOF
echo "───────────────────────────────────────────────────────────────"
echo ""
echo "After creating this file, the agent will show as 'Connected' in GitLab."
echo ""
echo "Next steps:"
echo "1. Create the config.yaml file in your repository"
echo "2. Install Nginx Ingress: ./06-install-nginx-ingress.sh"
echo "3. Configure GitLab CI/CD variables"
