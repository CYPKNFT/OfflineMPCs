#!/bin/bash
set -e
B=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs

# Skills
for s in git-ops database file-ops browser docs-lookup project-management messaging doc-conversion search memory container-ops; do
  mkdir -p "$B/skills/$s"
done

# Local software
mkdir -p "$B/local-software"

# Docs
for lang in python javascript rust go ai-ml infra; do
  mkdir -p "$B/docs/$lang"
done

# Tests
mkdir -p "$B/tests/results"
mkdir -p "$B/tests/cases"

# Manifests
mkdir -p "$B/manifests"

echo "Phase 0 complete. Directory structure:"
find "$B" -type d | sort
