#!/bin/bash
# Phase 2B: Fork to CYPKNFT and clone all local software repos (full clone, no --depth 1)
set -e
B=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/local-software

fork_and_clone() {
  local upstream="$1"
  local dest="$2"

  if [ -d "$dest/.git" ]; then
    echo "SKIP: $dest already cloned"
    return
  fi

  repo_name=$(echo "$upstream" | cut -d'/' -f2)
  echo "--- Forking $upstream ---"
  gh repo fork "$upstream" --clone=false 2>&1 || echo "  (fork exists)"

  fork_name=$(gh api "repos/CYPKNFT/$repo_name" --jq '.name' 2>/dev/null || echo "$repo_name")

  echo "--- Cloning CYPKNFT/$fork_name -> $dest ---"
  git clone "git@github.com:CYPKNFT/$fork_name.git" "$dest" 2>&1
  echo "DONE: $dest"
  echo ""
}

fork_and_clone "go-gitea/gitea" "$B/gitea"
fork_and_clone "mattermost/mattermost" "$B/mattermost"
fork_and_clone "outline/outline" "$B/outline"
fork_and_clone "makeplane/plane" "$B/plane"
fork_and_clone "searxng/searxng" "$B/searxng"
fork_and_clone "meilisearch/meilisearch" "$B/meilisearch"
fork_and_clone "docling-project/docling" "$B/docling"
fork_and_clone "valkey-io/valkey" "$B/valkey"
fork_and_clone "qdrant/qdrant" "$B/qdrant"
fork_and_clone "chroma-core/chroma" "$B/chroma"
fork_and_clone "duckdb/duckdb" "$B/duckdb"
fork_and_clone "jgm/pandoc" "$B/pandoc"

echo ""
echo "========================================="
echo "Phase 2B complete. All software repos cloned."
echo "========================================="
ls -1 "$B"
