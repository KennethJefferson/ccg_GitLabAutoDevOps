# Custom Dockerfile for GitLab Auto DevOps
# This file is OPTIONAL - Auto DevOps can build without it using Heroku buildpacks
# Use this when you need custom build configuration

# Build stage
FROM node:18-alpine AS builder

WORKDIR /app

# Copy package files
COPY app/package*.json ./

# Install dependencies
RUN npm ci --only=production

# Copy application source
COPY app/ .

# Production stage
FROM node:18-alpine AS production

# Add labels for GitLab
LABEL maintainer="GitLab Auto DevOps Course"
LABEL version="1.0.0"
LABEL description="GitLab Auto DevOps Demo Application"

# Create non-root user for security
RUN addgroup -g 1001 -S nodejs && \
    adduser -S nodejs -u 1001 -G nodejs

WORKDIR /app

# Copy built application from builder stage
COPY --from=builder --chown=nodejs:nodejs /app ./

# Set environment variables
ENV NODE_ENV=production
ENV PORT=5000

# Switch to non-root user
USER nodejs

# Expose port (Auto DevOps expects PORT environment variable)
EXPOSE 5000

# Health check for Kubernetes
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD node -e "require('http').get('http://localhost:5000/health', (res) => process.exit(res.statusCode === 200 ? 0 : 1))" || exit 1

# Start application
CMD ["node", "index.js"]
