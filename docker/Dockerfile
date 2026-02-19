# Multi-stage Dockerfile for multi-cloud deployment
# Adjust based on your application stack

# Build stage
FROM node:20-alpine AS builder

WORKDIR /app

# Copy package files
COPY package*.json ./

# Install dependencies
RUN npm ci --only=production

# Copy source code
COPY src/ ./src/

# Build the application (if applicable)
# RUN npm run build

# Production stage
FROM node:20-alpine AS production

# Add non-root user for security
RUN addgroup -g 1001 -S appgroup && \
    adduser -u 1001 -S appuser -G appgroup

WORKDIR /app

# Copy built artifacts from builder
COPY --from=builder --chown=appuser:appgroup /app/node_modules ./node_modules
COPY --from=builder --chown=appuser:appgroup /app/src ./src
COPY --chown=appuser:appgroup package*.json ./

# Build arguments for metadata
ARG BUILD_NUMBER
ARG GIT_COMMIT

# Add labels for traceability
LABEL maintainer="devops@company.com" \
      version="${BUILD_NUMBER}" \
      git.commit="${GIT_COMMIT}" \
      description="Multi-cloud application"

# Set environment variables
ENV NODE_ENV=production \
    PORT=8080

# Expose application port
EXPOSE 8080

# Switch to non-root user
USER appuser

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=5s --retries=3 \
    CMD wget --no-verbose --tries=1 --spider http://localhost:8080/health || exit 1

# Start the application
CMD ["node", "src/index.js"]
