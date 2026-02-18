#!/bin/bash
# Phase 4 Level 1: Structural validation of all SKILL.md files
# Verifies correct format, required sections, and no cloud API references
set -euo pipefail

BASE=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs
SKILLS_DIR="$BASE/skills"
RESULTS_DIR="$BASE/tests/results"
TIMESTAMP=$(date +%Y%m%d-%H%M%S)
PASS=0
FAIL=0
RESULTS=""

mkdir -p "$RESULTS_DIR"

for skill_dir in "$SKILLS_DIR"/*/; do
  skill_name=$(basename "$skill_dir")
  skill_file="$skill_dir/SKILL.md"

  echo "=== Testing structure: $skill_name ==="
  errors=""

  # 1. SKILL.md exists
  if [ ! -f "$skill_file" ]; then
    errors+="  ✗ SKILL.md missing\n"
  else
    content=$(cat "$skill_file")

    # 2. Has frontmatter (starts with ---)
    if ! echo "$content" | head -1 | grep -q "^---$"; then
      errors+="  ✗ Missing frontmatter (must start with ---)\n"
    fi

    # 3. Has name field
    if ! echo "$content" | grep -q "^name:"; then
      errors+="  ✗ Missing 'name:' in frontmatter\n"
    fi

    # 4. Has description field
    if ! echo "$content" | grep -q "^description:"; then
      errors+="  ✗ Missing 'description:' in frontmatter\n"
    fi

    # 5. Has offline field
    if ! echo "$content" | grep -q "^offline:"; then
      errors+="  ✗ Missing 'offline:' in frontmatter\n"
    fi

    # 6. Has Dependencies section
    if ! echo "$content" | grep -q "^## Dependencies"; then
      errors+="  ✗ Missing '## Dependencies' section\n"
    fi

    # 7. Has Operations section
    if ! echo "$content" | grep -q "^## Operations"; then
      errors+="  ✗ Missing '## Operations' section\n"
    fi

    # 8. Has at least one operation (### headers)
    if ! echo "$content" | grep -q "^### "; then
      errors+="  ✗ No operations defined (need ### headers)\n"
    fi

    # 9. Has Workflow Examples
    if ! echo "$content" | grep -q "^## Workflow Examples"; then
      errors+="  ✗ Missing '## Workflow Examples' section\n"
    fi

    # 10. Has Troubleshooting or Update section
    if ! echo "$content" | grep -q "^## Troubleshooting\|^## Update"; then
      errors+="  ✗ Missing '## Troubleshooting' or '## Update' section\n"
    fi

    # 11. No cloud API URLs in operation commands (the whole point)
    cloud_refs=$(echo "$content" | grep -n "api\.github\.com\|api\.notion\.com\|api\.slack\.com\|api\.firecrawl\|context7\.com\|api\.exa\.ai\|api\.brave\.com\|supabase\.co" || true)
    if [ -n "$cloud_refs" ]; then
      errors+="  ✗ CRITICAL: Contains cloud API references:\n$cloud_refs\n"
    fi
  fi

  if [ -z "$errors" ]; then
    echo "  ✓ All structural checks passed"
    PASS=$((PASS + 1))
  else
    echo -e "$errors"
    FAIL=$((FAIL + 1))
  fi

  RESULTS+="$skill_name: $([ -z "$errors" ] && echo 'PASS' || echo 'FAIL')\n"
done

echo ""
echo "==============================="
echo "STRUCTURAL VALIDATION RESULTS"
echo "==============================="
echo -e "$RESULTS"
echo "Passed: $PASS / $((PASS + FAIL))"
echo "Failed: $FAIL / $((PASS + FAIL))"

# Save results
cat > "$RESULTS_DIR/structural-$TIMESTAMP.json" <<EOF
{
  "timestamp": "$TIMESTAMP",
  "test": "structural",
  "passed": $PASS,
  "failed": $FAIL,
  "total": $((PASS + FAIL))
}
EOF
echo "Results saved to: $RESULTS_DIR/structural-$TIMESTAMP.json"
