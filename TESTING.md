# OfflineMPCs Testing Guide

This document describes the test suite for the Offline MCP project, how to run each test, what they validate, and how to interpret the results.

---

## Quick Start

Run all three test suites in sequence:

```bash
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs

bash tests/test-structure.sh
bash tests/test-dependencies.sh
bash tests/test-functional.sh
```

Or run them all at once:

```bash
bash tests/test-structure.sh && bash tests/test-dependencies.sh && bash tests/test-functional.sh
```

---

## Test Suites

### 1. Structural Validation (`test-structure.sh`)

**Purpose:** Verifies that every skill directory under `skills/` contains a correctly-formatted `SKILL.md` file.

**What it checks (11 checks per skill):**

| # | Check | Description |
|---|-------|-------------|
| 1 | `SKILL.md` exists | Every skill directory must have a SKILL.md |
| 2 | Frontmatter present | File must start with `---` |
| 3 | `name:` field | Frontmatter contains the skill name |
| 4 | `description:` field | Frontmatter contains a description |
| 5 | `offline:` field | Frontmatter declares offline capability |
| 6 | `## Dependencies` section | Lists required tools/repos |
| 7 | `## Operations` section | Defines available operations |
| 8 | At least one `### ` operation | At least one concrete operation is defined |
| 9 | `## Workflow Examples` section | Shows example usage patterns |
| 10 | `## Troubleshooting` or `## Update` section | Maintenance guidance exists |
| 11 | **No cloud API references** | CRITICAL: Must not contain URLs like `api.github.com`, `api.notion.com`, `api.slack.com`, etc. |

**Current skills tested:** browser, container-ops, database, doc-conversion, docs-lookup, file-ops, git-ops, memory, messaging, project-management, search

**Pass criteria:** All 11 checks pass for each skill. Check #11 (no cloud API references) is considered critical since the entire point of the project is offline operation.

---

### 2. Dependency Validation (`test-dependencies.sh`)

**Purpose:** Confirms that all CLI tools, documentation repos, MCP phone books, and manifest files required by the skills are actually present on the system.

**What it checks:**

#### Core CLI Tools (required)
`git`, `rg` (ripgrep), `find`, `cat`, `grep`, `sed`, `awk`, `sqlite3`

> **Note:** `rg` (ripgrep) is currently the only known failure. Install with `brew install ripgrep` to resolve.

#### Optional CLI Tools (warnings only, not failures)
`pandoc`, `docker`, `podman`, `psql`, `docling`, `yt-dlp`

#### Documentation Repos (50 repos across 6 categories)
- **Python (14):** cpython, flask, django, fastapi, pydantic, requests, sqlalchemy, pytest, pandas, numpy, pytorch, transformers, langchain, llama_index
- **JavaScript (13):** node, next.js, react, vue, svelte, express, hono, zod, tailwindcss, prisma, drizzle-orm, trpc, shadcn-ui
- **Rust (6):** rust, rust-book, tokio, serde, axum, clap
- **Go (4):** go, gin, fiber, gorm
- **AI/ML (9):** anthropic-sdk-python, openai-python, diffusers, vllm, llama.cpp, ollama, docling, chromadb, qdrant
- **Infra (4):** docker-docs, kubernetes-website, terraform, nginx

Each repo is checked for the presence of a `.git` directory to confirm it was properly cloned.

#### MCP Phone Books (11 repos)
official-servers, github-mcp, playwright-mcp, notion-mcp, atlassian-mcp, markdownify-mcp, docker-mcp, context7-mcp, exa-mcp, firecrawl-mcp, supabase-mcp

#### Manifest Files
- `manifests/phonebook-index.json` -- must exist and be valid JSON
- `manifests/clone-manifest.json` -- must exist and be valid JSON

**Pass criteria:** All core tools found, all 50 doc repos cloned, all 11 MCP phone books present, both manifests valid.

---

### 3. Functional Validation (`test-functional.sh`)

**Purpose:** End-to-end tests that exercise actual skill operations to make sure they produce useful results (not just that files exist).

**Test cases:**

| ID | Category | Test | What it does |
|----|----------|------|-------------|
| docs-001 | docs-lookup | resolve-library (next.js) | Finds the next.js doc repo via `find` |
| docs-002 | docs-lookup | query-docs (next.js middleware) | Searches for "middleware" in next.js markdown files |
| docs-003 | docs-lookup | query-docs (fastapi dependency injection) | Searches for "Depends" in fastapi docs |
| docs-004 | docs-lookup | query-docs (tokio spawn) | Searches for "spawn" in tokio .md/.rs files |
| docs-005 | docs-lookup | resolve-library (django) | Finds the django doc repo |
| git-001 | git-ops | list-commits (flask) | Runs `git log --oneline -5` in the flask repo |
| git-002 | git-ops | git-status | Runs `git status --short` in the flask repo |
| git-003 | git-ops | git-diff | Runs `git diff HEAD~1` (may skip on shallow clones) |
| file-001 | file-ops | search-files | Searches for "authentication" across all docs |
| file-002 | file-ops | directory-tree | Finds all SKILL.md files via `find` |
| memory-001 | memory | store and retrieve entity | Writes/reads a JSON entity via Python |
| memory-002 | memory | sqlite backend | Verifies SQLite is functional |
| container-001 | container-ops | docker CLI | Checks docker is available |
| convert-001 | doc-conversion | pandoc available | Checks pandoc is available |
| convert-002 | doc-conversion | cat markdown | Reads a markdown file from the docs |
| manifest-001 | manifests | phonebook tool count | Verifies 270+ tools in phonebook-index.json |

**Skippable tests:** git-003 (shallow clones), container-001 (docker optional), convert-001 (pandoc optional). These show as warnings, not failures.

**Offline verification note:** The functional test result JSON includes an `offline_verified` field (default: `false`). After running the full test suite with your network adapter disabled, manually set this to `true` to confirm genuine offline capability.

---

## Test Results

Results are saved as JSON files in `tests/results/` with the naming pattern:

```
{test-type}-{YYYYMMDD}-{HHMMSS}.json
```

Example:
```json
{
  "timestamp": "20260217-084000",
  "test": "functional",
  "passed": 15,
  "failed": 0,
  "total": 15,
  "offline_verified": false,
  "note": "Set offline_verified to true after running with network disabled"
}
```

To view all previous results:
```bash
cat tests/results/*.json
```

---

## Known Issues

| Issue | Severity | Resolution |
|-------|----------|------------|
| `rg` (ripgrep) not found | Low | `brew install ripgrep` -- skills fall back to `grep -r` |
| git-003 skipped on shallow clones | Info | Expected behavior for `--depth 1` clones |
| `offline_verified` always false | Info | Must manually verify by running tests offline |

---

## Adding New Tests

### Structure tests
The structure test auto-discovers all directories under `skills/`. Adding a new skill with a properly formatted `SKILL.md` will automatically be picked up.

### Dependency tests
Edit `test-dependencies.sh` to add entries to the appropriate arrays:
- `expected_repos` for new doc repos
- `expected_mcps` for new MCP phone books
- Core/optional tool `for` loops for new CLI tools

### Functional tests
Add new test cases to `test-functional.sh` following the existing pattern:
```bash
echo "--- category-NNN: test-name ---"
result=$(... your test command ...)
if [ -n "$result" ]; then
  echo "  ✓ PASS: description"
  PASS=$((PASS + 1))
else
  echo "  ✗ FAIL: description"
  FAIL=$((FAIL + 1))
fi
```

### Test cases directory
The `tests/cases/` directory is available for storing dedicated test case data files (currently empty). Use it for complex test inputs that do not fit inline in the shell scripts.

---

## True Offline Verification

To fully validate the offline promise of this project:

1. Run the full test suite once with network access (baseline)
2. Disable your network adapter:
   - macOS: `networksetup -setairportpower en0 off` or toggle Wi-Fi off
3. Run all three tests again
4. If all tests pass, update the functional results JSON: set `"offline_verified": true`
5. Re-enable network: `networksetup -setairportpower en0 on`
