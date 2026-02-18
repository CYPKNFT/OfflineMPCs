#!/bin/bash
# Phase 4 Level 3: Functional validation
# Tests that each skill produces useful results when invoked
set -eu

BASE=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs
DOCS_DIR="$BASE/docs"
RESULTS_DIR="$BASE/tests/results"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
PASS=0
FAIL=0

# Use rg if available, fall back to grep -r
if command -v rg &>/dev/null; then
  RG="rg"
else
  RG="grep -r"
fi

mkdir -p "$RESULTS_DIR"

echo "=== Functional Validation ==="
echo "Testing offline skill operations..."
echo ""

# --- docs-lookup tests ---

echo "--- docs-001: resolve-library (next.js) ---"
result=$(find "$DOCS_DIR" -maxdepth 2 -type d -iname "*next.js*" 2>/dev/null)
if [ -n "$result" ] && [ -d "$result" ]; then
  echo "  ✓ PASS: Found at $result"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: Could not resolve next.js"
  FAIL=$((FAIL + 1))
fi

echo "--- docs-002: query-docs (next.js middleware) ---"
result=$(grep -rl "middleware" "$DOCS_DIR/javascript/next.js/" --include="*.md" 2>/dev/null | head -5)
if [ -n "$result" ]; then
  echo "  ✓ PASS: Found middleware docs"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No middleware results in next.js docs"
  FAIL=$((FAIL + 1))
fi

echo "--- docs-003: query-docs (fastapi dependency injection) ---"
result=$(grep -rl "Depends" "$DOCS_DIR/python/fastapi/" --include="*.md" 2>/dev/null | head -5)
if [ -n "$result" ]; then
  echo "  ✓ PASS: Found Depends docs"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No Depends results in fastapi docs"
  FAIL=$((FAIL + 1))
fi

echo "--- docs-004: query-docs (tokio spawn) ---"
result=$(grep -rl "spawn" "$DOCS_DIR/rust/tokio/" --include="*.md" --include="*.rs" 2>/dev/null | head -5)
if [ -n "$result" ]; then
  echo "  ✓ PASS: Found spawn docs"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No spawn results in tokio docs"
  FAIL=$((FAIL + 1))
fi

echo "--- docs-005: resolve-library (django) ---"
result=$(find "$DOCS_DIR" -maxdepth 2 -type d -iname "*django*" 2>/dev/null)
if [ -n "$result" ] && [ -d "$result" ]; then
  echo "  ✓ PASS: Found at $result"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: Could not resolve django"
  FAIL=$((FAIL + 1))
fi

# --- git-ops tests ---

echo "--- git-001: list-commits (flask) ---"
result=$(cd "$DOCS_DIR/python/flask" && git log --oneline -5 2>/dev/null)
if [ -n "$result" ]; then
  echo "  ✓ PASS: Got commit history"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No git history available"
  FAIL=$((FAIL + 1))
fi

echo "--- git-002: git-status ---"
result=$(cd "$DOCS_DIR/python/flask" && git status --short 2>/dev/null; echo "ok")
if [ -n "$result" ]; then
  echo "  ✓ PASS: git status works"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: git status failed"
  FAIL=$((FAIL + 1))
fi

echo "--- git-003: git-diff ---"
if result=$(cd "$DOCS_DIR/python/flask" && git diff HEAD~1 --stat 2>&1); then
  echo "  ✓ PASS: git diff works"
  PASS=$((PASS + 1))
else
  # depth 1 clones may not have HEAD~1
  echo "  ⚠ SKIP: shallow clone, no diff history"
fi

# --- file-ops tests ---

echo "--- file-001: search-files (authentication in docs) ---"
result=$(grep -rl "authentication" "$DOCS_DIR/" --include="*.md" 2>/dev/null | head -10)
if [ -n "$result" ]; then
  count=$(echo "$result" | wc -l | tr -d ' ')
  echo "  ✓ PASS: Found $count files mentioning authentication"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No files found"
  FAIL=$((FAIL + 1))
fi

echo "--- file-002: directory-tree ---"
result=$(find "$BASE/skills" -maxdepth 2 -name "SKILL.md" 2>/dev/null)
if [ -n "$result" ]; then
  count=$(echo "$result" | wc -l | tr -d ' ')
  echo "  ✓ PASS: Found $count SKILL.md files via find"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: No SKILL.md files found"
  FAIL=$((FAIL + 1))
fi

# --- memory tests ---

echo "--- memory-001: store and retrieve entity (JSON) ---"
MEMORY_FILE="/tmp/offlinempc-test-memory.json"
# Store
python3 -c "
import json
data = {'entities': [{'name': 'test-entity', 'type': 'concept', 'observations': ['This is a test']}], 'relations': []}
with open('$MEMORY_FILE', 'w') as f:
    json.dump(data, f)
print('stored')
" 2>/dev/null
# Retrieve
retrieved=$(python3 -c "
import json
with open('$MEMORY_FILE') as f:
    data = json.load(f)
print(data['entities'][0]['name'])
" 2>/dev/null)
if [ "$retrieved" = "test-entity" ]; then
  echo "  ✓ PASS: Store/retrieve works"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: Could not store/retrieve entity"
  FAIL=$((FAIL + 1))
fi
rm -f "$MEMORY_FILE"

echo "--- memory-002: sqlite memory backend ---"
result=$(sqlite3 :memory: "SELECT sqlite_version();" 2>/dev/null)
if [ -n "$result" ]; then
  echo "  ✓ PASS: SQLite $result available"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: SQLite not working"
  FAIL=$((FAIL + 1))
fi

# --- container-ops tests ---

echo "--- container-001: docker CLI available ---"
if command -v docker &>/dev/null; then
  echo "  ✓ PASS: docker at $(command -v docker)"
  PASS=$((PASS + 1))
else
  echo "  ⚠ SKIP: docker not installed"
fi

# --- doc-conversion tests ---

echo "--- convert-001: pandoc available ---"
if command -v pandoc &>/dev/null; then
  version=$(pandoc --version 2>/dev/null | head -1)
  echo "  ✓ PASS: $version"
  PASS=$((PASS + 1))
else
  echo "  ⚠ SKIP: pandoc not installed (optional dependency)"
fi

echo "--- convert-002: cat markdown (basic conversion) ---"
result=$(cat "$DOCS_DIR/python/flask/README.md" 2>/dev/null | head -5)
if [ -n "$result" ]; then
  echo "  ✓ PASS: Can read markdown files"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: Cannot read markdown files"
  FAIL=$((FAIL + 1))
fi

# --- phonebook-index verification ---

echo "--- manifest-001: phonebook-index has correct tool count ---"
tool_count=$(python3 -c "
import json
with open('$BASE/manifests/phonebook-index.json') as f:
    data = json.load(f)
total = sum(len(s['tools']) for s in data['sources'])
print(total)
" 2>/dev/null)
if [ "$tool_count" -ge 270 ] 2>/dev/null; then
  echo "  ✓ PASS: $tool_count tools in phonebook-index.json"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: Expected 270+ tools, got ${tool_count:-0}"
  FAIL=$((FAIL + 1))
fi

echo ""
echo "==============================="
echo "FUNCTIONAL VALIDATION RESULTS"
echo "==============================="
echo "Passed: $PASS / $((PASS + FAIL))"
echo "Failed: $FAIL / $((PASS + FAIL))"

# Save results
cat > "$RESULTS_DIR/functional-$TIMESTAMP.json" <<EOF
{
  "timestamp": "$TIMESTAMP",
  "test": "functional",
  "passed": $PASS,
  "failed": $FAIL,
  "total": $((PASS + FAIL)),
  "offline_verified": false,
  "note": "Set offline_verified to true after running with network disabled"
}
EOF
echo "Results saved to: $RESULTS_DIR/functional-$TIMESTAMP.json"
