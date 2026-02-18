#!/bin/bash
set -e
B=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/mcp-phonebooks

# Each entry: "upstream_repo local_folder_name"
repos=(
  "modelcontextprotocol/servers official-servers"
  "github/github-mcp-server github-mcp"
  "microsoft/playwright-mcp playwright-mcp"
  "makenotion/notion-mcp-server notion-mcp"
  "sooperset/mcp-atlassian atlassian-mcp"
  "zcaceres/markdownify-mcp markdownify-mcp"
  "docker/docker-mcp docker-mcp"
  "upstash/context7 context7-mcp"
  "exa-labs/exa-mcp-server exa-mcp"
  "firecrawl/firecrawl-mcp-server firecrawl-mcp"
  "supabase-community/supabase-mcp supabase-mcp"
)

for entry in "${repos[@]}"; do
  upstream=$(echo "$entry" | awk '{print $1}')
  folder=$(echo "$entry" | awk '{print $2}')
  dest="$B/$folder"

  if [ -d "$dest/.git" ]; then
    echo "SKIP: $folder already cloned"
    continue
  fi

  echo ""
  echo "=== Forking $upstream to CYPKNFT ==="
  gh repo fork "$upstream" --clone=false 2>&1 || echo "  (fork may already exist)"

  # Get the fork name (repo part after /)
  repo_name=$(echo "$upstream" | cut -d'/' -f2)
  fork_url="https://github.com/CYPKNFT/$repo_name.git"

  echo "=== Cloning CYPKNFT/$repo_name -> $folder ==="
  git clone "$fork_url" "$dest" 2>&1

  echo "DONE: $folder"
done

echo ""
echo "=== All MCP phone books cloned ==="
ls -1 "$B"
