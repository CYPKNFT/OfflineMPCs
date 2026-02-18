#!/bin/bash
# Phase 4 Level 2: Dependency validation
# Verifies all CLI tools and doc repos referenced by skills exist
set -euo pipefail

BASE=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs
DOCS_DIR="$BASE/docs"
RESULTS_DIR="$BASE/tests/results"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
PASS=0
FAIL=0

mkdir -p "$RESULTS_DIR"

echo "=== CLI Tool Validation ==="

# Core tools needed by skills
for tool in git rg find cat grep sed awk sqlite3; do
  if command -v "$tool" &>/dev/null; then
    echo "  ✓ $tool: $(command -v "$tool")"
    PASS=$((PASS + 1))
  else
    echo "  ✗ $tool: NOT FOUND"
    FAIL=$((FAIL + 1))
  fi
done

# Optional tools (note if missing but don't fail)
echo ""
echo "=== Optional Tool Validation ==="
for tool in pandoc docker podman psql docling yt-dlp; do
  if command -v "$tool" &>/dev/null; then
    echo "  ✓ $tool: $(command -v "$tool")"
    PASS=$((PASS + 1))
  else
    echo "  ⚠ $tool: NOT INSTALLED (optional)"
  fi
done

echo ""
echo "=== Documentation Repos Validation ==="

# All 50 expected doc repos
expected_repos=(
  "python/cpython"
  "python/flask"
  "python/django"
  "python/fastapi"
  "python/pydantic"
  "python/requests"
  "python/sqlalchemy"
  "python/pytest"
  "python/pandas"
  "python/numpy"
  "python/pytorch"
  "python/transformers"
  "python/langchain"
  "python/llama_index"
  "javascript/node"
  "javascript/next.js"
  "javascript/react"
  "javascript/vue"
  "javascript/svelte"
  "javascript/express"
  "javascript/hono"
  "javascript/zod"
  "javascript/tailwindcss"
  "javascript/prisma"
  "javascript/drizzle-orm"
  "javascript/trpc"
  "javascript/shadcn-ui"
  "rust/rust"
  "rust/rust-book"
  "rust/tokio"
  "rust/serde"
  "rust/axum"
  "rust/clap"
  "go/go"
  "go/gin"
  "go/fiber"
  "go/gorm"
  "ai-ml/anthropic-sdk-python"
  "ai-ml/openai-python"
  "ai-ml/diffusers"
  "ai-ml/vllm"
  "ai-ml/llama.cpp"
  "ai-ml/ollama"
  "ai-ml/docling"
  "ai-ml/chromadb"
  "ai-ml/qdrant"
  "infra/docker-docs"
  "infra/kubernetes-website"
  "infra/terraform"
  "infra/nginx"
)

for repo in "${expected_repos[@]}"; do
  repo_path="$DOCS_DIR/$repo"
  if [ -d "$repo_path/.git" ]; then
    echo "  ✓ $repo: exists"
    PASS=$((PASS + 1))
  else
    echo "  ✗ $repo: MISSING or not a git repo"
    FAIL=$((FAIL + 1))
  fi
done

echo ""
echo "=== MCP Phone Books Validation ==="

expected_mcps=(
  "official-servers"
  "github-mcp"
  "playwright-mcp"
  "notion-mcp"
  "atlassian-mcp"
  "markdownify-mcp"
  "docker-mcp"
  "context7-mcp"
  "exa-mcp"
  "firecrawl-mcp"
  "supabase-mcp"
)

for mcp in "${expected_mcps[@]}"; do
  mcp_path="$BASE/mcp-phonebooks/$mcp"
  if [ -d "$mcp_path/.git" ]; then
    echo "  ✓ $mcp: exists"
    PASS=$((PASS + 1))
  else
    echo "  ✗ $mcp: MISSING"
    FAIL=$((FAIL + 1))
  fi
done

echo ""
echo "=== Manifests Validation ==="

for manifest in phonebook-index.json clone-manifest.json; do
  mpath="$BASE/manifests/$manifest"
  if [ -f "$mpath" ]; then
    # Validate JSON
    if python3 -c "import json; json.load(open('$mpath'))" 2>/dev/null; then
      echo "  ✓ $manifest: valid JSON"
      PASS=$((PASS + 1))
    else
      echo "  ✗ $manifest: INVALID JSON"
      FAIL=$((FAIL + 1))
    fi
  else
    echo "  ✗ $manifest: MISSING"
    FAIL=$((FAIL + 1))
  fi
done

echo ""
echo "==============================="
echo "DEPENDENCY VALIDATION RESULTS"
echo "==============================="
echo "Passed: $PASS / $((PASS + FAIL))"
echo "Failed: $FAIL / $((PASS + FAIL))"

# Save results
cat > "$RESULTS_DIR/dependencies-$TIMESTAMP.json" <<EOF
{
  "timestamp": "$TIMESTAMP",
  "test": "dependencies",
  "passed": $PASS,
  "failed": $FAIL,
  "total": $((PASS + FAIL))
}
EOF
echo "Results saved to: $RESULTS_DIR/dependencies-$TIMESTAMP.json"
