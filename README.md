# Self-Hosted MCP Stack

> **For AI agents resuming work:** Read this file top-to-bottom. The STATE section tells you what exists on disk. The NEXT section tells you exactly what to do. The REFERENCE sections below have the details you need.

## What This Is

A self-hosted development environment replacing cloud MCP servers with local tools and OSS you control. No vendor lock-in, no rate limits, no dependency on someone else's uptime.

```
Cloud MCP Server  →  Extract tool definitions  →  Generate SKILL.md
                     ("phone book")                (points to self-hosted tools)
```

**Base path:** `/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/`
**GitHub account:** CYPKNFT (all repos forked here before cloning)
**Original plan:** `JARVIS/Plans/Context7Offline.md`

---

## STATE — What Exists Right Now

### Done
| What | Status | Proof |
|---|---|---|
| Directory structure | DONE | `find OfflineMPCs/ -type d -maxdepth 1` |
| 11 MCP phone book repos cloned | DONE | `ls mcp-phonebooks/` → 11 dirs |
| 273 tool definitions extracted | DONE | `manifests/phonebook-index.json` (673 lines, valid JSON) |
| 50 documentation repos cloned | DONE | `manifests/clone-manifest.json` (50 entries, ~5.4 GB) |
| Clone manifest generated | DONE | `manifests/clone-manifest.json` |
| 11 SKILL.md files (all skills) | DONE | `ls skills/*/SKILL.md` → 11 files (151 operations total) |
| Test suite (3 levels) | DONE | `tests/test-structure.sh`, `test-dependencies.sh`, `test-functional.sh` |
| Structural tests passing | DONE | 11/11 skills pass |
| Skill registry | DONE | `manifests/skill-registry.json` (11 ready, 0 pending) |

### Skills Status (all 11 complete)
| Skill | Operations | Offline | Status |
|---|---|---|---|
| `docs-lookup` | 4 | yes | READY — replaces Context7 |
| `file-ops` | 14 | yes | READY |
| `git-ops` | 12 | yes | READY |
| `memory` | 9 | yes | READY |
| `container-ops` | 14 | yes | READY |
| `doc-conversion` | 10 | yes | READY |
| `browser` | 26 | no (live MCP) | READY |
| `search` | 19 | yes (local) / network (web) | READY — replaces Exa + Firecrawl |
| `database` | 15 | yes | READY — replaces Supabase |
| `project-management` | 16 | yes | READY — replaces Jira/Notion |
| `messaging` | 12 | yes | READY — agent coordination |

### Not Done
| What | Status | Notes |
|---|---|---|
| Nothing blocking | — | All phases complete. Vector index may still be building on first run. |

### Recently Completed
| What | Status | Notes |
|---|---|---|
| CLI tool installs (Phase A) | DONE | pandoc 3.9, duckdb 1.4.4, chromadb 1.5.0, Python venv at `.venv/` |
| CLI wrapper scripts (Phase B) | DONE | 5 tools in `tools/`: index-docs, search, db, pm, msg |
| FTS5 index built | DONE | 163,973 chunks from 28,363 files across 50 libraries (16s) |
| ChromaDB vector index | REBUILDING | 163,973 chunks with all-MiniLM-L6-v2 (run `./tools/index-docs build --vec`) |
| Outline Docker Compose (Phase C) | DONE | `local-software/outline/` → http://localhost:3000 |
| Plane Docker Compose (Phase C) | DONE | `local-software/plane/` → http://localhost:8080 |

---

## QUICK START — Getting Running

Everything is built. Here's how to use it.

### 1. Activate the Python environment
```bash
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs
source .venv/bin/activate
```

### 2. Search documentation (local)
```bash
# Keyword search (fast, exact matches)
./tools/index-docs search "middleware authentication" --fts

# Semantic search (meaning-based, uses vector embeddings)
./tools/index-docs search "how to handle auth in middleware" --vec

# Hybrid search (both combined — default)
./tools/index-docs search "server components" --lib next.js

# Web search (DuckDuckGo)
./tools/search web "python sqlite fts5 tutorial"
```

### 3. Query data
```bash
# Query CSV/JSON/Parquet directly (no import needed)
./tools/db query "SELECT * FROM 'data.csv' LIMIT 10"

# Query SQLite databases
./tools/db query "SELECT * FROM issues" --db data/projects.db
./tools/db describe data/projects.db
```

### 4. Project management
```bash
./tools/pm project list
./tools/pm issue create OfflineMPCs "Add new docs repo" --priority high
./tools/pm issue list --status open
./tools/pm stats
```

### 5. Agent messaging
```bash
./tools/msg send general "Build phase complete"
./tools/msg read general
./tools/msg search "authentication"
```

### 6. Optional web UIs (Docker)
```bash
cd local-software
./start.sh                    # Start everything + open browser
./start.sh outline            # Start only Outline (http://localhost:3000)
./start.sh plane              # Start only Plane (http://localhost:8080)
./start.sh stop               # Stop all services
./start.sh logs               # Tail logs
./start.sh status             # Check what's running
```

### Rebuilding indexes (after adding new docs)
```bash
source .venv/bin/activate
./tools/index-docs build --fts            # Rebuild keyword index (~16s)
./tools/index-docs build --vec --force    # Rebuild vector index (slow, one-time)
./tools/index-docs stats                  # Check index stats
./tools/index-docs libs                   # List indexed libraries
```

---

## REFERENCE — Key Decisions Already Made

1. **Self-hosted, not strictly offline** — services can run on local network, not just localhost
2. **Fork everything to CYPKNFT** before cloning (GitHubVault convention)
3. **`--depth 1` for doc repos** (reference only), full clone for software repos
4. **Playwright MCP stays live** — browser state needs a running process, skill only documents patterns
5. **SKILL.md format** defined in `JARVIS/Plans/Context7Offline.md` Phase 3 section
6. **phonebook-index.json** is the source of truth for all tool definitions
7. **CLI-first architecture** — every skill backed by CLI tools, not Docker services
8. **No Gitea** — GitHub (CYPKNFT) stays as-is. `git` CLI + `gh` CLI already cover it
9. **Docker is optional** — only for web UIs (Outline, Plane) if you want visual interfaces
10. **SQLite as universal backend** — project management, messaging, indexing all use SQLite. One dependency, zero servers

---

## REFERENCE — Directory Map

```
OfflineMPCs/
├── mcp-phonebooks/          # 11 cloned MCP server repos (REFERENCE ONLY)
│   ├── official-servers/        # filesystem (14), git (12), memory (9), fetch (1)
│   ├── github-mcp/              # 82 tools
│   ├── playwright-mcp/          # 26 tools
│   ├── notion-mcp/              # 22 tools
│   ├── atlassian-mcp/           # 46 tools (Jira 34 + Confluence 12)
│   ├── markdownify-mcp/         # 10 tools
│   ├── docker-mcp/              # 0 tools (gateway only)
│   ├── context7-mcp/            #  2 tools
│   ├── exa-mcp/                 #  9 tools
│   ├── firecrawl-mcp/           #  8 tools
│   └── supabase-mcp/            # 32 tools
│
├── skills/                  # SKILL.md files (ALL 11 READY)
│   ├── docs-lookup/SKILL.md     # ✓ Context7 → rg over local docs (4 ops)
│   ├── file-ops/SKILL.md        # ✓ Filesystem MCP → bash, find, rg (14 ops)
│   ├── git-ops/SKILL.md         # ✓ Git MCP → git CLI + gh CLI (12 ops)
│   ├── memory/SKILL.md          # ✓ Memory MCP → local JSON/SQLite (9 ops)
│   ├── container-ops/SKILL.md   # ✓ Docker MCP → docker CLI (14 ops)
│   ├── doc-conversion/SKILL.md  # ✓ Markdownify → Pandoc, Docling (10 ops)
│   ├── browser/SKILL.md         # ✓ Playwright → MCP stays live (26 ops)
│   ├── search/SKILL.md          # ✓ Exa/Firecrawl → ddgr + SQLite FTS5 (19 ops)
│   ├── database/SKILL.md        # ✓ Supabase → DuckDB + SQLite (15 ops)
│   ├── project-management/SKILL.md # ✓ Jira/Notion → SQLite CLI (16 ops)
│   └── messaging/SKILL.md       # ✓ Slack → SQLite messaging (12 ops)
│
├── docs/                    # 50 cloned library repos (~5.4 GB) — DATA IS HERE
│   ├── python/              # cpython, flask, django, fastapi, pydantic, requests,
│   │                        # sqlalchemy, pytest, pandas, numpy, pytorch,
│   │                        # transformers, langchain, llama_index
│   ├── javascript/          # node, next.js, react, vue, svelte, express, hono,
│   │                        # zod, tailwindcss, prisma, drizzle-orm, trpc, shadcn-ui
│   ├── rust/                # rust, rust-book, tokio, serde, axum, clap
│   ├── go/                  # go, gin, fiber, gorm
│   ├── ai-ml/               # anthropic-sdk, openai-sdk, diffusers, vllm,
│   │                        # llama.cpp, ollama, docling, chromadb, qdrant
│   └── infra/               # docker-docs, kubernetes, terraform, nginx
│
├── tools/                   # ✓ CLI wrapper scripts (ALL 5 BUILT)
│   ├── index-docs               # ✓ Python: hybrid FTS5 + ChromaDB vector search (430 lines)
│   ├── search                   # ✓ Python: unified local + web search (175 lines)
│   ├── db                       # ✓ Bash: DuckDB + SQLite query wrapper (205 lines)
│   ├── pm                       # ✓ Python: project management CRUD (310 lines)
│   └── msg                      # ✓ Python: agent messaging + channels (290 lines)
│
├── data/                    # ✓ SQLite databases (CREATED)
│   ├── docs-index.db            # ✓ FTS5 search index (163,973 chunks, 50 libraries)
│   ├── chromadb/                # ✓ Vector embeddings (all-MiniLM-L6-v2)
│   ├── projects.db              # ✓ Project management data
│   └── messages.db              # ✓ Agent messaging data (5 default channels)
│
├── .venv/                   # Python virtual environment (chromadb + deps)
│
├── local-software/             # Docker Compose configs (OPTIONAL web UIs)
│   ├── start.sh                    # ✓ Launcher script (macOS/Linux) — start, stop, status, logs
│   ├── start.ps1                   # ✓ Launcher script (Windows PowerShell)
│   ├── outline/                    # ✓ Knowledge base (Notion replacement)
│   │   ├── docker-compose.yml      #   3 containers: app + PostgreSQL + Valkey
│   │   └── docker.env              #   Environment config
│   └── plane/                      # ✓ Project boards (Jira replacement)
│       ├── docker-compose.yml      #   12 containers: full stack
│       └── plane.env               #   Environment config
│
├── manifests/
│   ├── phonebook-index.json     # 273 tool definitions from 11 MCPs
│   ├── clone-manifest.json      # 50 doc repos with hashes + sizes
│   └── skill-registry.json      # 11 ready skills + test results
│
└── tests/
    ├── test-structure.sh            # Level 1: structural validation
    ├── test-dependencies.sh         # Level 2: dependency validation
    ├── test-functional.sh           # Level 3: functional validation
    └── results/                     # JSON test results with timestamps
```

---

## REFERENCE — Tool Classifications (273 total)

| Classification | Count | Meaning |
|---|---|---|
| **LOCAL** | 67 | Works now — CLI tools, filesystem, git, browser automation |
| **SELF-HOSTABLE** | 19 | Cloud API with drop-in self-hosted replacement |
| **CLOUD-ONLY** | 187 | Proprietary API — replaced by self-hosted OSS platform |

### LOCAL (67 tools)

Already work with no setup. Used by: `file-ops`, `git-ops`, `memory`, `doc-conversion`, `browser` skills.

| Source | Tools | What |
|---|---|---|
| official-servers/filesystem | 14 | read, write, edit, move, search, list files |
| official-servers/git | 12 | status, diff, commit, add, log, branch, checkout |
| official-servers/memory | 9 | CRUD on local knowledge graph (entities, relations, observations) |
| markdownify-mcp | 7 | pdf/docx/xlsx/pptx/image/audio → markdown conversion |
| playwright-mcp | 25 | click, type, screenshot, evaluate JS, form fill, etc. |

### SELF-HOSTABLE → CLI (19 tools)

Cloud APIs replaced by local CLI tools. No servers needed.

| Source | Tools | Cloud → CLI |
|---|---|---|
| firecrawl-mcp | 8 | Firecrawl Cloud → `docling` (OCR) + `curl` + `pandoc` |
| supabase-mcp | 11 | Supabase Cloud → `duckdb` + `sqlite3` |

### CLOUD-ONLY → CLI Replacements (187 tools)

Instead of running self-hosted copies of cloud platforms, replace the API with lightweight CLI tools.

| Cloud MCP | Tools | CLI Replacement | Est. Coverage |
|---|---|---|---|
| github-mcp | 82 | **Not replaced** — use GitHub (CYPKNFT) + `gh` CLI + `git` CLI | N/A |
| atlassian-mcp (Jira) | 34 | **`tools/pm`** — SQLite-backed project management CLI | ~75% |
| atlassian-mcp (Confluence) | 12 | **`tools/pm`** + markdown files in `docs/` | ~70% |
| notion-mcp | 22 | **`tools/pm`** + markdown files | ~65% |
| supabase-mcp (cloud ops) | 13 | **`duckdb`** + **`sqlite3`** | ~70% |
| exa-mcp | 9 | **`tools/search`** — `ddgr` / `requests` + SQLite FTS5 | ~60% |
| markdownify-mcp (web) | 3 | **Playwright** + **Docling** | ~80% |
| context7-mcp | 2 | **docs-lookup skill** (rg over 50 local repos) | ~95% |
| official-servers/fetch | 1 | `curl` or Playwright | ~100% |
| playwright-mcp (navigate) | 1 | Stays as live MCP | 100% |

---

## REFERENCE — Install Guide

### Required CLI tools

```bash
brew install ripgrep pandoc duckdb
pip install docling chromadb
```

| Tool | Purpose | Used by |
|---|---|---|
| `rg` (ripgrep) | Fast text search | docs-lookup, file-ops, search |
| `pandoc` | Document conversion (pdf, docx, html → md) | doc-conversion |
| `duckdb` | Embedded SQL on CSV/JSON/Parquet — no server | database |
| `docling` | PDF/image OCR to markdown | doc-conversion |
| `chromadb` | Embedded vector database — no server | search (semantic) |

### CLI wrapper tools (built in `tools/`)

| Tool | What it does | Backend |
|---|---|---|
| `tools/search` | Web search + local full-text index | `ddgr` or Python `requests` + SQLite FTS5 |
| `tools/db` | SQL queries on any data format | `duckdb` + `sqlite3` |
| `tools/pm` | Create/update/query issues, sprints, labels | SQLite (`data/projects.db`) |
| `tools/msg` | Post/read messages between agents | SQLite (`data/messages.db`) |
| `tools/index-docs` | Build searchable FTS5 index over all 50 doc repos | SQLite (`data/docs-index.db`) |

### Optional Docker (web UIs only)

Only needed if you want visual interfaces for humans. The CLI tools work without these.

| Service | What for | Containers | Deploy |
|---|---|---|---|
| [Outline](https://github.com/outline/outline) | Knowledge base web UI (your own Notion) | 3 (app + pg + valkey) | `./start.sh outline` |
| [Plane](https://github.com/makeplane/plane) | Project board web UI (your own Jira) | 12 (full stack) | `./start.sh plane` |

---

## REFERENCE — docs-lookup (Context7 Replacement)

The highest-priority skill. READY — full SKILL.md at `skills/docs-lookup/SKILL.md`.

```bash
# Resolve a library
find docs/ -maxdepth 2 -type d -iname "*next.js*"

# Search its docs
rg -n -C 3 --type md "middleware" docs/javascript/next.js/docs/

# Browse its API
rg -n "^export (default |const |function |class )" docs/javascript/next.js/packages/ --type ts | head -50
```

50 libraries across 6 categories. No API key. No rate limit.

---

## Updating

```bash
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs

# Update doc repos
find docs/ -maxdepth 3 -name ".git" -type d | while read g; do
  r=$(dirname "$g"); echo "Updating $r..."; (cd "$r" && git pull --ff-only 2>/dev/null)
done

# Update MCP phone books
find mcp-phonebooks/ -maxdepth 2 -name ".git" -type d | while read g; do
  r=$(dirname "$g"); echo "Updating $r..."; (cd "$r" && git pull --ff-only 2>/dev/null)
done
```
