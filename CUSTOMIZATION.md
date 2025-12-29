# GitLab Auto DevOps Customization Guide

This guide explains how to customize GitLab Auto DevOps for your specific needs.

## Table of Contents

1. [Customization Overview](#customization-overview)
2. [Custom Dockerfile](#custom-dockerfile)
3. [Custom Buildpacks](#custom-buildpacks)
4. [Helm Values](#helm-values)
5. [Environment Variables](#environment-variables)
6. [Deployment Strategies](#deployment-strategies)
7. [Disabling Stages](#disabling-stages)
8. [Database Configuration](#database-configuration)
9. [Monitoring](#monitoring)
10. [Advanced Customization](#advanced-customization)

---

## Customization Overview

Auto DevOps can be customized through:

1. **CI/CD Variables** - Quick configuration changes
2. **Helm Values** - Kubernetes deployment settings
3. **Custom Dockerfile** - Full control over build
4. **Custom .gitlab-ci.yml** - Override specific jobs

---

## Custom Dockerfile

### Using Your Own Dockerfile

1. Create a `Dockerfile` in your project root:

```dockerfile
# Build stage
FROM node:18-alpine AS builder
WORKDIR /app
COPY package*.json ./
RUN npm ci --only=production
COPY . .

# Production stage
FROM node:18-alpine
WORKDIR /app
COPY --from=builder /app ./
ENV NODE_ENV=production
ENV PORT=5000
EXPOSE 5000
CMD ["node", "index.js"]
```

2. Add CI/CD variable:
```yaml
Variable: DOCKERFILE_PATH
Value: Dockerfile
```

### Dockerfile in Subdirectory

If your Dockerfile is in a subdirectory:
```yaml
Variable: DOCKERFILE_PATH
Value: app/Dockerfile

Variable: AUTO_DEVOPS_BUILD_IMAGE_CNB_BUILDER
Value: ""  # Disable CNB to use Dockerfile
```

### Docker Build Arguments

Pass build arguments:
```yaml
Variable: AUTO_DEVOPS_BUILD_IMAGE_EXTRA_ARGS
Value: --build-arg NODE_ENV=production --build-arg API_URL=https://api.example.com
```

---

## Custom Buildpacks

### Specify Buildpack URL

```yaml
Variable: BUILDPACK_URL
Value: https://github.com/heroku/heroku-buildpack-nodejs
```

### Multiple Buildpacks

```yaml
Variable: BUILDPACK_URL
Value: https://github.com/heroku/heroku-buildpack-apt,https://github.com/heroku/heroku-buildpack-nodejs
```

### Cloud Native Buildpacks (CNB)

Specify a custom CNB builder:
```yaml
Variable: AUTO_DEVOPS_BUILD_IMAGE_CNB_BUILDER
Value: heroku/builder:22
```

---

## Helm Values

### Using auto-deploy-values.yaml

Create `.gitlab/auto-deploy-values.yaml` in your project:

```yaml
# Replica configuration
replicaCount: 3

# Resource limits
resources:
  limits:
    cpu: 500m
    memory: 512Mi
  requests:
    cpu: 100m
    memory: 128Mi

# Container port configuration
service:
  internalPort: 5000
  externalPort: 80

# Ingress configuration
ingress:
  enabled: true
  annotations:
    kubernetes.io/ingress.class: nginx
    nginx.ingress.kubernetes.io/proxy-body-size: "100m"

# Health checks
livenessProbe:
  path: /health
  initialDelaySeconds: 15
  periodSeconds: 10

readinessProbe:
  path: /ready
  initialDelaySeconds: 5
  periodSeconds: 5

# Environment variables
env:
  NODE_ENV: production
  LOG_LEVEL: info

# Horizontal Pod Autoscaler
hpa:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 70
```

### Override via CI/CD Variables

```yaml
Variable: HELM_UPGRADE_EXTRA_ARGS
Value: --set replicaCount=5 --set resources.limits.memory=1Gi
```

---

## Environment Variables

### Application Environment Variables

Add via CI/CD settings:
```yaml
MY_APP_CONFIG: "value"
DATABASE_URL: "postgresql://..."
API_KEY: "secret"  # Mark as masked
```

### Kubernetes Secrets

Reference secrets in Helm values:
```yaml
# auto-deploy-values.yaml
envSecrets:
  DATABASE_PASSWORD:
    secret: db-credentials
    key: password
```

### ConfigMaps

```yaml
# auto-deploy-values.yaml
extraEnv:
  - name: CONFIG_PATH
    valueFrom:
      configMapKeyRef:
        name: app-config
        key: path
```

---

## Deployment Strategies

### Continuous Deployment

Deploy automatically on every push to main:
```yaml
Variable: STAGING_ENABLED
Value: "false"

Variable: PRODUCTION_REPLICAS
Value: "3"
```

### Manual Production Deployment

Require approval for production:
```yaml
# .gitlab-ci.yml
include:
  - template: Auto-DevOps.gitlab-ci.yml

production:
  when: manual
```

### Incremental Rollout

Deploy gradually to production:
```yaml
Variable: INCREMENTAL_ROLLOUT_MODE
Value: manual  # or "timed"

Variable: INCREMENTAL_ROLLOUT_ENABLED
Value: "true"
```

This creates jobs for:
- 10% rollout
- 25% rollout
- 50% rollout
- 100% rollout

### Canary Deployments

```yaml
Variable: CANARY_ENABLED
Value: "true"

Variable: CANARY_REPLICAS
Value: "1"
```

---

## Disabling Stages

### Disable Security Scanning

```yaml
SAST_DISABLED: "true"
CONTAINER_SCANNING_DISABLED: "true"
SECRET_DETECTION_DISABLED: "true"
DEPENDENCY_SCANNING_DISABLED: "true"
```

### Disable Quality Checks

```yaml
CODE_QUALITY_DISABLED: "true"
LICENSE_MANAGEMENT_DISABLED: "true"
```

### Disable Performance Testing

```yaml
PERFORMANCE_DISABLED: "true"
DAST_DISABLED: "true"
BROWSER_PERFORMANCE_DISABLED: "true"
LOAD_PERFORMANCE_DISABLED: "true"
```

### Disable Review Apps

```yaml
REVIEW_DISABLED: "true"
```

---

## Database Configuration

### In-Cluster PostgreSQL

Enable built-in PostgreSQL (development only):
```yaml
Variable: POSTGRES_ENABLED
Value: "true"

Variable: POSTGRES_DB
Value: "app_production"
```

### External Database

Use external database (recommended for production):
```yaml
Variable: POSTGRES_ENABLED
Value: "false"

Variable: DATABASE_URL
Value: "postgresql://user:pass@rds.amazonaws.com:5432/mydb"
```

### Database Migrations

Add migration to deployment:
```yaml
# auto-deploy-values.yaml
preDeployHook:
  enabled: true
  command: ["npm", "run", "migrate"]
```

---

## Monitoring

### Enable Prometheus Metrics

```yaml
# auto-deploy-values.yaml
metrics:
  enabled: true
  path: /metrics
  port: 9090
```

### Custom Metrics

Expose metrics from your application:
```javascript
const client = require('prom-client');
const collectDefaultMetrics = client.collectDefaultMetrics;
collectDefaultMetrics();

app.get('/metrics', async (req, res) => {
  res.set('Content-Type', client.register.contentType);
  res.send(await client.register.metrics());
});
```

---

## Advanced Customization

### Override Specific Jobs

```yaml
# .gitlab-ci.yml
include:
  - template: Auto-DevOps.gitlab-ci.yml

# Override build job
build:
  before_script:
    - echo "Custom build preparation"
  after_script:
    - echo "Build completed"

# Override test job
test:
  script:
    - npm run test:coverage
  coverage: '/Coverage: \d+\.\d+%/'
```

### Add Custom Jobs

```yaml
include:
  - template: Auto-DevOps.gitlab-ci.yml

# Add custom job
custom-security-scan:
  stage: test
  image: security-scanner:latest
  script:
    - scan --target ./src
  artifacts:
    reports:
      junit: security-report.xml
```

### Custom Stages

```yaml
include:
  - template: Auto-DevOps.gitlab-ci.yml

stages:
  - build
  - test
  - custom-validation  # Add custom stage
  - review
  - staging
  - production

custom-validation:
  stage: custom-validation
  script:
    - ./validate.sh
```

### Complete Custom Pipeline

For full control, don't include the template:

```yaml
# .gitlab-ci.yml
stages:
  - build
  - test
  - security
  - deploy

variables:
  DOCKER_IMAGE: $CI_REGISTRY_IMAGE:$CI_COMMIT_SHA

build:
  stage: build
  image: docker:latest
  services:
    - docker:dind
  script:
    - docker build -t $DOCKER_IMAGE .
    - docker push $DOCKER_IMAGE

test:
  stage: test
  image: $DOCKER_IMAGE
  script:
    - npm test

deploy:
  stage: deploy
  image: bitnami/kubectl:latest
  script:
    - kubectl set image deployment/app app=$DOCKER_IMAGE
  only:
    - main
```

---

## Best Practices

1. **Start with defaults** - Only customize what you need
2. **Use variables first** - Before creating custom jobs
3. **Test in staging** - Enable staging environment for testing
4. **Security first** - Keep security scans enabled
5. **Monitor deployments** - Set up alerts for failed pipelines
6. **Document changes** - Keep track of customizations

---

## Reference

- [Auto DevOps Variables](https://docs.gitlab.com/ee/topics/autodevops/customize.html#auto-devops-cicd-variables)
- [Auto Deploy Helm Chart](https://gitlab.com/gitlab-org/cluster-integration/auto-deploy-image/-/tree/master/assets/auto-deploy-app)
- [Buildpacks](https://buildpacks.io/)
- [Kubernetes Resources](https://kubernetes.io/docs/concepts/)
