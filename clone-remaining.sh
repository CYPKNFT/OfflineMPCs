#!/bin/bash
set -e
B=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/mcp-phonebooks

# Remaining repos: "upstream fork_repo_name local_folder"
# Fork first, then clone via SSH

# context7
echo "=== Forking upstash/context7 ==="
gh repo fork upstash/context7 --clone=false 2>&1 || echo "  (fork may already exist)"
FORK_NAME=$(gh api repos/CYPKNFT/context7 --jq '.name' 2>/dev/null || gh api repos/CYPKNFT --jq '.[].name' 2>/dev/null | grep -i context || echo "context7")
echo "=== Cloning context7 ==="
git clone git@github.com:CYPKNFT/context7.git "$B/context7-mcp" 2>&1
echo "DONE: context7-mcp"

# exa-mcp-server
echo "=== Forking exa-labs/exa-mcp-server ==="
gh repo fork exa-labs/exa-mcp-server --clone=false 2>&1 || echo "  (fork may already exist)"
EXA_NAME=$(gh api repos/CYPKNFT/exa-mcp-server --jq '.name' 2>/dev/null || echo "exa-mcp-server")
echo "=== Cloning exa-mcp ==="
git clone git@github.com:CYPKNFT/$EXA_NAME.git "$B/exa-mcp" 2>&1
echo "DONE: exa-mcp"

# firecrawl-mcp-server
echo "=== Forking firecrawl/firecrawl-mcp-server ==="
gh repo fork firecrawl/firecrawl-mcp-server --clone=false 2>&1 || echo "  (fork may already exist)"
FC_NAME=$(gh api repos/CYPKNFT/firecrawl-mcp-server --jq '.name' 2>/dev/null || echo "firecrawl-mcp-server")
echo "=== Cloning firecrawl-mcp ==="
git clone git@github.com:CYPKNFT/$FC_NAME.git "$B/firecrawl-mcp" 2>&1
echo "DONE: firecrawl-mcp"

# supabase-mcp
echo "=== Forking supabase-community/supabase-mcp ==="
gh repo fork supabase-community/supabase-mcp --clone=false 2>&1 || echo "  (fork may already exist)"
SB_NAME=$(gh api repos/CYPKNFT/supabase-mcp --jq '.name' 2>/dev/null || echo "supabase-mcp")
echo "=== Cloning supabase-mcp ==="
git clone git@github.com:CYPKNFT/$SB_NAME.git "$B/supabase-mcp" 2>&1
echo "DONE: supabase-mcp"

echo ""
echo "=== All MCP phone books ==="
ls -1 "$B"
