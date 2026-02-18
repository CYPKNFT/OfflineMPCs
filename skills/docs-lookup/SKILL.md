---
name: docs-lookup
description: >
  Offline library documentation lookup. Activates when the user asks "how do I use X",
  "what's the API for Y", "show me Z docs", "look up the docs for W", "context7",
  "library documentation", "what are the methods for", "code example for",
  "how to configure", "how to set up", "API reference for", or mentions any supported
  library/framework by name (React, Next.js, FastAPI, Django, Prisma, Tailwind, PyTorch,
  Tokio, Axum, Terraform, Docker, Kubernetes, Ollama, LangChain, etc.). Also activates
  for setup questions, code generation involving libraries, migration guides, framework
  configuration, and any request that would previously have used Context7 MCP.
converted_from: https://github.com/upstash/context7
local_dependencies: rg, find
offline: true
---

# Offline Documentation Lookup

## Overview

This skill replaces the cloud-based Context7 MCP server with fully offline documentation
lookups against 50 locally cloned library repositories. Instead of calling `resolve-library-id`
and `query-docs` over the network, all searches run locally using `rg` (ripgrep) and `find`
against the cloned repos stored at:

```
/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/
```

No network access is required. All documentation is available instantly from disk.

## Dependencies

| Tool | Purpose | Install |
|------|---------|---------|
| `rg` (ripgrep) | Fast regex search across doc files | `brew install ripgrep` |
| `find` | File/directory discovery | Pre-installed on macOS |

Both tools are expected to be available on `$PATH`.

## Local Data Sources

All repos are cloned under `$DOCS` where:

```
DOCS=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs
```

### Full Library Table (50 repos)

| # | Category | Library | Local Path |
|---|----------|---------|------------|
| 1 | python | cpython | `$DOCS/python/cpython` |
| 2 | python | django | `$DOCS/python/django` |
| 3 | python | fastapi | `$DOCS/python/fastapi` |
| 4 | python | flask | `$DOCS/python/flask` |
| 5 | python | langchain | `$DOCS/python/langchain` |
| 6 | python | llama_index | `$DOCS/python/llama_index` |
| 7 | python | numpy | `$DOCS/python/numpy` |
| 8 | python | pandas | `$DOCS/python/pandas` |
| 9 | python | pydantic | `$DOCS/python/pydantic` |
| 10 | python | pytest | `$DOCS/python/pytest` |
| 11 | python | pytorch | `$DOCS/python/pytorch` |
| 12 | python | requests | `$DOCS/python/requests` |
| 13 | python | sqlalchemy | `$DOCS/python/sqlalchemy` |
| 14 | python | transformers | `$DOCS/python/transformers` |
| 15 | javascript | drizzle-orm | `$DOCS/javascript/drizzle-orm` |
| 16 | javascript | express | `$DOCS/javascript/express` |
| 17 | javascript | hono | `$DOCS/javascript/hono` |
| 18 | javascript | next.js | `$DOCS/javascript/next.js` |
| 19 | javascript | node | `$DOCS/javascript/node` |
| 20 | javascript | prisma | `$DOCS/javascript/prisma` |
| 21 | javascript | react | `$DOCS/javascript/react` |
| 22 | javascript | shadcn-ui | `$DOCS/javascript/shadcn-ui` |
| 23 | javascript | svelte | `$DOCS/javascript/svelte` |
| 24 | javascript | tailwindcss | `$DOCS/javascript/tailwindcss` |
| 25 | javascript | trpc | `$DOCS/javascript/trpc` |
| 26 | javascript | vue | `$DOCS/javascript/vue` |
| 27 | javascript | zod | `$DOCS/javascript/zod` |
| 28 | rust | axum | `$DOCS/rust/axum` |
| 29 | rust | clap | `$DOCS/rust/clap` |
| 30 | rust | rust | `$DOCS/rust/rust` |
| 31 | rust | rust-book | `$DOCS/rust/rust-book` |
| 32 | rust | serde | `$DOCS/rust/serde` |
| 33 | rust | tokio | `$DOCS/rust/tokio` |
| 34 | go | fiber | `$DOCS/go/fiber` |
| 35 | go | gin | `$DOCS/go/gin` |
| 36 | go | go | `$DOCS/go/go` |
| 37 | go | gorm | `$DOCS/go/gorm` |
| 38 | ai-ml | anthropic-sdk-python | `$DOCS/ai-ml/anthropic-sdk-python` |
| 39 | ai-ml | chromadb | `$DOCS/ai-ml/chromadb` |
| 40 | ai-ml | diffusers | `$DOCS/ai-ml/diffusers` |
| 41 | ai-ml | docling | `$DOCS/ai-ml/docling` |
| 42 | ai-ml | llama.cpp | `$DOCS/ai-ml/llama.cpp` |
| 43 | ai-ml | ollama | `$DOCS/ai-ml/ollama` |
| 44 | ai-ml | openai-python | `$DOCS/ai-ml/openai-python` |
| 45 | ai-ml | qdrant | `$DOCS/ai-ml/qdrant` |
| 46 | ai-ml | vllm | `$DOCS/ai-ml/vllm` |
| 47 | infra | docker-docs | `$DOCS/infra/docker-docs` |
| 48 | infra | kubernetes-website | `$DOCS/infra/kubernetes-website` |
| 49 | infra | nginx | `$DOCS/infra/nginx` |
| 50 | infra | terraform | `$DOCS/infra/terraform` |

### Library Name Aliases

When the user says one of these names, map to the correct repo path:

| User Says | Repo Name | Path Segment |
|-----------|-----------|--------------|
| fastapi, fast api | fastapi | `python/fastapi` |
| next, nextjs, next.js | next.js | `javascript/next.js` |
| react, reactjs | react | `javascript/react` |
| vue, vuejs, vue.js | vue | `javascript/vue` |
| svelte, sveltekit | svelte | `javascript/svelte` |
| tailwind, tailwindcss | tailwindcss | `javascript/tailwindcss` |
| shadcn, shadcn/ui, shadcn-ui | shadcn-ui | `javascript/shadcn-ui` |
| drizzle, drizzle-orm | drizzle-orm | `javascript/drizzle-orm` |
| trpc, t3 rpc | trpc | `javascript/trpc` |
| torch, pytorch | pytorch | `python/pytorch` |
| tf, transformers, huggingface transformers | transformers | `python/transformers` |
| llama-index, llamaindex | llama_index | `python/llama_index` |
| openai sdk, openai python | openai-python | `ai-ml/openai-python` |
| anthropic sdk, anthropic python | anthropic-sdk-python | `ai-ml/anthropic-sdk-python` |
| llama cpp, llamacpp, llama.cpp | llama.cpp | `ai-ml/llama.cpp` |
| k8s, kubernetes | kubernetes-website | `infra/kubernetes-website` |
| docker | docker-docs | `infra/docker-docs` |
| hf diffusers, diffusers | diffusers | `ai-ml/diffusers` |
| chroma, chromadb | chromadb | `ai-ml/chromadb` |
| sql alchemy, sqlalchemy | sqlalchemy | `python/sqlalchemy` |
| rust book, the rust book | rust-book | `rust/rust-book` |

## Operations

### resolve_library

**Converted from:** `resolve-library-id` (Context7 MCP)

**Original behavior:** Sent library name to Context7 cloud API, returned a list of matching library IDs with documentation coverage stats. Required network access.

**Local equivalent:** Use `find` to locate the matching repo directory under `$DOCS`, optionally with fuzzy matching via `find -iname`.

**Parameters:**
- `libraryName` (string, required) -- The library or framework name from the user's query

**Returns:** The absolute path to the matched repo directory, or a list of candidate paths if ambiguous.

**Example:**

```bash
# Exact match — user asks about "fastapi"
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "fastapi"

# Fuzzy match — user asks about "next" (could be next.js or node)
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "*next*"

# List all available libraries
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -mindepth 2 -maxdepth 2 -type d | sort
```

If no match is found, inform the user which libraries are available.

---

### query_docs

**Converted from:** `query-docs` (Context7 MCP)

**Original behavior:** Sent a query string plus a Context7 library ID to the cloud API. The API performed semantic search over pre-indexed documentation and returned relevant documentation snippets and code examples.

**Local equivalent:** Use `rg` (ripgrep) to perform full-text regex search across the resolved repo directory. Filter to documentation-relevant file types and prioritize doc-heavy subdirectories.

**Parameters:**
- `libraryPath` (string, required) -- Absolute path to the library repo (output of `resolve_library`)
- `query` (string, required) -- The user's search query, converted to a regex pattern
- `fileTypes` (string, optional) -- Comma-separated glob patterns to restrict search (default: `*.md,*.mdx,*.rst,*.txt,*.py,*.js,*.ts,*.jsx,*.tsx,*.rs,*.go`)

**Returns:** Matching lines with surrounding context, file paths, and line numbers.

**Example:**

```bash
# Search for "middleware" in Next.js docs (markdown files first for docs)
rg -i -n --glob '*.{md,mdx}' -C 5 "middleware" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/docs/

# Search for "middleware" in Next.js source code
rg -i -n --glob '*.{js,ts,jsx,tsx}' -C 3 "middleware" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/packages/

# Search for a specific function/class — e.g., "BaseModel" in pydantic
rg -n --glob '*.{md,rst,py}' -C 5 "class BaseModel" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/pydantic/

# Search for code examples — e.g., "async def" in FastAPI docs_src
rg -n --glob '*.py' -C 10 "async def" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/fastapi/docs_src/

# Search with max results to avoid overwhelming output
rg -i -n --glob '*.{md,mdx,rst}' -C 5 -m 20 "authentication" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/docs/
```

---

### find_examples

**Converted from:** Part of `query-docs` (Context7 MCP) -- the code examples portion.

**Original behavior:** Context7 returned code examples alongside documentation text. The examples were extracted from the library's example directories.

**Local equivalent:** Use `find` to locate example files, then `rg` to search within them.

**Parameters:**
- `libraryPath` (string, required) -- Absolute path to the library repo
- `query` (string, required) -- What kind of example to find

**Returns:** File paths and content of matching example files.

**Example:**

```bash
# Find all example files in a repo
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/examples -type f -name "*.ts" -o -name "*.tsx" -o -name "*.js" -o -name "*.jsx" | head -30

# Find example files related to "auth" in Next.js
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/examples -type f | rg -i "auth"

# Search for a specific pattern within examples
rg -i -n -C 5 "useSession" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/examples/

# Find test files that demonstrate usage patterns
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/fastapi/tests -name "*.py" | head -20
rg -n -C 5 "def test_.*websocket" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/fastapi/tests/
```

---

### list_api_surface

**Converted from:** Derived from `query-docs` (Context7 MCP) -- API surface discovery.

**Original behavior:** Context7 could return method signatures and API references when queried for API information.

**Local equivalent:** Use `rg` to find exported function/class/type definitions in source code.

**Parameters:**
- `libraryPath` (string, required) -- Absolute path to the library repo
- `symbolName` (string, optional) -- Specific symbol to search for

**Returns:** Function signatures, class definitions, type exports with file locations.

**Example:**

```bash
# Find all exported functions in a Python library
rg -n "^(def |class |async def )" --glob '*.py' /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/fastapi/fastapi/

# Find all exported types in a TypeScript library
rg -n "^export (type|interface|function|class|const)" --glob '*.{ts,tsx}' /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/zod/src/

# Find a specific symbol — e.g., "Router" in axum
rg -n "pub (struct|fn|trait|enum|type) Router" --glob '*.rs' /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum/

# Find Go exported functions
rg -n "^func [A-Z]" --glob '*.go' /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/go/gin/
```

## Doc Location Heuristics

When searching a repo, check these subdirectories in priority order. Not all repos have every
directory -- skip any that do not exist.

### Priority 1: Dedicated Documentation Directories
These contain the richest, most user-facing documentation.

| Pattern | Found In |
|---------|----------|
| `docs/` | Most repos (fastapi, next.js, ollama, terraform, django, prisma, etc.) |
| `docs/en/docs/` | fastapi (multilingual docs, English is primary) |
| `docs/en/` | Some multilingual repos |
| `doc/` | cpython, some older repos |
| `documentation/` | Rare, check if `docs/` is absent |
| `website/` | terraform (`website/docs/`), kubernetes-website |
| `content/` | kubernetes-website (`content/en/docs/`) |

### Priority 2: Runnable Code Examples
Concrete, copy-pasteable examples that show real usage.

| Pattern | Found In |
|---------|----------|
| `examples/` | next.js, axum, tokio, langchain, ollama (`api/examples/`) |
| `docs_src/` | fastapi (Python code examples for each doc page) |
| `cookbook/` | langchain, some AI/ML repos |
| `samples/` | Some .NET-style repos |

### Priority 3: README Files
Good for quick overviews, installation, and getting-started.

| Pattern | Found In |
|---------|----------|
| `README.md` | Every repo (root level) |
| `*/README.md` | Sub-package READMEs (axum sub-crates, monorepo packages) |
| `CONTRIBUTING.md` | Most repos (architecture/development info) |
| `CHANGELOG.md` | Most repos (recent changes, new features) |

### Priority 4: Source Code with Inline Docs
For API details, function signatures, docstrings.

| Pattern | Found In |
|---------|----------|
| `src/` | react, vue, zod, axum, tokio, most Rust/JS libs |
| `packages/` | next.js, react (monorepo packages) |
| `fastapi/` | fastapi (Python package source) |
| `lib/` | express, node |
| `internal/` | Go repos (terraform, ollama) |

### Priority 5: Test Files
Tests often demonstrate usage patterns better than docs.

| Pattern | Found In |
|---------|----------|
| `tests/` | fastapi, django, flask, pytest, pydantic |
| `test/` | next.js, react, node |
| `*_test.go` | Go repos |
| `*_test.rs` | Rust repos |
| `*.test.ts` / `*.test.js` | JavaScript/TypeScript repos |

### Language-Specific Heuristics

| Language | Primary Doc Files | Code Extensions | Example Dirs |
|----------|-------------------|-----------------|--------------|
| Python | `*.md`, `*.rst`, `*.txt` | `*.py` | `docs_src/`, `examples/`, `cookbook/` |
| JavaScript/TS | `*.md`, `*.mdx` | `*.js`, `*.ts`, `*.jsx`, `*.tsx` | `examples/`, `packages/*/examples/` |
| Rust | `*.md` | `*.rs` | `examples/`, `tests/` |
| Go | `*.md` | `*.go` | `examples/`, `cmd/`, `api/examples/` |
| Infra/Docs | `*.md`, `*.html`, `*.yaml` | -- | `website/`, `content/`, `docs/` |

## Workflow Examples

### Workflow 1: "How do I add middleware in Next.js?"

```bash
# Step 1: Resolve library
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "next.js"
# Result: /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js

# Step 2: Search docs for "middleware" (docs first)
rg -i -n --glob '*.{md,mdx}' -C 5 -m 30 "middleware" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/docs/

# Step 3: Find example middleware implementations
rg -i -n --glob '*.{ts,js}' -C 10 "middleware" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/examples/

# Step 4: Check source for middleware internals if needed
rg -n "export.*middleware" --glob '*.{ts,js}' /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/packages/
```

### Workflow 2: "Show me how to define a Pydantic model with validation"

```bash
# Step 1: Resolve library
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "pydantic"
# Result: /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/pydantic

# Step 2: Search for "validator" or "field_validator" in docs
rg -i -n --glob '*.{md,rst}' -C 5 -m 30 "(validator|field_validator|model_validator)" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/pydantic/docs/

# Step 3: Find concrete Python examples
rg -n --glob '*.py' -C 8 "field_validator" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/pydantic/

# Step 4: Check test files for more usage patterns
rg -n --glob '*.py' -C 5 "field_validator" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/pydantic/tests/
```

### Workflow 3: "What's the Ollama API for chat completions?"

```bash
# Step 1: Resolve library
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "ollama"
# Result: /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/ai-ml/ollama

# Step 2: Search the docs/ directory for API documentation
rg -i -n --glob '*.md' -C 5 -m 30 "chat" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/ai-ml/ollama/docs/

# Step 3: Check the Go API types for the chat endpoint
rg -n "Chat" --glob '*.go' -C 5 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/ai-ml/ollama/api/

# Step 4: Find example code
rg -n -C 10 "chat" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/ai-ml/ollama/api/examples/chat/main.go
```

### Workflow 4: "How to set up routing in Axum with state?"

```bash
# Step 1: Resolve library
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "axum"
# Result: /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum

# Step 2: Search for "State" in the Rust source (Axum docs are inline in source)
rg -n --glob '*.rs' -C 8 "pub struct State|with_state|impl.*State" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum/axum/src/

# Step 3: Search for routing patterns
rg -n --glob '*.rs' -C 8 "Router::new|\.route\(" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum/axum/src/

# Step 4: Check examples directory
rg -n --glob '*.rs' -C 10 "with_state" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum/examples/

# Step 5: Check the README for quick-start
rg -n -C 5 "state" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/rust/axum/axum/README.md
```

### Workflow 5: "How to create a Terraform module with variables?"

```bash
# Step 1: Resolve library
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -type d -iname "terraform"
# Result: /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/infra/terraform

# Step 2: Search the website docs (Terraform docs live in website/)
rg -i -n --glob '*.{md,mdx}' -C 5 -m 30 "module" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/infra/terraform/website/

# Step 3: Search specifically for variable definitions
rg -i -n --glob '*.{md,mdx}' -C 5 -m 20 "variable" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/infra/terraform/website/docs/

# Step 4: Check for HCL example files
find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/infra/terraform -name "*.tf" -type f | head -20

# Step 5: Check internal docs
rg -i -n --glob '*.md' -C 5 "module" /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/infra/terraform/docs/
```

## Troubleshooting

### "No results found" for a known topic

1. **Broaden the query.** Use a shorter or more generic term. For example, instead of
   `"NextAuthSessionProvider"`, search for `"session"` first, then narrow down.

2. **Check file types.** Some repos use `.rst` (reStructuredText) instead of `.md`. Add
   `--glob '*.rst'` for Python repos like Django and Sphinx-based projects.

3. **Try the source code.** If docs are sparse, search `src/` or the main package directory
   for inline docstrings, comments, and type definitions.

4. **Check multilingual directories.** FastAPI and some others have docs under `docs/en/docs/`.
   Always target the `en` (English) subdirectory first.

5. **Search across the whole repo.** Drop the subdirectory restriction and search the entire
   repo root if targeted searches fail:
   ```bash
   rg -i -n --glob '!.git' -C 3 -m 20 "your query" /path/to/repo/
   ```

### Search is too slow

- Always exclude `.git` directories: `--glob '!.git'`
- Use `-m N` (max count) to limit results: `-m 20` is usually sufficient
- Restrict to specific file types: `--glob '*.md'` instead of searching all files
- Target the most specific subdirectory first (e.g., `docs/` before repo root)

### Library not in the local collection

If the user asks about a library not in the 50 cloned repos:

1. Inform the user: "That library is not in the local docs collection."
2. List similar available libraries if applicable.
3. Suggest using the Hugging Face doc search tools for HF-specific libraries.
4. For truly missing libraries, fall back to training data knowledge and note the caveat.

### Ambiguous library name

If a name matches multiple repos (e.g., "rust" could mean the compiler or the book):

1. Present all matches to the user.
2. Use context clues: "learning Rust" -> `rust-book`, "Rust compiler internals" -> `rust`.
3. If still ambiguous, search both and present combined results.

## Update Procedure

To add a new library or update an existing one:

```bash
# Clone a new library into the appropriate category
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/<category>
git clone --depth 1 <repo-url> <library-name>

# Update an existing library to latest
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/<category>/<library-name>
git pull --depth 1

# Update all repos at once
for repo in $(find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs -maxdepth 2 -mindepth 2 -type d -not -name ".*"); do
  echo "Updating $(basename $repo)..."
  cd "$repo" && git pull --depth 1 2>/dev/null; cd -
done
```

After adding a new repo, update the library table in this SKILL.md file and add any
necessary aliases to the Library Name Aliases table.
