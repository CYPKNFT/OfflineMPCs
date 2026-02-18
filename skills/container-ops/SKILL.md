---
name: container-ops
description: Manage Docker containers, images, volumes, networks, and compose stacks. Use for building images, running services, inspecting logs, executing commands inside containers, and orchestrating multi-service applications.
converted_from: https://github.com/docker/docker-mcp
local_dependencies: docker, docker-compose
offline: true
---

# Container Operations

## Overview

Docker MCP (docker/docker-mcp) is a gateway server written in Go that acts as a proxy routing requests to containerized MCP servers. It exposes zero direct tools itself -- it orchestrates other MCP servers running inside Docker containers via a unified gateway interface.

This skill replaces the gateway with direct Docker CLI and Docker Compose usage. Every operation below maps to a concrete `docker` or `docker compose` command that runs entirely offline against the local Docker daemon. No cloud endpoints or Docker Hub MCP catalog access is required.

Where applicable, Podman equivalents are noted. Podman is a drop-in replacement for Docker in most commands (`alias docker=podman`).

## Dependencies

| Dependency | Minimum Version | Check Command | Install |
|---|---|---|---|
| Docker Engine | 20.10+ | `docker --version` | https://docs.docker.com/engine/install/ |
| Docker Compose | 2.0+ (V2 plugin) | `docker compose version` | Included with Docker Desktop; standalone: `apt install docker-compose-plugin` |
| Podman (optional) | 4.0+ | `podman --version` | `brew install podman` / `apt install podman` |

Verify the daemon is running:

```bash
docker info
# Podman: podman info
```

## Operations

### list-containers

List all containers (running and stopped).

```bash
# Running containers only
docker ps

# All containers (including stopped)
docker ps -a

# Quiet mode (IDs only)
docker ps -aq

# Custom format
docker ps --format "table {{.ID}}\t{{.Names}}\t{{.Status}}\t{{.Ports}}"

# Filter by status
docker ps -f "status=exited"
docker ps -f "name=myapp"
```

Podman: `podman ps -a`

---

### run-container

Start a new container from an image.

```bash
# Basic run (foreground, interactive, auto-remove)
docker run --rm -it ubuntu:22.04 bash

# Detached with port mapping and name
docker run -d --name myapp -p 8080:80 nginx:alpine

# With environment variables and volume mount
docker run -d \
  --name postgres-dev \
  -e POSTGRES_USER=dev \
  -e POSTGRES_PASSWORD=secret \
  -e POSTGRES_DB=mydb \
  -p 5432:5432 \
  -v pgdata:/var/lib/postgresql/data \
  postgres:16

# With resource limits
docker run -d \
  --name worker \
  --memory 512m \
  --cpus 1.0 \
  --restart unless-stopped \
  myapp:latest

# With network and hostname
docker run -d \
  --name api \
  --network mynet \
  --hostname api.local \
  myapi:latest
```

Podman: `podman run` (identical flags).

---

### stop-container

Stop one or more running containers.

```bash
# Stop by name
docker stop myapp

# Stop with timeout (seconds before SIGKILL)
docker stop -t 30 myapp

# Stop multiple containers
docker stop myapp postgres-dev redis

# Stop all running containers
docker stop $(docker ps -q)
```

Podman: `podman stop myapp`

---

### remove-container

Remove one or more stopped containers.

```bash
# Remove by name
docker rm myapp

# Force remove (even if running)
docker rm -f myapp

# Remove and delete associated anonymous volumes
docker rm -v myapp

# Remove all stopped containers
docker container prune -f

# Remove all containers (force)
docker rm -f $(docker ps -aq)
```

Podman: `podman rm -f myapp`

---

### list-images

List locally available images.

```bash
# All images
docker images

# Filter by repository
docker images nginx

# Show image IDs only
docker images -q

# Show with digests
docker images --digests

# Show dangling images (untagged)
docker images -f "dangling=true"

# Custom format
docker images --format "table {{.Repository}}\t{{.Tag}}\t{{.Size}}\t{{.CreatedSince}}"
```

Podman: `podman images`

---

### build-image

Build an image from a Dockerfile.

```bash
# Build from current directory
docker build -t myapp:latest .

# Build with specific Dockerfile
docker build -t myapp:latest -f Dockerfile.prod .

# Build with build arguments
docker build -t myapp:latest \
  --build-arg NODE_ENV=production \
  --build-arg VERSION=1.2.3 \
  .

# Build with no cache
docker build -t myapp:latest --no-cache .

# Build targeting a specific stage (multi-stage)
docker build -t myapp:latest --target production .

# Build with platform specification
docker build -t myapp:latest --platform linux/amd64 .

# BuildKit enabled (recommended)
DOCKER_BUILDKIT=1 docker build -t myapp:latest .
```

Podman: `podman build -t myapp:latest .` (Buildah backend used automatically).

---

### pull-image

Pull an image from a registry (requires network, but included for completeness).

```bash
# Pull latest
docker pull nginx:alpine

# Pull specific platform
docker pull --platform linux/arm64 python:3.12-slim

# Pull by digest
docker pull nginx@sha256:abc123...
```

Podman: `podman pull nginx:alpine`

> **Note:** This operation requires network access to a container registry. For fully offline workflows, use `docker save` / `docker load` to transfer images as tarballs.

```bash
# Export image to tarball (on a connected machine)
docker save -o myapp.tar myapp:latest

# Import image from tarball (offline machine)
docker load -i myapp.tar
```

---

### view-logs

View stdout/stderr output from a container.

```bash
# View all logs
docker logs myapp

# Follow logs in real time
docker logs -f myapp

# Show last N lines
docker logs --tail 100 myapp

# Show logs with timestamps
docker logs -t myapp

# Show logs since a specific time
docker logs --since 2h myapp
docker logs --since "2026-02-13T10:00:00" myapp

# Combine: follow + tail + timestamps
docker logs -f --tail 50 -t myapp
```

Podman: `podman logs -f --tail 100 myapp`

---

### exec-in-container

Execute a command inside a running container.

```bash
# Interactive shell
docker exec -it myapp bash
docker exec -it myapp sh   # for Alpine/minimal images

# Run a one-off command
docker exec myapp ls -la /app

# Run as specific user
docker exec -u root myapp whoami

# Set environment variable for the command
docker exec -e DEBUG=true myapp node healthcheck.js

# Set working directory
docker exec -w /app/src myapp cat config.json
```

Podman: `podman exec -it myapp bash`

---

### compose-up

Start services defined in a `docker-compose.yml` (or `compose.yaml`).

```bash
# Start all services (detached)
docker compose up -d

# Start specific services
docker compose up -d api db

# Build images before starting
docker compose up -d --build

# Force recreate containers (even if unchanged)
docker compose up -d --force-recreate

# Use a specific compose file
docker compose -f docker-compose.prod.yml up -d

# Use multiple compose files (merge/override)
docker compose -f docker-compose.yml -f docker-compose.override.yml up -d

# Scale a service
docker compose up -d --scale worker=3

# Remove orphan containers from previous runs
docker compose up -d --remove-orphans
```

Podman: `podman compose up -d` (requires `podman-compose` or the Docker Compose plugin with Podman socket).

---

### compose-down

Stop and remove services, networks, and optionally volumes.

```bash
# Stop and remove containers + networks
docker compose down

# Also remove volumes (WARNING: destroys data)
docker compose down -v

# Also remove images used by services
docker compose down --rmi all

# Remove only locally-built images
docker compose down --rmi local

# Use a specific compose file
docker compose -f docker-compose.prod.yml down

# Timeout for stopping containers
docker compose down -t 60
```

Podman: `podman compose down`

---

### compose-logs

View logs from compose-managed services.

```bash
# Logs for all services
docker compose logs

# Follow logs
docker compose logs -f

# Logs for specific service(s)
docker compose logs -f api worker

# Last N lines per service
docker compose logs --tail 50

# With timestamps
docker compose logs -t
```

Podman: `podman compose logs -f`

---

### list-volumes

Manage Docker volumes.

```bash
# List all volumes
docker volume ls

# Inspect a volume
docker volume inspect pgdata

# Create a named volume
docker volume create pgdata

# Remove a volume
docker volume rm pgdata

# Remove all unused volumes
docker volume prune -f

# Filter volumes by label
docker volume ls -f "label=env=dev"
```

Podman: `podman volume ls`

---

### list-networks

Manage Docker networks.

```bash
# List all networks
docker network ls

# Inspect a network
docker network inspect mynet

# Create a bridge network
docker network create mynet

# Create with subnet
docker network create --subnet 172.20.0.0/16 mynet

# Connect a running container to a network
docker network connect mynet myapp

# Disconnect a container from a network
docker network disconnect mynet myapp

# Remove a network
docker network rm mynet

# Remove all unused networks
docker network prune -f
```

Podman: `podman network ls`

## Workflow Examples

### 1. Spin up a dev database

Start a PostgreSQL instance with persistent data for local development.

```bash
# Create a volume for data persistence
docker volume create pgdata

# Run PostgreSQL
docker run -d \
  --name postgres-dev \
  -e POSTGRES_USER=dev \
  -e POSTGRES_PASSWORD=secret \
  -e POSTGRES_DB=myapp_dev \
  -p 5432:5432 \
  -v pgdata:/var/lib/postgresql/data \
  postgres:16

# Verify it's running
docker ps -f "name=postgres-dev"

# Connect and test
docker exec -it postgres-dev psql -U dev -d myapp_dev -c "SELECT 1;"

# When done, stop and remove (volume persists)
docker stop postgres-dev && docker rm postgres-dev
```

### 2. Debug a failing container

Diagnose why a container keeps crashing or exiting unexpectedly.

```bash
# Check container status and exit code
docker ps -a -f "name=myapp"

# View recent logs
docker logs --tail 200 myapp

# Inspect full container metadata (env, mounts, state, exit code)
docker inspect myapp

# Check exit code specifically
docker inspect myapp --format '{{.State.ExitCode}}'

# If the container keeps restarting, override entrypoint to get a shell
docker run --rm -it --entrypoint sh myapp:latest

# Check resource usage if still running
docker stats myapp --no-stream

# Check events around the crash time
docker events --since 1h --filter "container=myapp"
```

### 3. Deploy a multi-service stack

Bring up a full application stack (API + database + cache) using Compose.

```bash
# Validate the compose file
docker compose config

# Build all custom images
docker compose build

# Start everything in detached mode
docker compose up -d

# Verify all services are healthy
docker compose ps

# Watch logs across all services
docker compose logs -f

# Scale the worker service
docker compose up -d --scale worker=4

# Tear down when done (keep volumes)
docker compose down
```

### 4. Clean up disk space

Remove unused containers, images, volumes, and networks to reclaim disk space.

```bash
# See disk usage
docker system df

# Remove stopped containers
docker container prune -f

# Remove dangling images
docker image prune -f

# Remove ALL unused images (not just dangling)
docker image prune -a -f

# Remove unused volumes (WARNING: data loss)
docker volume prune -f

# Nuclear option: remove everything unused
docker system prune -a --volumes -f
```

### 5. Build and test a project image

Build a project image, run tests inside it, and verify it works.

```bash
# Build the image
DOCKER_BUILDKIT=1 docker build -t myapp:test .

# Run the test suite inside the container
docker run --rm myapp:test npm test

# Run the app to verify startup
docker run --rm -d --name myapp-verify -p 8080:8080 myapp:test

# Check logs for startup errors
docker logs myapp-verify

# Quick health check
docker exec myapp-verify curl -sf http://localhost:8080/health || echo "UNHEALTHY"

# Clean up
docker stop myapp-verify
docker rmi myapp:test
```

## Troubleshooting

| Problem | Diagnosis | Fix |
|---|---|---|
| `Cannot connect to the Docker daemon` | Docker daemon not running | `sudo systemctl start docker` or open Docker Desktop |
| `permission denied while trying to connect` | Current user not in docker group | `sudo usermod -aG docker $USER` then log out/in |
| Container exits immediately | Application crash or misconfiguration | `docker logs <name>` and `docker inspect <name> --format '{{.State.ExitCode}}'` |
| Port already in use | Another process or container on same port | `lsof -i :<port>` or `docker ps` to find conflict; change `-p` mapping |
| `no space left on device` | Docker storage full | `docker system prune -a --volumes -f` or increase Docker disk allocation |
| Image build fails at dependency install | Network issue or cache stale | `docker build --no-cache .` or check `docker network ls` |
| Compose services cannot reach each other | Not on the same network | Ensure services are in the same compose file (shared default network) or use explicit `networks:` |
| Volume data not persisting | Using anonymous volume or `--rm` flag | Use named volumes (`-v mydata:/path`) and avoid `docker rm -v` |
| `exec` fails with "container not running" | Container exited or in restart loop | `docker ps -a` to check status; restart or override entrypoint |
| Podman: `docker compose` not found | Compose plugin not installed for Podman | Install `podman-compose` (`pip install podman-compose`) or enable Docker Compose compatibility socket |

## Update Procedure

Docker CLI and Docker Compose are updated through your system package manager or Docker Desktop.

```bash
# macOS (Docker Desktop)
# Update via Docker Desktop > Settings > Software updates

# macOS (Homebrew, standalone)
brew upgrade docker docker-compose

# Ubuntu/Debian
sudo apt update && sudo apt upgrade docker-ce docker-compose-plugin

# Podman
brew upgrade podman          # macOS
sudo apt upgrade podman      # Debian/Ubuntu

# Verify versions after update
docker --version
docker compose version
```

To check for the latest version:

```bash
docker version --format '{{.Client.Version}}'
```
