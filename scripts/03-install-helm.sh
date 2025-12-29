#!/bin/bash
#===============================================================================
# Script: 03-install-helm.sh
# Description: Installs Helm 3 for Kubernetes deployments
# Usage: ./03-install-helm.sh
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Installing Helm for Auto DevOps                      ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Detect OS
OS="$(uname -s)"
ARCH="$(uname -m)"

# Get latest Helm version
HELM_VERSION="v3.14.0"

echo "Installing Helm ${HELM_VERSION} for ${OS}/${ARCH}..."

case "${OS}" in
    Linux*)
        # Download Helm binary
        curl -fsSL -o get_helm.sh https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3
        chmod 700 get_helm.sh
        ./get_helm.sh
        rm get_helm.sh

        # Alternative: manual installation
        # curl -LO "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz"
        # tar -zxvf helm-${HELM_VERSION}-linux-amd64.tar.gz
        # sudo mv linux-amd64/helm /usr/local/bin/helm
        # rm -rf linux-amd64 helm-${HELM_VERSION}-linux-amd64.tar.gz
        ;;

    Darwin*)
        # macOS installation via Homebrew
        if command -v brew &> /dev/null; then
            brew install helm
        else
            # Manual installation
            if [[ "${ARCH}" == "arm64" ]]; then
                curl -LO "https://get.helm.sh/helm-${HELM_VERSION}-darwin-arm64.tar.gz"
                tar -zxvf helm-${HELM_VERSION}-darwin-arm64.tar.gz
                sudo mv darwin-arm64/helm /usr/local/bin/helm
                rm -rf darwin-arm64 helm-${HELM_VERSION}-darwin-arm64.tar.gz
            else
                curl -LO "https://get.helm.sh/helm-${HELM_VERSION}-darwin-amd64.tar.gz"
                tar -zxvf helm-${HELM_VERSION}-darwin-amd64.tar.gz
                sudo mv darwin-amd64/helm /usr/local/bin/helm
                rm -rf darwin-amd64 helm-${HELM_VERSION}-darwin-amd64.tar.gz
            fi
        fi
        ;;

    MINGW*|CYGWIN*|MSYS*)
        # Windows installation
        echo "For Windows, please use Chocolatey:"
        echo "  choco install kubernetes-helm"
        echo ""
        echo "Or download manually from:"
        echo "  https://get.helm.sh/helm-${HELM_VERSION}-windows-amd64.zip"
        exit 0
        ;;

    *)
        echo "Unsupported operating system: ${OS}"
        exit 1
        ;;
esac

# Verify installation
echo ""
echo "Verifying Helm installation..."
helm version

# Add common Helm repositories
echo ""
echo "Adding common Helm repositories..."

# Add GitLab Helm repository (for Auto DevOps charts)
helm repo add gitlab https://charts.gitlab.io/ 2>/dev/null || true

# Add Ingress-Nginx repository
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx 2>/dev/null || true

# Add Bitnami repository (common charts)
helm repo add bitnami https://charts.bitnami.com/bitnami 2>/dev/null || true

# Update repositories
helm repo update

echo ""
echo "✓ Helm installed successfully!"
echo ""
echo "Available repositories:"
helm repo list
