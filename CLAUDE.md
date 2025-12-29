# Claude AI Assistant Instructions

This document provides instructions for AI assistants working on this project.

## Project Overview

This is a **GitLab Auto DevOps** project that demonstrates automated CI/CD deployment to AWS EKS. The project includes:

- Sample Node.js application
- Infrastructure scripts for AWS EKS
- GitLab CI/CD configuration
- Kubernetes deployment configurations
- Comprehensive documentation

## Key Technologies

- **GitLab Auto DevOps**: Automated CI/CD pipeline
- **AWS EKS**: Kubernetes cluster hosting
- **Heroku Buildpacks**: Application build system
- **Helm**: Kubernetes package manager
- **Nginx Ingress**: Load balancer and ingress controller
- **Node.js/Express**: Sample application

## Project Structure

```
Project_GitLabAutoDevOps/
├── .gitlab/
│   └── agents/agent/config.yaml    # GitLab K8s Agent config
├── app/
│   ├── index.js                    # Main application
│   ├── package.json                # Dependencies
│   ├── app.json                    # Heroku config
│   └── index.test.js               # Tests
├── scripts/
│   ├── 01-create-eks-cluster.sh    # EKS setup
│   ├── 02-setup-kubectl.sh         # kubectl install
│   ├── 03-install-helm.sh          # Helm install
│   ├── 04-configure-aws.sh         # AWS CLI config
│   ├── 05-deploy-gitlab-agent.sh   # Agent deployment
│   ├── 06-install-nginx-ingress.sh # Ingress setup
│   ├── 07-get-loadbalancer-ip.sh   # Get LB IP
│   └── 08-cleanup.sh               # Cleanup
├── kubernetes/
│   ├── namespace.yaml              # K8s namespaces
│   └── custom-values.yaml          # Helm values
├── .gitlab-ci.yml                  # CI/CD config
├── Dockerfile                      # Custom Docker build
├── auto-deploy-values.yaml         # Auto DevOps values
└── *.md                            # Documentation
```

## Important Files

### .gitlab-ci.yml

The main CI/CD configuration file. Uses the Auto DevOps template:

```yaml
include:
  - template: Auto-DevOps.gitlab-ci.yml
```

### Agent Configuration

Located at `.gitlab/agents/agent/config.yaml`:

```yaml
ci_access:
  projects:
    - id: username/autodevops
```

### Helm Values

Custom deployment values in `auto-deploy-values.yaml`:
- Replica counts
- Resource limits
- Health check paths
- Ingress configuration

## CI/CD Variables

These variables must be set in GitLab CI/CD settings:

| Variable | Description |
|----------|-------------|
| `KUBE_CONTEXT` | Agent context path |
| `KUBE_INGRESS_BASE_DOMAIN` | IP.nip.io domain |
| `KUBE_NAMESPACE` | Deployment namespace |

## Common Tasks

### Adding New Endpoints

Edit `app/index.js`:

```javascript
app.get('/api/new-endpoint', (req, res) => {
  res.json({ data: 'your data' });
});
```

### Modifying Resource Limits

Edit `auto-deploy-values.yaml`:

```yaml
resources:
  limits:
    cpu: 1000m
    memory: 1Gi
```

### Adding Environment Variables

Add to GitLab CI/CD Variables or in `auto-deploy-values.yaml`:

```yaml
env:
  NEW_VAR: "value"
```

### Disabling Pipeline Stages

Add CI/CD variables:

```yaml
CODE_QUALITY_DISABLED: "true"
SAST_DISABLED: "true"
```

## Testing Changes

1. Make changes to code
2. Commit and push to GitLab
3. Auto DevOps pipeline triggers automatically
4. Monitor pipeline in GitLab > Build > Pipelines
5. Access deployed app at the production URL

## Debugging

### Check Pod Status

```bash
kubectl get pods -n default
kubectl logs -n default <pod-name>
kubectl describe pod <pod-name> -n default
```

### Check Ingress

```bash
kubectl get ingress -n default
kubectl describe ingress <ingress-name> -n default
```

### Check Agent

```bash
kubectl get pods -n gitlab-agent
kubectl logs -n gitlab-agent -l app=gitlab-agent
```

## Notes for AI Assistants

1. **Don't modify .gitlab-ci.yml template** - Use variables instead
2. **Scripts use Bash** - Ensure proper error handling
3. **Port 5000** is the default - Match in Dockerfile and values
4. **nip.io** provides DNS - No custom domain setup needed
5. **Health endpoints** are required at `/health` and `/ready`
6. **Tests run automatically** - Ensure tests pass before pushing

## References

- [GitLab Auto DevOps](https://docs.gitlab.com/ee/topics/autodevops/)
- [GitLab Kubernetes Agent](https://docs.gitlab.com/ee/user/clusters/agent/)
- [AWS EKS](https://docs.aws.amazon.com/eks/)
- [Helm Charts](https://helm.sh/docs/)
