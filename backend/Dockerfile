# Stage 1: Build/Development
FROM node:20-alpine AS base

WORKDIR /app

# Copy manifests first to leverage Docker cache
COPY package*.json ./

# Install all dependencies (including devDeps for testing/building if needed)
RUN npm ci

# Copy the rest of the source code
COPY . .

# Stage 2: Production
FROM node:20-alpine AS release
WORKDIR /app

# Only copy production dependencies and source
COPY --from=base /app/package*.json ./
RUN npm ci --only=production && npm cache clean --force
COPY --from=base /app .

# Use a non-root user for security
USER node

EXPOSE 3000

CMD ["node", "server.js"]