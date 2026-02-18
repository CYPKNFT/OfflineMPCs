#!/bin/bash
# Phase 2A: Fork to CYPKNFT and clone all documentation repos
set -e
B=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs

fork_and_clone() {
  local upstream="$1"
  local dest="$2"
  local depth="${3:---depth 1}"

  if [ -d "$dest/.git" ]; then
    echo "SKIP: $dest already cloned"
    return
  fi

  repo_name=$(echo "$upstream" | cut -d'/' -f2)
  echo "--- Forking $upstream ---"
  gh repo fork "$upstream" --clone=false 2>&1 || echo "  (fork exists)"

  # Get actual fork name (might differ from upstream)
  fork_name=$(gh api "repos/CYPKNFT/$repo_name" --jq '.name' 2>/dev/null || echo "$repo_name")

  echo "--- Cloning CYPKNFT/$fork_name -> $dest ---"
  git clone $depth "git@github.com:CYPKNFT/$fork_name.git" "$dest" 2>&1
  echo "DONE: $dest"
  echo ""
}

echo "========== PYTHON =========="
fork_and_clone "python/cpython" "$B/python/cpython"
fork_and_clone "pallets/flask" "$B/python/flask"
fork_and_clone "django/django" "$B/python/django"
fork_and_clone "fastapi/fastapi" "$B/python/fastapi"
fork_and_clone "pydantic/pydantic" "$B/python/pydantic"
fork_and_clone "psf/requests" "$B/python/requests"
fork_and_clone "sqlalchemy/sqlalchemy" "$B/python/sqlalchemy"
fork_and_clone "pytest-dev/pytest" "$B/python/pytest"
fork_and_clone "pandas-dev/pandas" "$B/python/pandas"
fork_and_clone "numpy/numpy" "$B/python/numpy"
fork_and_clone "pytorch/pytorch" "$B/python/pytorch"
fork_and_clone "huggingface/transformers" "$B/python/transformers"
fork_and_clone "langchain-ai/langchain" "$B/python/langchain"
fork_and_clone "run-llama/llama_index" "$B/python/llama_index"

echo "========== JAVASCRIPT =========="
fork_and_clone "nodejs/node" "$B/javascript/node"
fork_and_clone "vercel/next.js" "$B/javascript/next.js"
fork_and_clone "facebook/react" "$B/javascript/react"
fork_and_clone "vuejs/core" "$B/javascript/vue"
fork_and_clone "sveltejs/svelte" "$B/javascript/svelte"
fork_and_clone "expressjs/express" "$B/javascript/express"
fork_and_clone "honojs/hono" "$B/javascript/hono"
fork_and_clone "colinhacks/zod" "$B/javascript/zod"
fork_and_clone "tailwindlabs/tailwindcss" "$B/javascript/tailwindcss"
fork_and_clone "prisma/prisma" "$B/javascript/prisma"
fork_and_clone "drizzle-team/drizzle-orm" "$B/javascript/drizzle-orm"
fork_and_clone "trpc/trpc" "$B/javascript/trpc"
fork_and_clone "shadcn-ui/ui" "$B/javascript/shadcn-ui"

echo "========== RUST =========="
fork_and_clone "rust-lang/rust" "$B/rust/rust"
fork_and_clone "rust-lang/book" "$B/rust/rust-book"
fork_and_clone "tokio-rs/tokio" "$B/rust/tokio"
fork_and_clone "serde-rs/serde" "$B/rust/serde"
fork_and_clone "tokio-rs/axum" "$B/rust/axum"
fork_and_clone "clap-rs/clap" "$B/rust/clap"

echo "========== GO =========="
fork_and_clone "golang/go" "$B/go/go"
fork_and_clone "gin-gonic/gin" "$B/go/gin"
fork_and_clone "gofiber/fiber" "$B/go/fiber"
fork_and_clone "go-gorm/gorm" "$B/go/gorm"

echo "========== AI/ML =========="
fork_and_clone "anthropics/anthropic-sdk-python" "$B/ai-ml/anthropic-sdk-python"
fork_and_clone "openai/openai-python" "$B/ai-ml/openai-python"
fork_and_clone "huggingface/diffusers" "$B/ai-ml/diffusers"
fork_and_clone "vllm-project/vllm" "$B/ai-ml/vllm"
fork_and_clone "ggml-org/llama.cpp" "$B/ai-ml/llama.cpp"
fork_and_clone "ollama/ollama" "$B/ai-ml/ollama"
fork_and_clone "docling-project/docling" "$B/ai-ml/docling"
fork_and_clone "chroma-core/chroma" "$B/ai-ml/chromadb"
fork_and_clone "qdrant/qdrant" "$B/ai-ml/qdrant"

echo "========== INFRA =========="
fork_and_clone "docker/docs" "$B/infra/docker-docs"
fork_and_clone "kubernetes/website" "$B/infra/kubernetes-website"
fork_and_clone "hashicorp/terraform" "$B/infra/terraform"
fork_and_clone "nginx/nginx" "$B/infra/nginx"

echo ""
echo "========================================="
echo "Phase 2A complete. All docs repos cloned."
echo "========================================="
find "$B" -maxdepth 2 -name ".git" -type d | wc -l | xargs -I{} echo "Total repos: {}"
