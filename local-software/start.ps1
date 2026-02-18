# ==============================================================================
# start.ps1 — Launch self-hosted services and open them in the browser
# ==============================================================================
#
# PowerShell version of start.sh for native Windows usage.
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
#   - PowerShell 5.1+ (built into Windows 10/11)
#
# Usage:
#   .\start.ps1                    # Start all services and open in browser
#   .\start.ps1 outline            # Start only Outline (http://localhost:3000)
#   .\start.ps1 plane              # Start only Plane (http://localhost:8080)
#   .\start.ps1 stop               # Stop all running services
#   .\start.ps1 stop outline       # Stop only Outline
#   .\start.ps1 stop plane         # Stop only Plane
#   .\start.ps1 restart            # Restart all services
#   .\start.ps1 restart outline    # Restart only Outline
#   .\start.ps1 logs               # Tail logs from all services
#   .\start.ps1 logs outline       # Tail logs from Outline only
#   .\start.ps1 update             # Pull latest images and restart
#   .\start.ps1 status             # Check which services are running
#
# Note: If you get an execution policy error, run:
#   Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy RemoteSigned
#
# ==============================================================================

param(
    # The command to run. Defaults to "all" which starts everything.
    [Parameter(Position = 0)]
    [ValidateSet("all", "outline", "plane", "stop", "restart", "logs", "update", "status")]
    [string]$Command = "all",

    # Optional service target for stop/restart/logs (outline or plane).
    # When omitted, the command applies to all services.
    [Parameter(Position = 1)]
    [ValidateSet("all", "outline", "plane", "")]
    [string]$Service = "all"
)

# ── Configuration ─────────────────────────────────────────────────────

# Resolve the directory this script lives in (local-software\)
$Base = Split-Path -Parent $MyInvocation.MyCommand.Path

# Paths to each service's Docker Compose directory
$OutlineDir = Join-Path $Base "outline"
$PlaneDir   = Join-Path $Base "plane"

# URLs where each service will be accessible after starting
$OutlineUrl = "http://localhost:3000"
$PlaneUrl   = "http://localhost:8080"

# Maximum time (seconds) to wait for a service to respond before giving up
$Timeout = 120

# ── Helpers ───────────────────────────────────────────────────────────

function Open-Browser {
    <#
    .SYNOPSIS
        Opens a URL in the user's default browser.
    .DESCRIPTION
        Uses Start-Process to launch the default browser on Windows.
        This works on all Windows versions with PowerShell 5.1+.
    #>
    param([string]$Url)
    Start-Process $Url
}

function Wait-ForService {
    <#
    .SYNOPSIS
        Polls a URL until it responds or times out.
    .DESCRIPTION
        Sends HTTP GET requests every 2 seconds to the specified URL.
        Shows a progress indicator (dots) while waiting. Returns $true
        if the service responds within the timeout, $false otherwise.
    #>
    param(
        [string]$Url,
        [string]$Name,
        [string]$ComposeDir
    )

    Write-Host "  Waiting for $Name " -NoNewline
    $elapsed = 0

    while ($elapsed -lt $Timeout) {
        try {
            # Attempt an HTTP request — any successful response means the service is up
            $response = Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop
            if ($response.StatusCode -ge 200 -and $response.StatusCode -lt 400) {
                Write-Host " ready! (${elapsed}s)"
                return $true
            }
        }
        catch {
            # Service not responding yet — keep waiting
        }

        Write-Host "." -NoNewline
        Start-Sleep -Seconds 2
        $elapsed += 2
    }

    Write-Host " timed out after ${Timeout}s"
    Write-Host "  Check logs: .\start.ps1 logs $(Split-Path -Leaf $ComposeDir)"
    return $false
}

# ── Start Functions ───────────────────────────────────────────────────

function Start-Outline {
    <#
    .SYNOPSIS
        Starts the Outline knowledge base (Notion replacement).
    .DESCRIPTION
        Runs docker compose up -d for the Outline stack:
        - Outline app (web UI + API)
        - PostgreSQL 16 (database)
        - Valkey 8 (Redis-compatible cache)
        Then waits for http://localhost:3000 to respond and opens the browser.
    #>
    Write-Host "Starting Outline (knowledge base)..."
    docker compose -f "$OutlineDir\docker-compose.yml" up -d
    Write-Host ""
    if (Wait-ForService -Url $OutlineUrl -Name "Outline" -ComposeDir $OutlineDir) {
        Open-Browser -Url $OutlineUrl
        Write-Host "  Outline is live at $OutlineUrl"
    }
}

function Start-Plane {
    <#
    .SYNOPSIS
        Starts the Plane project management platform (Jira replacement).
    .DESCRIPTION
        Runs docker compose up -d for the Plane stack:
        - Web, Space, Admin (frontend apps)
        - API, Worker, Beat-Worker, Live (backend services)
        - PostgreSQL 16 (database)
        - Valkey 8 (cache)
        - RabbitMQ 3.13 (message queue)
        - MinIO (S3-compatible file storage)
        - Nginx proxy (reverse proxy on port 8080)
        Then waits for http://localhost:8080 to respond and opens the browser.
    #>
    Write-Host "Starting Plane (project management)..."
    docker compose -f "$PlaneDir\docker-compose.yml" up -d
    Write-Host ""
    if (Wait-ForService -Url $PlaneUrl -Name "Plane" -ComposeDir $PlaneDir) {
        Open-Browser -Url $PlaneUrl
        Write-Host "  Plane is live at $PlaneUrl"
    }
}

# ── Stop Functions ────────────────────────────────────────────────────

function Stop-SingleService {
    <#
    .SYNOPSIS
        Stops containers for the given target (outline, plane, or all).
    .DESCRIPTION
        Runs docker compose down for the specified service(s).
        Data is preserved in Docker volumes — containers can be restarted
        without losing anything.
    #>
    param([string]$Target)

    if ($Target -eq "outline" -or $Target -eq "all") {
        Write-Host "  Stopping Outline..."
        docker compose -f "$OutlineDir\docker-compose.yml" down 2>$null
    }
    if ($Target -eq "plane" -or $Target -eq "all") {
        Write-Host "  Stopping Plane..."
        docker compose -f "$PlaneDir\docker-compose.yml" down 2>$null
    }
}

# ── Restart Functions ─────────────────────────────────────────────────

function Restart-Services {
    <#
    .SYNOPSIS
        Stops then starts the given target.
    .DESCRIPTION
        Useful after editing env files or docker-compose.yml.
        Waits for services to be healthy and opens the browser.
    #>
    param([string]$Target)

    Write-Host "Restarting ${Target}..."
    Write-Host ""
    Stop-SingleService -Target $Target
    Write-Host ""

    if ($Target -eq "outline" -or $Target -eq "all") {
        Start-Outline
        Write-Host ""
    }
    if ($Target -eq "plane" -or $Target -eq "all") {
        Start-Plane
        Write-Host ""
    }
}

# ── Logs Functions ────────────────────────────────────────────────────

function Show-Logs {
    <#
    .SYNOPSIS
        Tails live logs from the specified service(s).
    .DESCRIPTION
        Shows the last 50 lines then follows new output in real time.
        Press Ctrl+C to stop. When targeting "all", interleaves logs
        from both services using background jobs.
    #>
    param([string]$Target)

    if ($Target -eq "all") {
        Write-Host "=== Tailing logs from all services (Ctrl+C to stop) ==="
        Write-Host ""
        # Start Outline logs in a background job
        $outlineJob = Start-Job -ScriptBlock {
            param($dir)
            docker compose -f "$dir\docker-compose.yml" logs --tail 50 -f 2>&1
        } -ArgumentList $OutlineDir
        # Run Plane logs in foreground
        try {
            docker compose -f "$PlaneDir\docker-compose.yml" logs --tail 50 -f
        }
        finally {
            # Clean up the background job when Ctrl+C is pressed
            Stop-Job $outlineJob -ErrorAction SilentlyContinue
            Remove-Job $outlineJob -ErrorAction SilentlyContinue
        }
    }
    elseif ($Target -eq "outline") {
        Write-Host "=== Tailing Outline logs (Ctrl+C to stop) ==="
        Write-Host ""
        docker compose -f "$OutlineDir\docker-compose.yml" logs --tail 50 -f
    }
    elseif ($Target -eq "plane") {
        Write-Host "=== Tailing Plane logs (Ctrl+C to stop) ==="
        Write-Host ""
        docker compose -f "$PlaneDir\docker-compose.yml" logs --tail 50 -f
    }
}

# ── Update Functions ──────────────────────────────────────────────────

function Update-Services {
    <#
    .SYNOPSIS
        Pulls latest Docker images and restarts all services.
    .DESCRIPTION
        This is how you upgrade Outline and Plane to newer versions.
        Pulls the latest tagged images, then restarts everything.
        Data is preserved — only the application code changes.
    #>
    Write-Host "=== Pulling latest images ==="
    Write-Host ""

    Write-Host "  Pulling Outline images..."
    docker compose -f "$OutlineDir\docker-compose.yml" pull
    Write-Host ""

    Write-Host "  Pulling Plane images..."
    docker compose -f "$PlaneDir\docker-compose.yml" pull
    Write-Host ""

    Write-Host "=== Restarting with new images ==="
    Write-Host ""
    Restart-Services -Target "all"
}

# ── Status Functions ──────────────────────────────────────────────────

function Show-ServiceStatus {
    <#
    .SYNOPSIS
        Shows whether each service is responding and its container state.
    .DESCRIPTION
        Checks each service URL with an HTTP request and runs
        docker compose ps to show individual container status.
    #>
    Write-Host "=== Service Status ==="
    Write-Host ""

    # Check Outline
    Write-Host "--- Outline ($OutlineUrl) ---"
    try {
        Invoke-WebRequest -Uri $OutlineUrl -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop | Out-Null
        Write-Host "  Status: RUNNING"
    }
    catch {
        Write-Host "  Status: NOT RUNNING"
    }
    docker compose -f "$OutlineDir\docker-compose.yml" ps 2>$null

    Write-Host ""

    # Check Plane
    Write-Host "--- Plane ($PlaneUrl) ---"
    try {
        Invoke-WebRequest -Uri $PlaneUrl -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop | Out-Null
        Write-Host "  Status: RUNNING"
    }
    catch {
        Write-Host "  Status: NOT RUNNING"
    }
    docker compose -f "$PlaneDir\docker-compose.yml" ps 2>$null
}

# ── Preflight Checks ─────────────────────────────────────────────────
# Verify Docker is installed and the daemon is running before attempting
# to start any containers.

# Check if docker command exists
$dockerPath = Get-Command docker -ErrorAction SilentlyContinue
if (-not $dockerPath) {
    Write-Host "Error: Docker is not installed."
    Write-Host ""
    Write-Host "  Install Docker Desktop:"
    Write-Host "    winget install Docker.DockerDesktop"
    Write-Host ""
    Write-Host "  Or download from: https://www.docker.com/products/docker-desktop/"
    exit 1
}

# Check if Docker daemon is running
$dockerInfo = docker info 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "Error: Docker daemon is not running."
    Write-Host "  Start Docker Desktop and try again."
    exit 1
}

# ── Main ──────────────────────────────────────────────────────────────
# Run the matching command based on the parameters.

switch ($Command) {
    "outline" {
        Start-Outline
    }
    "plane" {
        Start-Plane
    }
    "stop" {
        Write-Host "Stopping services..."
        Write-Host ""
        Stop-SingleService -Target $Service
        Write-Host ""
        Write-Host "Stopped. Data is preserved in Docker volumes."
    }
    "restart" {
        Restart-Services -Target $Service
    }
    "logs" {
        Show-Logs -Target $Service
    }
    "update" {
        Update-Services
    }
    "status" {
        Show-ServiceStatus
    }
    "all" {
        Start-Outline
        Write-Host ""
        Start-Plane
        Write-Host ""
        Write-Host "=== All services started ==="
        Write-Host "  Outline:  $OutlineUrl"
        Write-Host "  Plane:    $PlaneUrl"
    }
}
