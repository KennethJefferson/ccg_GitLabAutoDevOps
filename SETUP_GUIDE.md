# GitLab Auto DevOps Setup Guide

This guide walks you through the complete setup of GitLab Auto DevOps with AWS EKS.

## Table of Contents

1. [Prerequisites](#prerequisites)
2. [Step 1: Create EKS Cluster](#step-1-create-eks-cluster)
3. [Step 2: Install Required Tools](#step-2-install-required-tools)
4. [Step 3: Configure AWS CLI](#step-3-configure-aws-cli)
5. [Step 4: Create GitLab Project](#step-4-create-gitlab-project)
6. [Step 5: Deploy GitLab Kubernetes Agent](#step-5-deploy-gitlab-kubernetes-agent)
7. [Step 6: Install Nginx Ingress Controller](#step-6-install-nginx-ingress-controller)
8. [Step 7: Configure GitLab CI/CD Variables](#step-7-configure-gitlab-cicd-variables)
9. [Step 8: Enable Auto DevOps](#step-8-enable-auto-devops)
10. [Step 9: Push Code and Deploy](#step-9-push-code-and-deploy)
11. [Verification](#verification)

---

## Prerequisites

Before starting, ensure you have:

- [ ] AWS Account with administrator access
- [ ] GitLab account (gitlab.com or self-hosted)
- [ ] Git installed locally
- [ ] Terminal/command line access

---

## Step 1: Create EKS Cluster

### Using the AWS Console

1. Navigate to **AWS Console > EKS**
2. Click **Create cluster**
3. Configure:
   - **Name**: `autodevops`
   - **Kubernetes version**: Latest stable (1.28+)
   - **Cluster service role**: Create or select existing role
4. Click **Next** and configure networking:
   - Select your VPC
   - Choose at least 2 subnets in different AZs
   - Select security group (default is fine)
5. Complete the wizard and **Create**

### Using eksctl (Recommended)

```bash
# Install eksctl if not already installed
curl --silent --location "https://github.com/weaveworks/eksctl/releases/latest/download/eksctl_$(uname -s)_amd64.tar.gz" | tar xz -C /tmp
sudo mv /tmp/eksctl /usr/local/bin

# Create cluster
eksctl create cluster \
    --name autodevops \
    --region us-east-1 \
    --nodegroup-name workers \
    --node-type t3.medium \
    --nodes 2 \
    --managed
```

### Using the Script

```bash
./scripts/01-create-eks-cluster.sh autodevops us-east-1
```

Wait 15-20 minutes for the cluster to be ready.

---

## Step 2: Install Required Tools

### kubectl

```bash
# Linux
curl -LO "https://dl.k8s.io/release/$(curl -L -s https://dl.k8s.io/release/stable.txt)/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl

# macOS
brew install kubectl

# Or use the script
./scripts/02-setup-kubectl.sh
```

### Helm

```bash
# Linux/macOS
curl https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

# Or use the script
./scripts/03-install-helm.sh
```

---

## Step 3: Configure AWS CLI

```bash
# Install AWS CLI
curl "https://awscli.amazonaws.com/awscli-exe-linux-x86_64.zip" -o "awscliv2.zip"
unzip awscliv2.zip
sudo ./aws/install

# Configure credentials
aws configure
# Enter:
# - AWS Access Key ID
# - AWS Secret Access Key
# - Default region: us-east-1
# - Default output format: json

# Update kubeconfig for EKS
aws eks update-kubeconfig --name autodevops --region us-east-1

# Verify connection
kubectl get nodes
```

---

## Step 4: Create GitLab Project

1. Go to **GitLab > New Project**
2. Create a **blank project**
3. Name: `autodevops`
4. Visibility: **Public** (or configure runners for private)
5. Click **Create project**

### Push Your Code

```bash
# Initialize git
git init

# Add GitLab remote
git remote add origin https://gitlab.com/username/autodevops.git

# Add files
git add .
git commit -m "Initial commit"

# Unprotect default branch (required for Auto DevOps)
# Go to: Settings > Repository > Protected branches
# Unprotect 'main' or 'master'

# Push code
git push -u origin main
```

---

## Step 5: Deploy GitLab Kubernetes Agent

### Register Agent in GitLab

1. Go to **Operate > Kubernetes clusters**
2. Click **Connect a cluster**
3. Name the agent: `agent`
4. Click **Register**
5. **Copy the Helm command** (contains the token)

### Deploy Agent to EKS

```bash
# Add GitLab Helm repository
helm repo add gitlab https://charts.gitlab.io
helm repo update

# Create namespace
kubectl create namespace gitlab-agent

# Deploy agent (use the command from GitLab UI)
helm upgrade --install agent gitlab/gitlab-agent \
    --namespace gitlab-agent \
    --set config.token=<YOUR_AGENT_TOKEN> \
    --set config.kasAddress=wss://kas.gitlab.com
```

### Create Agent Configuration

Create file `.gitlab/agents/agent/config.yaml` in your repository:

```yaml
ci_access:
  projects:
    - id: username/autodevops  # Your project path

user_access:
  projects:
    - id: username/autodevops
```

Commit and push this file. The agent should show as **Connected** in GitLab.

---

## Step 6: Install Nginx Ingress Controller

```bash
# Add Helm repository
helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

# Install ingress controller
helm upgrade --install ingress-nginx ingress-nginx/ingress-nginx \
    --namespace ingress-nginx \
    --create-namespace \
    --set controller.replicaCount=2

# Wait for Load Balancer
kubectl get svc -n ingress-nginx -w
# Wait until EXTERNAL-IP shows a hostname
```

### Get Load Balancer IP

```bash
# Get the Load Balancer DNS name
kubectl get svc ingress-nginx-controller -n ingress-nginx \
    -o jsonpath='{.status.loadBalancer.ingress[0].hostname}'

# Resolve to IP using nslookup
nslookup <LOAD_BALANCER_DNS>

# Note the IP address from the "Non-authoritative answer" section
```

---

## Step 7: Configure GitLab CI/CD Variables

Go to **Settings > CI/CD > Variables** and add:

| Variable | Value | Options |
|----------|-------|---------|
| `KUBE_CONTEXT` | `username/autodevops:agent` | Unprotect |
| `KUBE_INGRESS_BASE_DOMAIN` | `<IP>.nip.io` | Unprotect |
| `KUBE_NAMESPACE` | `default` | Unprotect |

**Important**: Uncheck "Protect variable" for all variables!

### Example Values

```
KUBE_CONTEXT: myuser/autodevops:agent
KUBE_INGRESS_BASE_DOMAIN: 54.123.45.67.nip.io
KUBE_NAMESPACE: default
```

---

## Step 8: Enable Auto DevOps

1. Go to **Settings > CI/CD**
2. Expand **Auto DevOps**
3. Check **"Default to Auto DevOps pipeline"**
4. Select deployment strategy (default is fine)
5. Click **Save changes**

---

## Step 9: Push Code and Deploy

### Ensure .gitlab-ci.yml is present

Create or verify `.gitlab-ci.yml`:

```yaml
include:
  - template: Auto-DevOps.gitlab-ci.yml
```

### Trigger Pipeline

```bash
# Make any change
echo "# Update" >> README.md
git add .
git commit -m "Trigger Auto DevOps"
git push
```

### Monitor Pipeline

1. Go to **Build > Pipelines**
2. Watch the pipeline stages:
   - **Build**: Creates Docker image
   - **Test**: Runs tests and code quality
   - **Security**: SAST, container scanning
   - **Deploy**: Deploys to Kubernetes
   - **Performance**: Tests performance

---

## Verification

### Check Deployment

```bash
# View pods
kubectl get pods -n default

# View services
kubectl get svc -n default

# View ingress
kubectl get ingress -n default
```

### Access Application

The application URL is shown in the production job output:

```
https://autodevops-production.<IP>.nip.io
```

**Note**: The certificate is not signed by a trusted CA, so you'll see a browser warning. Click "Advanced" > "Proceed" to access the site.

---

## Troubleshooting

### Common Issues

1. **Pipeline fails at build**
   - Check if the buildpack supports your language
   - Verify `package.json` or `requirements.txt` exists

2. **Agent not connecting**
   - Verify `.gitlab/agents/agent/config.yaml` exists
   - Check the project path is correct
   - Verify the token hasn't expired

3. **Load Balancer has no IP**
   - Wait a few minutes for AWS to provision
   - Check AWS Console > EC2 > Load Balancers

4. **Application not accessible**
   - Verify the ingress is created: `kubectl get ingress`
   - Check the Load Balancer IP in the URL

See [TROUBLESHOOTING.md](TROUBLESHOOTING.md) for more solutions.

---

## Next Steps

- [Customize Auto DevOps](CUSTOMIZATION.md)
- [Add custom Dockerfile](CUSTOMIZATION.md#custom-dockerfile)
- [Configure PostgreSQL](CUSTOMIZATION.md#database)
- [Set up monitoring](CUSTOMIZATION.md#monitoring)
