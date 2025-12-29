# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-01-01

### Added

- Initial project setup for GitLab Auto DevOps
- Sample Node.js application with Express
- Complete infrastructure scripts for AWS EKS
  - EKS cluster creation script
  - kubectl installation script
  - Helm installation script
  - AWS CLI configuration script
  - GitLab Kubernetes Agent deployment script
  - Nginx Ingress Controller installation script
  - Load Balancer IP retrieval script
  - Resource cleanup script
- GitLab CI/CD configuration using Auto DevOps template
- GitLab Kubernetes Agent configuration
- Custom Dockerfile for optional manual builds
- Helm values configuration for deployment customization
- Kubernetes namespace definitions
- Comprehensive documentation
  - README.md - Project overview
  - SETUP_GUIDE.md - Step-by-step setup instructions
  - TROUBLESHOOTING.md - Common issues and solutions
  - CUSTOMIZATION.md - Customization options
  - USAGE.md - Usage examples
  - CHANGELOG.md - Version history
  - CLAUDE.md - AI assistant instructions

### Features

- Automatic build using Heroku Buildpacks
- Automatic testing with code quality analysis
- Security scanning (SAST, Container Scanning, Secret Detection)
- Automatic deployment to Kubernetes (AWS EKS)
- Performance testing
- Health check endpoints (/health, /ready)
- API endpoints for demo purposes
- Nginx Ingress Controller for load balancing
- Support for custom Dockerfile
- Support for custom Helm values
- Incremental rollout support
- Multiple environment support (review, staging, production)

### Infrastructure

- AWS EKS cluster configuration
- GitLab Kubernetes Agent integration
- Nginx Ingress Controller
- Load Balancer with nip.io DNS

### Documentation

- Complete setup guide with screenshots
- Troubleshooting guide for common issues
- Customization guide for advanced users
- Usage examples for different scenarios

## [Unreleased]

### Planned

- Add support for additional cloud providers (GKE, AKS)
- Add Terraform scripts for infrastructure
- Add monitoring with Prometheus/Grafana
- Add example for microservices deployment
- Add GitOps configuration examples
