# GitLab Auto DevOps Troubleshooting Guide

This guide covers common issues and solutions when working with GitLab Auto DevOps.

## Table of Contents

1. [Build Issues](#build-issues)
2. [Test Issues](#test-issues)
3. [Deployment Issues](#deployment-issues)
4. [Agent Issues](#agent-issues)
5. [Ingress Issues](#ingress-issues)
6. [Port Configuration](#port-configuration)
7. [Database Issues](#database-issues)

---

## Build Issues

### Unable to Select Buildpack

**Error**: `Unable to select a buildpack`

**Cause**: Heroku buildpacks couldn't detect your application type.

**Solution**:
1. Ensure your project has the correct structure:
   - Node.js: `package.json` in root
   - Python: `requirements.txt` or `setup.py`
   - Java: `pom.xml` or `build.gradle`
   - PHP: `composer.json`

2. Specify a custom buildpack:
   ```yaml
   # In CI/CD Variables
   BUILDPACK_URL: https://github.com/heroku/heroku-buildpack-nodejs
   ```

3. Use a custom Dockerfile (recommended for complex projects)

### Custom Dockerfile Not Used

**Error**: Build ignores your Dockerfile

**Solution**: Add the variable in CI/CD settings:
```yaml
Variable: DOCKERFILE_PATH
Value: Dockerfile
```

Or if in a subdirectory:
```yaml
Variable: DOCKERFILE_PATH
Value: app/Dockerfile
```

### Build Timeout

**Error**: Build job times out

**Solution**:
1. Increase timeout in `.gitlab-ci.yml`:
   ```yaml
   build:
     timeout: 2h
   ```

2. Optimize your build:
   - Use multi-stage Docker builds
   - Cache dependencies
   - Use `.dockerignore`

---

## Test Issues

### Tests Failing

**Error**: Test stage fails

**Solution**:
1. Check test output in the job log
2. Ensure test dependencies are installed
3. Verify test commands in `package.json`:
   ```json
   {
     "scripts": {
       "test": "jest --passWithNoTests"
     }
   }
   ```

### Code Quality Times Out

**Error**: Code quality job takes too long

**Solution**: Disable if not needed:
```yaml
# CI/CD Variables
CODE_QUALITY_DISABLED: "true"
```

Or reduce scope:
```yaml
CODE_QUALITY_TIMEOUT: "1800"
```

---

## Deployment Issues

### Application Not Accessible

**Error**: Can't access application after deployment

**Solutions**:

1. Check if pods are running:
   ```bash
   kubectl get pods -n default
   ```

2. Check pod logs:
   ```bash
   kubectl logs -n default <pod-name>
   ```

3. Verify the ingress:
   ```bash
   kubectl get ingress -n default
   ```

4. Check the URL format - use the link from the production job output

### SSL Certificate Warning

**Symptom**: Browser shows "Not Secure" warning

**Explanation**: Auto DevOps uses `nip.io` which provides wildcard DNS but not trusted SSL certificates.

**Solutions**:
1. Click "Advanced" > "Proceed to site" (development only)
2. Configure Let's Encrypt for production:
   ```yaml
   # CI/CD Variables
   AUTO_DEVOPS_DOMAIN: your-domain.com
   LE_ACME_EMAIL: email@example.com
   ```

### Pods in CrashLoopBackOff

**Error**: Pods keep restarting

**Solutions**:

1. Check pod logs:
   ```bash
   kubectl logs -n default <pod-name> --previous
   ```

2. Check if application listens on correct port
3. Verify health check endpoints exist:
   - `/health` for liveness
   - `/ready` for readiness

4. Check resource limits aren't too low:
   ```yaml
   # auto-deploy-values.yaml
   resources:
     limits:
       memory: 512Mi
     requests:
       memory: 256Mi
   ```

---

## Agent Issues

### Agent Not Connecting

**Error**: Agent shows "Never connected" in GitLab

**Solutions**:

1. Verify agent pod is running:
   ```bash
   kubectl get pods -n gitlab-agent
   ```

2. Check agent logs:
   ```bash
   kubectl logs -n gitlab-agent -l app=gitlab-agent
   ```

3. Verify config file exists at:
   `.gitlab/agents/agent/config.yaml`

4. Check the project path in config.yaml matches exactly

5. Re-register the agent if token expired

### Agent Token Expired

**Error**: Agent disconnects after token expires

**Solution**:
1. Go to GitLab > Operate > Kubernetes clusters
2. Delete the existing agent
3. Register a new agent
4. Update the Helm deployment:
   ```bash
   helm upgrade agent gitlab/gitlab-agent \
       --namespace gitlab-agent \
       --set config.token=<NEW_TOKEN>
   ```

---

## Ingress Issues

### No External IP

**Error**: Load Balancer shows `<pending>` for EXTERNAL-IP

**Solutions**:

1. Wait longer (AWS can take 5-10 minutes)

2. Check LoadBalancer events:
   ```bash
   kubectl describe svc ingress-nginx-controller -n ingress-nginx
   ```

3. Verify AWS permissions for creating LoadBalancers

4. Check AWS quotas for Elastic Load Balancers

### Get IP from AWS DNS Name

**Issue**: AWS shows DNS name instead of IP

**Solution**:
```bash
# Get the DNS name
kubectl get svc ingress-nginx-controller -n ingress-nginx

# Resolve to IP
nslookup <dns-name>

# Use the IP from "Non-authoritative answer"
```

---

## Port Configuration

### Application Uses Non-Standard Port

**Error**: Application runs on port 3000 but deployment expects 5000

**Solution 1**: Create `.gitlab/auto-deploy-values.yaml`:
```yaml
service:
  internalPort: 3000
  externalPort: 80
```

**Solution 2**: Add CI/CD variable:
```yaml
Variable: HELM_UPGRADE_EXTRA_ARGS
Value: --set service.internalPort=3000
```

**Solution 3**: Set PORT environment variable in your app:
```javascript
const PORT = process.env.PORT || 5000;
```

### Multiple Ports

**Issue**: Application needs multiple ports exposed

**Solution**: Use custom values file:
```yaml
# .gitlab/auto-deploy-values.yaml
service:
  internalPort: 5000
  externalPort: 5000

# Additional ports via Helm values
extraContainerPorts:
  - containerPort: 8080
    protocol: TCP
```

---

## Database Issues

### PostgreSQL Connection Failed

**Error**: Can't connect to database

**Solutions**:

1. Enable PostgreSQL:
   ```yaml
   # CI/CD Variables
   POSTGRES_ENABLED: "true"
   ```

2. Check database credentials:
   ```yaml
   POSTGRES_USER: "user"
   POSTGRES_PASSWORD: "password"
   POSTGRES_DB: "app_production"
   ```

3. Use external database (recommended for production):
   ```yaml
   DATABASE_URL: "postgresql://user:pass@host:5432/db"
   POSTGRES_ENABLED: "false"
   ```

### Database Migration Fails

**Error**: Migration scripts fail during deployment

**Solution**: Add pre-deploy hook:
```yaml
# .gitlab/auto-deploy-values.yaml
lifecycle:
  preStop:
    exec:
      command: ["sh", "-c", "npm run migrate"]
```

---

## General Debugging

### View All Resources

```bash
# All pods across namespaces
kubectl get pods --all-namespaces

# Describe a specific pod
kubectl describe pod <pod-name> -n <namespace>

# Get pod logs
kubectl logs <pod-name> -n <namespace>

# Execute command in pod
kubectl exec -it <pod-name> -n <namespace> -- /bin/sh
```

### Check Pipeline Variables

```bash
# In a pipeline job, add:
script:
  - env | sort
```

### Enable Debug Logging

```yaml
# CI/CD Variables
CI_DEBUG_TRACE: "true"
```

**Warning**: This exposes all variables including secrets!

---

## Disabling Specific Stages

If certain stages aren't needed:

```yaml
# CI/CD Variables
CODE_QUALITY_DISABLED: "true"
CONTAINER_SCANNING_DISABLED: "true"
SECRET_DETECTION_DISABLED: "true"
SAST_DISABLED: "true"
DAST_DISABLED: "true"
PERFORMANCE_DISABLED: "true"
LICENSE_MANAGEMENT_DISABLED: "true"
DEPENDENCY_SCANNING_DISABLED: "true"
```

---

## Getting Help

1. Check [GitLab Auto DevOps Documentation](https://docs.gitlab.com/ee/topics/autodevops/)
2. View [GitLab Issue Tracker](https://gitlab.com/gitlab-org/gitlab/-/issues)
3. Check pipeline job logs for detailed errors
4. Use `kubectl describe` for Kubernetes-level issues
