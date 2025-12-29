/**
 * Sample Node.js Application for GitLab Auto DevOps
 *
 * This application demonstrates Auto DevOps deployment
 * Auto DevOps will automatically detect this as a Node.js app
 * and use Heroku buildpacks for building
 */

const express = require('express');
const app = express();

// Port configuration - Auto DevOps expects PORT environment variable
const PORT = process.env.PORT || 5000;

// Health check endpoint (required for Kubernetes liveness/readiness probes)
app.get('/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    timestamp: new Date().toISOString(),
    uptime: process.uptime()
  });
});

// Readiness check endpoint
app.get('/ready', (req, res) => {
  res.status(200).json({
    status: 'ready',
    timestamp: new Date().toISOString()
  });
});

// Main application endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Welcome to GitLab Auto DevOps Demo!',
    version: process.env.npm_package_version || '1.0.0',
    environment: process.env.NODE_ENV || 'development',
    features: [
      'Automatic Build with Heroku Buildpacks',
      'Automatic Testing',
      'Security Scanning (SAST)',
      'Container Scanning',
      'Secret Detection',
      'Code Quality Analysis',
      'Kubernetes Deployment',
      'Performance Testing'
    ],
    deployment: {
      platform: 'AWS EKS',
      ingress: 'Nginx Ingress Controller',
      agent: 'GitLab Kubernetes Agent'
    }
  });
});

// API endpoint example
app.get('/api/status', (req, res) => {
  res.json({
    status: 'operational',
    services: {
      api: 'online',
      database: 'not configured',
      cache: 'not configured'
    },
    metrics: {
      requests: 0,
      errors: 0,
      latency: '0ms'
    }
  });
});

// API endpoint for Auto DevOps info
app.get('/api/devops', (req, res) => {
  res.json({
    pipeline: 'Auto DevOps',
    stages: [
      { name: 'Build', description: 'Builds Docker image using Heroku buildpacks' },
      { name: 'Test', description: 'Runs application tests' },
      { name: 'Code Quality', description: 'Analyzes code quality (similar to SonarQube)' },
      { name: 'SAST', description: 'Static Application Security Testing' },
      { name: 'Container Scanning', description: 'Scans container for vulnerabilities' },
      { name: 'Secret Detection', description: 'Detects leaked secrets in code' },
      { name: 'Deploy', description: 'Deploys to Kubernetes cluster' },
      { name: 'Performance', description: 'Tests application performance' }
    ],
    variables: [
      { name: 'KUBE_CONTEXT', description: 'Kubernetes agent context' },
      { name: 'KUBE_INGRESS_BASE_DOMAIN', description: 'Load balancer IP with nip.io' },
      { name: 'KUBE_NAMESPACE', description: 'Deployment namespace' }
    ]
  });
});

// Error handling middleware
app.use((err, req, res, next) => {
  console.error('Error:', err.message);
  res.status(500).json({
    error: 'Internal Server Error',
    message: err.message
  });
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    error: 'Not Found',
    message: `Cannot ${req.method} ${req.path}`
  });
});

// Start server
app.listen(PORT, () => {
  console.log(`
╔════════════════════════════════════════════════════════════════╗
║           GitLab Auto DevOps Demo Application                  ║
╠════════════════════════════════════════════════════════════════╣
║  Server started successfully!                                  ║
║  Port: ${PORT.toString().padEnd(55)}║
║  Environment: ${(process.env.NODE_ENV || 'development').padEnd(47)}║
║  Health: http://localhost:${PORT}/health                          ║
╚════════════════════════════════════════════════════════════════╝
  `);
});

// Graceful shutdown
process.on('SIGTERM', () => {
  console.log('SIGTERM received. Performing graceful shutdown...');
  process.exit(0);
});

process.on('SIGINT', () => {
  console.log('SIGINT received. Performing graceful shutdown...');
  process.exit(0);
});

module.exports = app;
