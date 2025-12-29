# GitLab Auto DevOps Usage Guide

This guide provides practical usage examples for GitLab Auto DevOps.

## Quick Reference

### Essential Commands

```bash
# Create EKS cluster
./scripts/01-create-eks-cluster.sh autodevops us-east-1

# Configure kubectl
aws eks update-kubeconfig --name autodevops --region us-east-1

# Deploy GitLab Agent
./scripts/05-deploy-gitlab-agent.sh

# Install Nginx Ingress
./scripts/06-install-nginx-ingress.sh

# Get Load Balancer IP
./scripts/07-get-loadbalancer-ip.sh

# Cleanup resources
./scripts/08-cleanup.sh
```

---

## Example 1: Deploy Node.js Application

### Project Structure

```
my-node-app/
├── .gitlab/
│   └── agents/
│       └── agent/
│           └── config.yaml
├── .gitlab-ci.yml
├── package.json
├── index.js
└── README.md
```

### package.json

```json
{
  "name": "my-node-app",
  "version": "1.0.0",
  "main": "index.js",
  "scripts": {
    "start": "node index.js",
    "test": "jest"
  },
  "engines": {
    "node": ">=18.0.0"
  },
  "dependencies": {
    "express": "^4.18.2"
  }
}
```

### index.js

```javascript
const express = require('express');
const app = express();
const PORT = process.env.PORT || 5000;

app.get('/health', (req, res) => res.json({ status: 'healthy' }));
app.get('/', (req, res) => res.json({ message: 'Hello from Auto DevOps!' }));

app.listen(PORT, () => console.log(`Server on port ${PORT}`));
```

### .gitlab-ci.yml

```yaml
include:
  - template: Auto-DevOps.gitlab-ci.yml
```

### Deploy

```bash
git init
git remote add origin https://gitlab.com/username/my-node-app.git
git add .
git commit -m "Initial commit"
git push -u origin main
```

---

## Example 2: Deploy Python Flask Application

### Project Structure

```
my-flask-app/
├── .gitlab/
│   └── agents/
│       └── agent/
│           └── config.yaml
├── .gitlab-ci.yml
├── requirements.txt
├── Procfile
└── app.py
```

### requirements.txt

```
flask==3.0.0
gunicorn==21.2.0
```

### Procfile

```
web: gunicorn app:app
```

### app.py

```python
from flask import Flask, jsonify
import os

app = Flask(__name__)

@app.route('/health')
def health():
    return jsonify({'status': 'healthy'})

@app.route('/')
def home():
    return jsonify({'message': 'Hello from Flask on Auto DevOps!'})

if __name__ == '__main__':
    port = int(os.environ.get('PORT', 5000))
    app.run(host='0.0.0.0', port=port)
```

---

## Example 3: Deploy with Custom Dockerfile

### Dockerfile

```dockerfile
FROM python:3.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

COPY . .

ENV PORT=5000
EXPOSE 5000

CMD ["gunicorn", "--bind", "0.0.0.0:5000", "app:app"]
```

### CI/CD Variables

```yaml
DOCKERFILE_PATH: Dockerfile
```

---

## Example 4: Deploy with PostgreSQL Database

### CI/CD Variables

```yaml
# Enable in-cluster PostgreSQL
POSTGRES_ENABLED: "true"
POSTGRES_DB: "myapp_production"
POSTGRES_USER: "myapp"

# Or use external database
DATABASE_URL: "postgresql://user:password@host:5432/mydb"
```

### Application Database Connection

```javascript
const { Pool } = require('pg');
const pool = new Pool({
  connectionString: process.env.DATABASE_URL
});
```

---

## Example 5: Staged Deployment

### Enable Staging Environment

```yaml
# CI/CD Variables
STAGING_ENABLED: "true"
```

### Manual Production Deployment

```yaml
# .gitlab-ci.yml
include:
  - template: Auto-DevOps.gitlab-ci.yml

production:
  when: manual
```

---

## Example 6: Incremental Rollout

### Configure Rollout

```yaml
# CI/CD Variables
INCREMENTAL_ROLLOUT_ENABLED: "true"
INCREMENTAL_ROLLOUT_MODE: "manual"
```

### Rollout Process

1. Deploy to 10% of pods
2. Verify application health
3. Continue to 25%, 50%, 100%

---

## Example 7: Custom Resource Limits

### .gitlab/auto-deploy-values.yaml

```yaml
replicaCount: 3

resources:
  limits:
    cpu: 1000m
    memory: 1Gi
  requests:
    cpu: 200m
    memory: 256Mi

hpa:
  enabled: true
  minReplicas: 2
  maxReplicas: 10
  targetCPUUtilizationPercentage: 70
```

---

## Example 8: Multiple Environments

### Configure Environments

```yaml
# CI/CD Variables for Review Apps
REVIEW_DISABLED: "false"

# Staging configuration
STAGING_ENABLED: "true"
STAGING_REPLICAS: "2"

# Production configuration
PRODUCTION_REPLICAS: "5"
```

### Environment URLs

- **Review**: `review-<branch>.<IP>.nip.io`
- **Staging**: `staging.<IP>.nip.io`
- **Production**: `<project>-production.<IP>.nip.io`

---

## Example 9: Custom Domain with SSL

### DNS Configuration

1. Point your domain to the Load Balancer IP
2. Configure variables:

```yaml
AUTO_DEVOPS_DOMAIN: "myapp.example.com"
LE_ACME_EMAIL: "admin@example.com"
```

### Ingress Annotations

```yaml
# .gitlab/auto-deploy-values.yaml
ingress:
  annotations:
    cert-manager.io/cluster-issuer: "letsencrypt-prod"
    kubernetes.io/tls-acme: "true"
  tls:
    enabled: true
    secretName: myapp-tls
```

---

## Example 10: Monitoring and Alerts

### Enable Prometheus Metrics

```yaml
# .gitlab/auto-deploy-values.yaml
metrics:
  enabled: true
  path: /metrics
```

### Application Metrics (Node.js)

```javascript
const promClient = require('prom-client');
const collectDefaultMetrics = promClient.collectDefaultMetrics;
collectDefaultMetrics({ timeout: 5000 });

const httpRequestDuration = new promClient.Histogram({
  name: 'http_request_duration_seconds',
  help: 'Duration of HTTP requests in seconds',
  labelNames: ['method', 'route', 'status'],
});

app.use((req, res, next) => {
  const start = Date.now();
  res.on('finish', () => {
    const duration = (Date.now() - start) / 1000;
    httpRequestDuration.observe(
      { method: req.method, route: req.path, status: res.statusCode },
      duration
    );
  });
  next();
});

app.get('/metrics', async (req, res) => {
  res.set('Content-Type', promClient.register.contentType);
  res.send(await promClient.register.metrics());
});
```

---

## Monitoring Commands

### Check Deployment Status

```bash
# View pods
kubectl get pods -n default

# View pod logs
kubectl logs -n default <pod-name>

# Watch pods in real-time
kubectl get pods -n default -w

# Describe pod for details
kubectl describe pod <pod-name> -n default
```

### Check Pipeline Status

```bash
# Using GitLab CLI
glab pipeline list
glab pipeline view <id>
```

### Health Checks

```bash
# Check application health
curl https://<app-url>/health

# Check all services
kubectl get svc --all-namespaces
```

---

## Cleanup

### Remove Single Deployment

```bash
# Delete deployment
kubectl delete deployment <app-name> -n default

# Delete service
kubectl delete svc <app-name> -n default

# Delete ingress
kubectl delete ingress <app-name> -n default
```

### Full Cleanup

```bash
# Run cleanup script
./scripts/08-cleanup.sh
```

### Delete from GitLab

1. Go to **Operate > Kubernetes clusters**
2. Select your cluster
3. Click **Remove integration**

---

## Tips and Best Practices

1. **Use Review Apps** for feature branches
2. **Enable SAST** for security scanning
3. **Set resource limits** to prevent runaway containers
4. **Use secrets** for sensitive data
5. **Monitor pipelines** for failures
6. **Test locally** before pushing
7. **Use staging** before production

---

## Reference Links

- [GitLab Auto DevOps Docs](https://docs.gitlab.com/ee/topics/autodevops/)
- [Kubernetes Docs](https://kubernetes.io/docs/)
- [AWS EKS Docs](https://docs.aws.amazon.com/eks/)
- [Helm Docs](https://helm.sh/docs/)
