# ============================================================================
# setup-pc.ps1 — Set up OfflineMPCs on Windows PC with GPU (RTX 4090)
# ============================================================================
#
# Run this ONCE after copying the Workspace to your PC.
# It installs VS Code extensions, creates a Python venv, installs ChromaDB
# with GPU support, and builds the vector index using CUDA acceleration.
#
# Prerequisites:
#   - Python 3.10+ installed (python.exe in PATH)
#   - VS Code installed (code.exe in PATH)
#   - NVIDIA GPU drivers installed
#   - CUDA toolkit 11.8+ or 12.x installed
#
# Usage:
#   cd Workspace\GitHubVault\OfflineMPCs
#   .\setup-pc.ps1
#
# ============================================================================

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "=== OfflineMPCs PC Setup (GPU + VS Code) ===" -ForegroundColor Cyan
Write-Host ""

# ── Step 1: Install VS Code extensions ───────────────────────────────────
Write-Host "[1/5] Installing VS Code extensions..." -ForegroundColor Yellow

$extensions = @(
    # Core development
    "ms-python.python"                    # Python language support
    "ms-python.vscode-pylance"            # Python type checking + IntelliSense
    "ms-python.debugpy"                   # Python debugger

    # Claude Code
    "anthropic.claude-code"               # Claude Code extension

    # Database
    "alexcvzz.vscode-sqlite"             # SQLite viewer/query tool
    "cweijan.vscode-database-client2"    # Database client (DuckDB, SQLite, Postgres)

    # Docker (for Outline/Plane web UIs)
    "ms-azuretools.vscode-docker"        # Docker support

    # Git
    "eamodio.gitlens"                    # Git blame, history, annotations
    "mhutchie.git-graph"                # Visual git graph

    # Markdown
    "yzhang.markdown-all-in-one"         # Markdown editing + preview

    # General productivity
    "streetsidesoftware.code-spell-checker"  # Spell checking
    "esbenp.prettier-vscode"                 # Code formatter
)

foreach ($ext in $extensions) {
    Write-Host "  Installing $ext..." -ForegroundColor Gray -NoNewline
    $result = code --install-extension $ext --force 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host " done" -ForegroundColor Green
    } else {
        Write-Host " skipped (may already be installed)" -ForegroundColor DarkYellow
    }
}

Write-Host "  VS Code extensions installed" -ForegroundColor Green
Write-Host ""

# ── Step 2: Create Python virtual environment ────────────────────────────
Write-Host "[2/5] Creating Python virtual environment..." -ForegroundColor Yellow

if (Test-Path ".venv") {
    Write-Host "  .venv already exists, skipping" -ForegroundColor Gray
} else {
    python -m venv .venv
    Write-Host "  Created .venv/" -ForegroundColor Green
}

# Activate venv
& .\.venv\Scripts\Activate.ps1

# ── Step 3: Install dependencies with GPU support ────────────────────────
Write-Host "[3/5] Installing ChromaDB + GPU dependencies..." -ForegroundColor Yellow

pip install --upgrade pip
pip install chromadb onnxruntime-gpu

Write-Host "  Installed ChromaDB + onnxruntime-gpu" -ForegroundColor Green
Write-Host ""

# ── Step 4: Verify GPU is available ──────────────────────────────────────
Write-Host "[4/5] Verifying GPU setup..." -ForegroundColor Yellow

python -c @"
import onnxruntime as ort
providers = ort.get_available_providers()
print(f'  Available providers: {providers}')
if 'CUDAExecutionProvider' in providers:
    print('  GPU (CUDA) is available!')
else:
    print('  WARNING: CUDA not detected. Will fall back to CPU.')
    print('  Make sure CUDA toolkit is installed: https://developer.nvidia.com/cuda-downloads')
"@

Write-Host ""

# ── Step 5: Build the vector index ───────────────────────────────────────
Write-Host "[5/5] Building ChromaDB vector index (163k chunks)..." -ForegroundColor Yellow
Write-Host "  This should take ~5-10 minutes on a 4090" -ForegroundColor Gray
Write-Host ""

$startTime = Get-Date
python tools/index-docs build --vec --force
$elapsed = (Get-Date) - $startTime

Write-Host ""
Write-Host "=== Setup Complete! ===" -ForegroundColor Green
Write-Host ""
Write-Host "  VS Code extensions: installed" -ForegroundColor Green
Write-Host "  Python venv: .venv/" -ForegroundColor Green
Write-Host "  ChromaDB + GPU: installed" -ForegroundColor Green
Write-Host "  Vector index: built in $([math]::Round($elapsed.TotalMinutes, 1)) minutes" -ForegroundColor Green
Write-Host ""
Write-Host "  Next: Copy data/chromadb/ back to your Mac" -ForegroundColor Cyan
Write-Host "  Or just keep working here — everything is ready." -ForegroundColor Cyan
Write-Host ""
