#!/bin/bash
#===============================================================================
# Script: 02-setup-kubectl.sh
# Description: Installs and configures kubectl for EKS
# Usage: ./02-setup-kubectl.sh
#===============================================================================

set -e

echo "╔════════════════════════════════════════════════════════════════╗"
echo "║           Installing kubectl for Auto DevOps                   ║"
echo "╚════════════════════════════════════════════════════════════════╝"

# Detect OS
OS="$(uname -s)"
ARCH="$(uname -m)"

# Set kubectl version (or use latest stable)
KUBECTL_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)

echo "Installing kubectl ${KUBECTL_VERSION} for ${OS}/${ARCH}..."

case "${OS}" in
    Linux*)
        # Download kubectl binary
        curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"

        # Download checksum
        curl -LO "https://dl.k8s.io/${KUBECTL_VERSION}/bin/linux/amd64/kubectl.sha256"

        # Verify checksum
        echo "Verifying checksum..."
        echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check

        # Install kubectl
        sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

        # Cleanup
        rm -f kubectl kubectl.sha256
        ;;

    Darwin*)
        # macOS installation via Homebrew
        if command -v brew &> /dev/null; then
            brew install kubectl
        else
            # Manual installation for macOS
            if [[ "${ARCH}" == "arm64" ]]; then
                curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/darwin/arm64/kubectl"
            else
                curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/darwin/amd64/kubectl"
            fi
            chmod +x kubectl
            sudo mv kubectl /usr/local/bin/kubectl
        fi
        ;;

    MINGW*|CYGWIN*|MSYS*)
        # Windows installation
        curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/windows/amd64/kubectl.exe"
        echo "Please move kubectl.exe to a directory in your PATH"
        ;;

    *)
        echo "Unsupported operating system: ${OS}"
        exit 1
        ;;
esac

# Verify installation
echo ""
echo "Verifying kubectl installation..."
kubectl version --client

echo ""
echo "✓ kubectl installed successfully!"
echo ""
echo "Next steps:"
echo "1. Configure kubeconfig for EKS:"
echo "   aws eks update-kubeconfig --name autodevops --region us-east-1"
echo ""
echo "2. Verify connection to cluster:"
echo "   kubectl get nodes"
