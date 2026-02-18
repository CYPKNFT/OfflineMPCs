#!/bin/bash
# ==============================================================================
# start.sh — Launch self-hosted services and open them in the browser
# ==============================================================================
#
# Part of the OfflineMPCs self-hosted stack. Manages Docker Compose services
# for Outline (knowledge base) and Plane (project management).
#
# Each service runs as a set of Docker containers defined in its own
# docker-compose.yml. This script handles starting them, waiting until
# they're actually responding to HTTP requests, and then opening the
# browser automatically.
#
# Prerequisites:
#   - Docker Desktop installed and running
#   - curl (used to poll service health)
#
# Usage:
#   ./start.sh                    # Start all services and open in browser
#   ./start.sh outline            # Start only Outline (http://localhost:3000)
#   ./start.sh plane              # Start only Plane (http://localhost:8080)
#   ./start.sh stop               # Stop all running services
#   ./start.sh stop outline       # Stop only Outline
#   ./start.sh stop plane         # Stop only Plane
#   ./start.sh restart            # Restart all services
#   ./start.sh restart outline    # Restart only Outline
#   ./start.sh logs               # Tail logs from all services
#   ./start.sh logs outline       # Tail logs from Outline only
#   ./start.sh logs plane         # Tail logs from Plane only
#   ./start.sh update             # Pull latest images and restart
#   ./start.sh status             # Check which services are running
#
# Works on: macOS, Linux, Windows (Git Bash / WSL / MSYS2)
# For native Windows PowerShell, use start.ps1 instead.
# ==============================================================================

# Exit on any error or undefined variable
set -eu

# ── Configuration ─────────────────────────────────────────────────────
# Resolve the directory this script lives in (local-software/)
BASE="$(cd "$(dirname "$0")" && pwd)"

# Paths to each service's Docker Compose directory
OUTLINE_DIR="$BASE/outline"
PLANE_DIR="$BASE/plane"

# URLs where each service will be accessible after starting
OUTLINE_URL="http://localhost:3000"
PLANE_URL="http://localhost:8080"

# Maximum time (seconds) to wait for a service to respond before giving up
TIMEOUT=120

# ── Helpers ───────────────────────────────────────────────────────────

# open_browser <url>
# Opens a URL in the user's default browser. Detects the platform and
# uses the appropriate command (open on macOS, xdg-open on Linux,
# start on Windows/Git Bash). Falls back to printing the URL if the
# platform isn't recognized.
open_browser() {
  local url="$1"
  case "$(uname -s)" in
    Darwin)                    open "$url" ;;
    Linux)                     xdg-open "$url" 2>/dev/null || echo "  Open manually: $url" ;;
    MINGW*|MSYS*|CYGWIN*)      start "$url" ;;
    *)                         echo "  Open manually: $url" ;;
  esac
}

# wait_for <url> <display_name> <compose_dir>
# Polls a URL every 2 seconds until it gets an HTTP response (any 2xx/3xx).
# Shows a progress indicator while waiting. Returns 0 on success, 1 on timeout.
# On timeout, prints a hint to check the Docker Compose logs.
wait_for() {
  local url="$1"
  local name="$2"
  local compose_dir="$3"
  local elapsed=0

  printf "  Waiting for %s " "$name"
  while [ $elapsed -lt $TIMEOUT ]; do
    # curl -s (silent) -f (fail on HTTP errors) -o /dev/null (discard body)
    if curl -sf -o /dev/null "$url" 2>/dev/null; then
      echo " ready! (${elapsed}s)"
      return 0
    fi
    printf "."
    sleep 2
    elapsed=$((elapsed + 2))
  done

  echo " timed out after ${TIMEOUT}s"
  echo "  Check logs: $0 logs $(basename "$compose_dir")"
  return 1
}

# resolve_target <service_name>
# Takes an optional service name (outline, plane, or empty for all)
# and returns which services to operate on. Used by stop/restart/logs
# to support selective targeting.
# Returns: "outline", "plane", or "all"
resolve_target() {
  local target="${1:-all}"
  case "$target" in
    outline|plane) echo "$target" ;;
    *)             echo "all" ;;
  esac
}

# ── Start Commands ────────────────────────────────────────────────────

# start_outline
# Starts the Outline knowledge base (Notion replacement).
# Containers: outline app + PostgreSQL + Valkey (Redis-compatible cache)
# Accessible at: http://localhost:3000
start_outline() {
  echo "Starting Outline (knowledge base)..."
  docker compose -f "$OUTLINE_DIR/docker-compose.yml" up -d
  echo ""
  if wait_for "$OUTLINE_URL" "Outline" "$OUTLINE_DIR"; then
    open_browser "$OUTLINE_URL"
    echo "  Outline is live at $OUTLINE_URL"
  fi
}

# start_plane
# Starts the Plane project management platform (Jira replacement).
# Containers: web + api + workers + PostgreSQL + Valkey + RabbitMQ + MinIO + proxy
# Accessible at: http://localhost:8080
start_plane() {
  echo "Starting Plane (project management)..."
  docker compose -f "$PLANE_DIR/docker-compose.yml" up -d
  echo ""
  if wait_for "$PLANE_URL" "Plane" "$PLANE_DIR"; then
    open_browser "$PLANE_URL"
    echo "  Plane is live at $PLANE_URL"
  fi
}

# ── Stop Commands ─────────────────────────────────────────────────────

# stop_service <target>
# Stops containers for the given target (outline, plane, or all).
# Data is preserved in Docker volumes — containers can be restarted
# without losing anything.
stop_service() {
  local target="$1"

  if [ "$target" = "outline" ] || [ "$target" = "all" ]; then
    echo "  Stopping Outline..."
    docker compose -f "$OUTLINE_DIR/docker-compose.yml" down 2>/dev/null || true
  fi

  if [ "$target" = "plane" ] || [ "$target" = "all" ]; then
    echo "  Stopping Plane..."
    docker compose -f "$PLANE_DIR/docker-compose.yml" down 2>/dev/null || true
  fi
}

# ── Restart Commands ──────────────────────────────────────────────────

# restart_service <target>
# Stops then starts the given target. Useful after editing env files
# or docker-compose.yml. Waits for services and opens the browser.
restart_service() {
  local target="$1"

  echo "Restarting ${target}..."
  echo ""
  stop_service "$target"
  echo ""

  if [ "$target" = "outline" ] || [ "$target" = "all" ]; then
    start_outline
    echo ""
  fi

  if [ "$target" = "plane" ] || [ "$target" = "all" ]; then
    start_plane
    echo ""
  fi
}

# ── Logs Commands ─────────────────────────────────────────────────────

# show_logs <target>
# Tails live logs from the given target's containers.
# Press Ctrl+C to stop following. Shows the last 50 lines initially,
# then follows new output in real time.
show_logs() {
  local target="$1"

  if [ "$target" = "all" ]; then
    # Show logs from both services interleaved (run Outline in background)
    echo "=== Tailing logs from all services (Ctrl+C to stop) ==="
    echo ""
    docker compose -f "$OUTLINE_DIR/docker-compose.yml" logs --tail 50 -f 2>/dev/null &
    local outline_pid=$!
    docker compose -f "$PLANE_DIR/docker-compose.yml" logs --tail 50 -f 2>/dev/null
    # When Ctrl+C kills the foreground process, also kill the background one
    kill "$outline_pid" 2>/dev/null || true
  elif [ "$target" = "outline" ]; then
    echo "=== Tailing Outline logs (Ctrl+C to stop) ==="
    echo ""
    docker compose -f "$OUTLINE_DIR/docker-compose.yml" logs --tail 50 -f
  elif [ "$target" = "plane" ]; then
    echo "=== Tailing Plane logs (Ctrl+C to stop) ==="
    echo ""
    docker compose -f "$PLANE_DIR/docker-compose.yml" logs --tail 50 -f
  fi
}

# ── Update Commands ───────────────────────────────────────────────────

# update_services
# Pulls the latest Docker images for all services and restarts them.
# This is how you upgrade Outline and Plane to newer versions.
# Data is preserved — only the application code changes.
update_services() {
  echo "=== Pulling latest images ==="
  echo ""

  echo "  Pulling Outline images..."
  docker compose -f "$OUTLINE_DIR/docker-compose.yml" pull
  echo ""

  echo "  Pulling Plane images..."
  docker compose -f "$PLANE_DIR/docker-compose.yml" pull
  echo ""

  echo "=== Restarting with new images ==="
  echo ""
  restart_service "all"
}

# ── Status Commands ───────────────────────────────────────────────────

# show_status
# Checks whether each service is responding to HTTP requests and shows
# the state of its Docker containers (running, exited, etc.).
show_status() {
  echo "=== Service Status ==="
  echo ""

  # Check Outline
  echo "--- Outline ($OUTLINE_URL) ---"
  if curl -sf -o /dev/null "$OUTLINE_URL" 2>/dev/null; then
    echo "  Status: RUNNING"
  else
    echo "  Status: NOT RUNNING"
  fi
  docker compose -f "$OUTLINE_DIR/docker-compose.yml" ps 2>/dev/null || true

  echo ""

  # Check Plane
  echo "--- Plane ($PLANE_URL) ---"
  if curl -sf -o /dev/null "$PLANE_URL" 2>/dev/null; then
    echo "  Status: RUNNING"
  else
    echo "  Status: NOT RUNNING"
  fi
  docker compose -f "$PLANE_DIR/docker-compose.yml" ps 2>/dev/null || true
}

# ── Preflight Checks ─────────────────────────────────────────────────
# Verify Docker is installed and the daemon is running before attempting
# to start any containers.

if ! command -v docker &>/dev/null; then
  echo "Error: Docker is not installed."
  echo ""
  echo "  Install Docker Desktop:"
  echo "    macOS:   brew install --cask docker"
  echo "    Windows: winget install Docker.DockerDesktop"
  echo "    Linux:   https://docs.docker.com/engine/install/"
  exit 1
fi

if ! docker info &>/dev/null 2>&1; then
  echo "Error: Docker daemon is not running."
  echo "  Start Docker Desktop and try again."
  exit 1
fi

# ── Main ──────────────────────────────────────────────────────────────
# Parse arguments and run the matching command.
# First arg = command, second arg = optional service target.

CMD="${1:-all}"
TARGET=$(resolve_target "${2:-}")

case "$CMD" in
  outline)
    start_outline
    ;;
  plane)
    start_plane
    ;;
  stop)
    echo "Stopping services..."
    echo ""
    stop_service "$TARGET"
    echo ""
    echo "Stopped. Data is preserved in Docker volumes."
    ;;
  restart)
    restart_service "$TARGET"
    ;;
  logs)
    show_logs "$TARGET"
    ;;
  update)
    update_services
    ;;
  status)
    show_status
    ;;
  all)
    start_outline
    echo ""
    start_plane
    echo ""
    echo "=== All services started ==="
    echo "  Outline:  $OUTLINE_URL"
    echo "  Plane:    $PLANE_URL"
    ;;
  *)
    echo "Usage: $0 <command> [service]"
    echo ""
    echo "Commands:"
    echo "  all                  Start all services and open in browser (default)"
    echo "  outline              Start only Outline (knowledge base)"
    echo "  plane                Start only Plane (project management)"
    echo "  stop [service]       Stop services (all, outline, or plane)"
    echo "  restart [service]    Restart services (all, outline, or plane)"
    echo "  logs [service]       Tail live logs (all, outline, or plane)"
    echo "  update               Pull latest images and restart all services"
    echo "  status               Show which services are running"
    echo ""
    echo "Examples:"
    echo "  $0                   # Start everything"
    echo "  $0 stop outline      # Stop just Outline"
    echo "  $0 restart plane     # Restart just Plane"
    echo "  $0 logs              # Tail all logs"
    exit 1
    ;;
esac
