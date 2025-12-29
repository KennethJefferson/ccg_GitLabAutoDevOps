# GitLab Auto DevOps Project

A complete Auto DevOps implementation using GitLab's automated CI/CD pipeline. This project demonstrates how to deploy applications automatically to AWS EKS without manual pipeline configuration, using Heroku buildpacks for auto-detection.

## Overview

GitLab Auto DevOps is a feature that automatically configures and runs a complete DevOps pipeline for your projects. It simplifies the setup of:

- **Continuous Integration (CI)**: Automatic building and testing
- **Continuous Deployment (CD)**: Automatic deployment to Kubernetes
- **Security Scanning**: SAST, container scanning, secret detection
- **Monitoring**: Application performance monitoring

### Key Benefits

- **No Docker files required**: Auto DevOps creates them automatically
- **No CI/CD configuration needed**: Uses predefined stages
- **Technology auto-detection**: Uses Heroku buildpacks
- **Security built-in**: Includes vulnerability scanning
- **Open Shift alternative**: Similar functionality with GitLab

## Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        GitLab Auto DevOps                        │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐     │
│  │  BUILD   │──▶│   TEST   │──▶│ SECURITY │──▶│  DEPLOY  │     │
│  └──────────┘   └──────────┘   └──────────┘   └──────────┘     │
│       │              │              │              │            │
│       ▼              ▼              ▼              ▼            │
│  ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐     │
│  │ Heroku   │   │ Code     │   │ SAST     │   │ K8s      │     │
│  │ Buildpack│   │ Quality  │   │ Container│   │ Deploy   │     │
│  └──────────┘   └──────────┘   │ Scanning │   └──────────┘     │
│                                │ Secret   │                     │
│                                │ Detection│                     │
│                                └──────────┘                     │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
                                   │
                                   ▼
┌─────────────────────────────────────────────────────────────────┐
│                         AWS EKS Cluster                          │
├─────────────────────────────────────────────────────────────────┤
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                    Nginx Ingress Controller               │   │
│  │                    (Load Balancer)                        │   │
│  └──────────────────────────────────────────────────────────┘   │
│                              │                                   │
│                              ▼                                   │
│  ┌─────────────┐   ┌─────────────┐   ┌─────────────┐           │
│  │   Pod 1     │   │   Pod 2     │   │   Pod N     │           │
│  │ Application │   │ Application │   │ Application │           │
│  └─────────────┘   └─────────────┘   └─────────────┘           │
│                                                                  │
│  ┌──────────────────────────────────────────────────────────┐   │
│  │                  GitLab Kubernetes Agent                  │   │
│  └──────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

## Pipeline Stages

| Stage | Description | Tools Used |
|-------|-------------|------------|
| **Build** | Compiles code, creates Docker image | Heroku Buildpacks, Docker |
| **Test** | Runs unit tests and code quality checks | Built-in testing |
| **Code Quality** | Analyzes code (similar to SonarQube) | GitLab Code Quality |
| **SAST** | Static Application Security Testing | GitLab SAST |
| **Container Scanning** | Checks container vulnerabilities | Trivy/Clair |
| **Secret Detection** | Detects leaked secrets in code | GitLab Secret Detection |
| **Deploy** | Deploys to Kubernetes | Helm, kubectl |
| **Performance** | Tests application performance | Sitespeed.io |

## Prerequisites

- AWS Account with EKS permissions
- GitLab account (SaaS or self-hosted)
- kubectl installed
- Helm 3.x installed
- AWS CLI configured

## Project Structure

```
Project_GitLabAutoDevOps/
├── .gitlab/
│   └── agents/
│       └── agent/
│           └── config.yaml           # GitLab Kubernetes Agent config
├── app/
│   ├── index.js                      # Sample Node.js application
│   ├── package.json                  # Node.js dependencies
│   └── app.json                      # Heroku app configuration
├── scripts/
│   ├── 01-create-eks-cluster.sh      # EKS cluster creation
│   ├── 02-setup-kubectl.sh           # kubectl installation
│   ├── 03-install-helm.sh            # Helm installation
│   ├── 04-configure-aws.sh           # AWS CLI configuration
│   ├── 05-deploy-gitlab-agent.sh     # GitLab Agent deployment
│   ├── 06-install-nginx-ingress.sh   # Nginx Ingress installation
│   ├── 07-get-loadbalancer-ip.sh     # Get LB IP for variables
│   └── 08-cleanup.sh                 # Resource cleanup
├── kubernetes/
│   ├── custom-values.yaml            # Custom Helm values
│   └── namespace.yaml                # Namespace definitions
├── .gitlab-ci.yml                    # GitLab CI/CD configuration
├── Dockerfile                        # Custom Dockerfile (optional)
├── auto-deploy-values.yaml           # Auto DevOps customization
├── SETUP_GUIDE.md                    # Step-by-step setup guide
├── TROUBLESHOOTING.md                # Common issues and solutions
├── CUSTOMIZATION.md                  # Customization options
└── README.md                         # This file
```

## Quick Start

### 1. Create EKS Cluster

```bash
./scripts/01-create-eks-cluster.sh
```

### 2. Configure kubectl

```bash
aws eks update-kubeconfig --name autodevops --region us-east-1
```

### 3. Deploy GitLab Kubernetes Agent

```bash
./scripts/05-deploy-gitlab-agent.sh
```

### 4. Install Nginx Ingress

```bash
./scripts/06-install-nginx-ingress.sh
```

### 5. Configure GitLab Variables

Add these CI/CD variables in GitLab:

| Variable | Description |
|----------|-------------|
| `KUBE_CONTEXT` | `<group>/<project>:agent` |
| `KUBE_INGRESS_BASE_DOMAIN` | `<IP>.nip.io` |
| `KUBE_NAMESPACE` | `default` |

### 6. Enable Auto DevOps

1. Go to **Settings > CI/CD > Auto DevOps**
2. Check "Default to Auto DevOps pipeline"
3. Save changes

## GitLab CI/CD Variables

### Required Variables

```yaml
# Kubernetes Agent Context
KUBE_CONTEXT: "username/autodevops:agent"

# Ingress Base Domain (with nip.io)
KUBE_INGRESS_BASE_DOMAIN: "54.123.45.67.nip.io"

# Deployment Namespace
KUBE_NAMESPACE: "default"
```

### Optional Variables

```yaml
# Custom Dockerfile path
AUTO_DEVOPS_BUILD_IMAGE_EXTRA_ARGS: "--build-arg NODE_ENV=production"
DOCKERFILE_PATH: "Dockerfile"

# Disable specific stages
CODE_QUALITY_DISABLED: "true"
CONTAINER_SCANNING_DISABLED: "true"
SECRET_DETECTION_DISABLED: "true"
SAST_DISABLED: "true"

# Deployment settings
REPLICAS: "3"
ROLLOUT_PERCENTAGE: "25"
```

## Supported Languages

Auto DevOps supports any language with Heroku buildpacks:

- Node.js
- Python
- Java
- PHP
- Ruby
- Go
- Scala
- Clojure

## Tech Stack

- **CI/CD**: GitLab Auto DevOps
- **Container Orchestration**: Kubernetes (AWS EKS)
- **Load Balancer**: Nginx Ingress Controller
- **Build System**: Heroku Buildpacks
- **Container Registry**: GitLab Container Registry
- **Security**: GitLab Security Scanners

## Documentation

- [Setup Guide](SETUP_GUIDE.md) - Complete setup instructions
- [Troubleshooting](TROUBLESHOOTING.md) - Common issues and solutions
- [Customization](CUSTOMIZATION.md) - How to customize Auto DevOps
- [Usage Examples](USAGE.md) - Detailed usage examples

## License

This project is for educational purposes as part of the GitLab CI/CD course.

## Resources

- [GitLab Auto DevOps Documentation](https://docs.gitlab.com/ee/topics/autodevops/)
- [GitLab Kubernetes Agent](https://docs.gitlab.com/ee/user/clusters/agent/)
- [Heroku Buildpacks](https://devcenter.heroku.com/articles/buildpacks)
- [AWS EKS Documentation](https://docs.aws.amazon.com/eks/)
