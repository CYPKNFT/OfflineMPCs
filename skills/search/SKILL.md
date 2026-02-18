---
name: search
description: "Web search, local full-text search, content extraction. Trigger: search the web for, find information about, scrape URL, extract content from, index search, full text search"
converted_from:
  - https://github.com/exa-labs/exa-mcp-server
  - https://github.com/mendableai/firecrawl-mcp
local_dependencies: [rg, curl, pandoc, sqlite3, python3]
offline: true
---

# Web Search, Local Full-Text Search & Content Extraction

## Overview

This skill replaces two cloud-based MCP servers -- **exa-mcp** (9 tools) and **firecrawl-mcp** (8 tools) -- with local CLI equivalents. A total of 17 MCP tools are mapped to offline or CLI-based operations using DuckDuckGo HTML scraping, SQLite FTS5 full-text indexing, `curl` + `pandoc` for web scraping, and `docling` for content extraction.

**This is a CLI-first skill. No Docker services. No running servers. No ports.**

**Tool summary:**

| # | Original MCP Tool | Source MCP | Classification | Local Replacement |
|---|-------------------|------------|----------------|-------------------|
| 1 | `web_search_exa` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "query"` or `ddgr` |
| 2 | `research_exa` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "query"` (multi-query) |
| 3 | `get_contents` | exa-mcp | NETWORK-REQUIRED | `curl -sL URL \| pandoc -f html -t markdown` |
| 4 | `find_similar_links` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "related:<domain>"` |
| 5 | `answer_from_search` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "query"` + extract snippets |
| 6 | `search_with_date` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "query after:YYYY-MM-DD"` |
| 7 | `search_by_domain` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "site:domain.com query"` |
| 8 | `search_by_category` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search web "category: query"` |
| 9 | `search_news` | exa-mcp | NETWORK-REQUIRED | `python3 tools/search news "query"` or `ddgr --news "query"` |
| 10 | `firecrawl_scrape` | firecrawl-mcp | NETWORK-REQUIRED | `curl -sL URL \| pandoc -f html -t gfm` |
| 11 | `firecrawl_map` | firecrawl-mcp | NETWORK-REQUIRED | `curl -sL URL \| pandoc -f html -t gfm` + extract links |
| 12 | `firecrawl_crawl` | firecrawl-mcp | NETWORK-REQUIRED | recursive `curl` + `pandoc` pipeline |
| 13 | `firecrawl_search` | firecrawl-mcp | NETWORK-REQUIRED | `python3 tools/search web "query"` + scrape top results |
| 14 | `firecrawl_extract` | firecrawl-mcp | LOCAL / NETWORK-REQUIRED | `docling` for local files, `curl + pandoc` for URLs |
| 15 | `firecrawl_deep_research` | firecrawl-mcp | NETWORK-REQUIRED | multi-step search + scrape + extract pipeline |
| 16 | `firecrawl_generate_llmstxt` | firecrawl-mcp | NETWORK-REQUIRED | `curl -sL domain.com/llms.txt` (fetch directly) |
| 17 | `firecrawl_check_crawl_status` | firecrawl-mcp | LOCAL | check PID / output of background crawl job |

**Additionally, this skill provides a local-only operation not present in either MCP:**

| # | Operation | Classification | Command |
|---|-----------|----------------|---------|
| 18 | `local_search` (FTS5) | LOCAL | `sqlite3 data/docs-index.db "SELECT ... FROM docs_fts WHERE docs_fts MATCH 'query'"` |
| 19 | `build_index` | LOCAL | `python3 tools/index-docs` |

## Dependencies

### Required (install all)

```bash
# ripgrep -- fast content search (used for grep-based fallback searches)
brew install ripgrep

# curl -- HTTP fetching (usually pre-installed on macOS)
brew install curl

# pandoc -- HTML-to-markdown conversion
brew install pandoc

# sqlite3 -- FTS5 full-text search engine (usually pre-installed on macOS)
# Verify with: sqlite3 --version

# python3 -- search scripts and index builder (usually pre-installed on macOS)
# Verify with: python3 --version

# docling -- AI-powered document extraction (PDFs, images, structured docs)
pip install docling

# requests -- Python HTTP library for the DuckDuckGo search script
pip install requests beautifulsoup4
```

### Optional (enhanced experience)

```bash
# ddgr -- DuckDuckGo search from the terminal (alternative to the Python script)
brew install ddgr

# Playwright MCP -- for scraping JavaScript-heavy pages (stays as live MCP)
# See the browser skill for setup: skills/browser/SKILL.md
```

### Verify installation

```bash
rg --version           # expect 14.x+
curl --version         # expect 8.x+
pandoc --version       # expect 3.x+
sqlite3 --version      # expect 3.x+ with FTS5 support
python3 --version      # expect 3.10+
docling --version      # expect 2.x+
ddgr --version         # optional, expect 2.x+
```

## Base Paths

```
DOCS=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs
DATA=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data
TOOLS=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/tools
```

- `$DOCS` -- 50 cloned documentation repos (same as docs-lookup skill)
- `$DATA` -- SQLite FTS5 database (`docs-index.db`)
- `$TOOLS` -- search script (`search`), index builder (`index-docs`)

## Operations

### 1. web_search_exa -> web_search

**Original MCP tool:** `web_search_exa` (exa-mcp) -- Perform a web search using Exa's neural search API.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `numResults` (int, optional, default 10)

#### Using the Python search script

```bash
# Basic web search via DuckDuckGo HTML scraping
python3 tools/search web "how to use async generators in Python"

# Limit number of results
python3 tools/search web "rust async runtime" --max-results 5
```

#### Using ddgr (alternative)

```bash
# Interactive-free JSON output
ddgr --json --num 10 "how to use async generators in Python"

# Non-interactive mode
ddgr --noprompt --json --num 10 "rust async runtime"
```

#### Manual curl fallback

```bash
# DuckDuckGo HTML search (no API key needed)
curl -sL -A "Mozilla/5.0" "https://html.duckduckgo.com/html/?q=how+to+use+async+generators+in+Python" | \
  pandoc -f html -t gfm | head -100
```

---

### 2. research_exa -> research

**Original MCP tool:** `research_exa` (exa-mcp) -- Perform deep research with multiple queries and synthesis.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `numResults` (int, optional)

**Local equivalent:** Run multiple web searches and aggregate results.

```bash
# Multi-query research: run several related searches
python3 tools/search web "Python async generators tutorial"
python3 tools/search web "Python async generator vs async iterator"
python3 tools/search web "Python async generator send throw close"

# Or combine into a single pipeline
for q in "topic overview" "topic best practices" "topic common pitfalls"; do
  echo "=== $q ==="
  python3 tools/search web "$q" --max-results 3
  echo ""
done
```

---

### 3. get_contents -> scrape_url

**Original MCP tool:** `get_contents` (exa-mcp) -- Get the contents of a web page by URL.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

```bash
# Fetch URL and convert HTML to clean markdown
curl -sL "https://example.com/article" | pandoc -f html -t gfm

# Save to file
curl -sL "https://example.com/article" | pandoc -f html -t gfm -o article.md

# With user-agent to avoid blocks
curl -sL -A "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7)" \
  "https://example.com/article" | pandoc -f html -t gfm

# Strip scripts/styles for cleaner output
curl -sL "https://example.com/article" | pandoc -f html -t gfm --strip-comments
```

**For JavaScript-rendered pages:** Use the Playwright MCP (see `skills/browser/SKILL.md`).

---

### 4. find_similar_links -> find_similar

**Original MCP tool:** `find_similar_links` (exa-mcp) -- Find web pages similar to a given URL.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required), `numResults` (int, optional)

```bash
# Search for pages related to a domain/topic
python3 tools/search web "related:example.com topic keywords"

# Or use the site content to formulate a search
# Step 1: Grab the page title and key terms
TITLE=$(curl -sL "https://example.com/page" | pandoc -f html -t plain | head -5)
# Step 2: Search for similar content
python3 tools/search web "$TITLE"
```

**Note:** True "similar page" discovery (like Exa's neural similarity) has no perfect offline equivalent. The best approximation is extracting key terms from the source page and running a web search with those terms.

---

### 5. answer_from_search -> answer_search

**Original MCP tool:** `answer_from_search` (exa-mcp) -- Get a direct answer from search results.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required)

```bash
# Search and extract text snippets from top results
python3 tools/search web "what is the default port for PostgreSQL" --max-results 3

# For richer answers, scrape the top result
URL=$(python3 tools/search web "what is the default port for PostgreSQL" --max-results 1 --urls-only | head -1)
curl -sL "$URL" | pandoc -f html -t gfm | head -80
```

**Note:** The original Exa tool used neural search to extract and synthesize answers. The local equivalent returns raw search results and page content. The LLM (Claude) handles the synthesis step.

---

### 6. search_with_date -> web_search (date-filtered)

**Original MCP tool:** `search_with_date` (exa-mcp) -- Search with date range filters.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `startDate` (string), `endDate` (string)

```bash
# DuckDuckGo date-filtered search using date operators
python3 tools/search web "Python 3.13 release notes after:2024-10-01"

# Using ddgr with time filter
ddgr --noprompt --json --num 10 --time m "Python 3.13 new features"
# Time filters: d (day), w (week), m (month), y (year)

# Manual: append date range to query
curl -sL -A "Mozilla/5.0" \
  "https://html.duckduckgo.com/html/?q=Python+3.13+release+notes&df=2024-10-01..2025-02-01" | \
  pandoc -f html -t gfm | head -100
```

---

### 7. search_by_domain -> web_search (site-scoped)

**Original MCP tool:** `search_by_domain` (exa-mcp) -- Search within a specific domain.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `domain` (string, required)

```bash
# Site-scoped search using the site: operator
python3 tools/search web "site:docs.python.org asyncio tutorial"

# Using ddgr
ddgr --noprompt --json --num 10 --site docs.python.org "asyncio tutorial"

# Manual
curl -sL -A "Mozilla/5.0" \
  "https://html.duckduckgo.com/html/?q=site%3Adocs.python.org+asyncio+tutorial" | \
  pandoc -f html -t gfm | head -100
```

---

### 8. search_by_category -> web_search (category-scoped)

**Original MCP tool:** `search_by_category` (exa-mcp) -- Search within a specific content category.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `category` (string, required)

```bash
# Approximate category search by adding category keywords
python3 tools/search web "machine learning transformer architecture tutorial"
python3 tools/search web "academic paper: attention mechanism neural networks"
python3 tools/search web "github repository: async Python web framework"

# Category-to-keyword mapping:
#   research_paper  -> "paper: ..." or "arxiv ..."
#   news            -> use news search (see operation 9)
#   company         -> "company: ... site:crunchbase.com OR site:linkedin.com"
#   github          -> "site:github.com ..."
#   tweet           -> "site:x.com ..."
#   blog            -> "blog: ..."
#   documentation   -> "docs: ... OR documentation ..."
```

---

### 9. search_news -> news_search

**Original MCP tool:** `search_news` (exa-mcp) -- Search for recent news articles.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `numResults` (int, optional)

```bash
# News search via the Python script
python3 tools/search news "OpenAI GPT-5 release"

# Using ddgr with news flag
ddgr --noprompt --json --num 10 --news "OpenAI GPT-5 release"

# Manual: DuckDuckGo news endpoint
curl -sL -A "Mozilla/5.0" \
  "https://html.duckduckgo.com/html/?q=OpenAI+GPT-5+release&iar=news" | \
  pandoc -f html -t gfm | head -100
```

---

### 10. firecrawl_scrape -> scrape_url

**Original MCP tool:** `firecrawl_scrape` (firecrawl-mcp) -- Scrape a URL and return content in markdown.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required), `formats` (array, optional)

```bash
# Basic scrape: fetch and convert to markdown
curl -sL "https://example.com/page" | pandoc -f html -t gfm

# Save with metadata
URL="https://example.com/page"
echo "---"
echo "source: $URL"
echo "scraped: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
echo "---"
echo ""
curl -sL -A "Mozilla/5.0" "$URL" | pandoc -f html -t gfm

# Extract only the main content (skip nav/footer) using pandoc section filtering
curl -sL "$URL" | pandoc -f html -t gfm | \
  sed -n '/^#/,/^---$/p'
```

**For JavaScript-rendered pages:** Use the Playwright MCP browser skill.

---

### 11. firecrawl_map -> map_site

**Original MCP tool:** `firecrawl_map` (firecrawl-mcp) -- Map a website's structure by extracting all links.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

```bash
# Extract all links from a page
curl -sL "https://example.com" | \
  python3 -c "
import sys
from html.parser import HTMLParser

class LinkExtractor(HTMLParser):
    def __init__(self, base):
        super().__init__()
        self.base = base
        self.links = []
    def handle_starttag(self, tag, attrs):
        if tag == 'a':
            for name, val in attrs:
                if name == 'href' and val:
                    if val.startswith('/'):
                        val = self.base.rstrip('/') + val
                    if val.startswith('http'):
                        self.links.append(val)

import urllib.parse
base = sys.argv[1] if len(sys.argv) > 1 else 'https://example.com'
parser = LinkExtractor(base)
parser.feed(sys.stdin.read())
for link in sorted(set(parser.links)):
    print(link)
" "https://example.com"

# Simpler: use pandoc + grep for markdown links
curl -sL "https://example.com" | pandoc -f html -t gfm | \
  rg -o '\[.*?\]\((https?://[^\)]+)\)' -r '$1' | sort -u
```

---

### 12. firecrawl_crawl -> crawl_site

**Original MCP tool:** `firecrawl_crawl` (firecrawl-mcp) -- Crawl a website starting from a URL, following links.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required), `maxDepth` (int, optional), `limit` (int, optional)

```bash
# Simple recursive crawl: download pages as markdown
# Step 1: Get all links from the starting page
LINKS=$(curl -sL "https://example.com/docs" | pandoc -f html -t gfm | \
  rg -o '\(https://example\.com/docs[^\)]+\)' -r '$1' | sort -u)

# Step 2: Fetch each link and save as markdown
mkdir -p /tmp/crawl-output
for url in $LINKS; do
  filename=$(echo "$url" | sed 's|https://||; s|/|_|g').md
  curl -sL "$url" | pandoc -f html -t gfm > "/tmp/crawl-output/$filename"
  echo "Scraped: $url -> $filename"
  sleep 1  # rate limiting
done

# Alternative: use wget for recursive download, then convert
wget -r -l 2 -A html --no-parent -P /tmp/wget-crawl "https://example.com/docs/"
find /tmp/wget-crawl -name "*.html" -exec sh -c \
  'pandoc -f html -t gfm "$1" -o "${1%.html}.md"' _ {} \;
```

**Note:** For large crawls, consider running in the background and checking status later (see operation 17).

---

### 13. firecrawl_search -> search_and_scrape

**Original MCP tool:** `firecrawl_search` (firecrawl-mcp) -- Search the web and return scraped content from results.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `limit` (int, optional)

```bash
# Step 1: Search for URLs
python3 tools/search web "Python asyncio best practices" --max-results 3 --urls-only

# Step 2: Scrape each result
for url in $(python3 tools/search web "Python asyncio best practices" --max-results 3 --urls-only); do
  echo "=== $url ==="
  curl -sL -A "Mozilla/5.0" "$url" | pandoc -f html -t gfm | head -60
  echo ""
done
```

---

### 14. firecrawl_extract -> extract_content

**Original MCP tool:** `firecrawl_extract` (firecrawl-mcp) -- Extract structured data from a URL or document.
**Classification:** LOCAL (for local files) / NETWORK-REQUIRED (for URLs)

#### Local file extraction

```bash
# PDF extraction
docling /path/to/document.pdf --to md

# PDF with OCR for scanned documents
docling /path/to/document.pdf --to md --ocr

# DOCX, PPTX, XLSX extraction
pandoc /path/to/document.docx -t gfm -o output.md
docling /path/to/presentation.pptx --to md
docling /path/to/spreadsheet.xlsx --to md

# Image text extraction via OCR
docling /path/to/image.png --to md --ocr
```

#### URL content extraction

```bash
# Fetch and extract structured content
curl -sL "https://example.com/page" | pandoc -f html -t gfm

# Extract specific elements (e.g., tables only)
curl -sL "https://example.com/data" | \
  python3 -c "
from bs4 import BeautifulSoup
import sys
soup = BeautifulSoup(sys.stdin.read(), 'html.parser')
for table in soup.find_all('table'):
    print(table.get_text(separator=' | ', strip=True))
    print()
"
```

**See also:** `skills/doc-conversion/SKILL.md` for detailed document conversion operations.

---

### 15. firecrawl_deep_research -> deep_research

**Original MCP tool:** `firecrawl_deep_research` (firecrawl-mcp) -- Conduct deep research on a topic with iterative search and synthesis.
**Classification:** NETWORK-REQUIRED
**Parameters:** `query` (string, required), `maxDepth` (int, optional), `maxUrls` (int, optional)

**Local equivalent:** A multi-step pipeline of search, scrape, and extract.

```bash
# Step 1: Initial search to identify key sources
python3 tools/search web "topic overview" --max-results 5

# Step 2: Scrape the most relevant results
for url in $(python3 tools/search web "topic overview" --max-results 3 --urls-only); do
  curl -sL -A "Mozilla/5.0" "$url" | pandoc -f html -t gfm > /tmp/research-$(echo "$url" | md5).md
done

# Step 3: Follow-up searches based on what was found
python3 tools/search web "topic subtopic A"
python3 tools/search web "topic subtopic B"

# Step 4: Scrape follow-up results
# (repeat step 2 for new URLs)

# Step 5: Combine all scraped content
cat /tmp/research-*.md > /tmp/research-combined.md
```

**Note:** The original Firecrawl deep research used an AI-guided iterative loop. The local equivalent requires the LLM (Claude) to guide the iteration manually -- deciding which follow-up queries to run based on initial results.

---

### 16. firecrawl_generate_llmstxt -> fetch_llmstxt

**Original MCP tool:** `firecrawl_generate_llmstxt` (firecrawl-mcp) -- Generate or fetch the llms.txt file for a domain.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

```bash
# Fetch an existing llms.txt file directly
curl -sL "https://example.com/llms.txt"

# Try common locations
curl -sL "https://example.com/llms.txt" || \
curl -sL "https://example.com/.well-known/llms.txt" || \
echo "No llms.txt found for this domain."

# Fetch the full version if available
curl -sL "https://example.com/llms-full.txt"
```

---

### 17. firecrawl_check_crawl_status -> check_crawl

**Original MCP tool:** `firecrawl_check_crawl_status` (firecrawl-mcp) -- Check the status of an ongoing crawl job.
**Classification:** LOCAL

```bash
# If you started a background crawl job:
# Check if the process is still running
ps aux | grep "crawl" | grep -v grep

# Check output directory for progress
ls -la /tmp/crawl-output/ | wc -l

# Tail the crawl log if redirected to a file
tail -20 /tmp/crawl.log
```

---

### 18. local_search (FTS5 full-text search over local docs)

**Not present in either MCP.** This is a new operation that provides fast full-text search over the 50 cloned documentation repos using SQLite FTS5.

**Classification:** LOCAL (fully offline)
**Parameters:** `query` (string, required), `limit` (int, optional, default 20)

```bash
# Full-text search across all indexed docs
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40) AS snippet
   FROM docs_fts
   WHERE docs_fts MATCH 'async generator'
   ORDER BY rank
   LIMIT 20"

# Search within a specific library (using path prefix)
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40) AS snippet
   FROM docs_fts
   WHERE docs_fts MATCH 'async generator' AND path LIKE '%python/fastapi%'
   ORDER BY rank
   LIMIT 10"

# Phrase search (exact match)
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40) AS snippet
   FROM docs_fts
   WHERE docs_fts MATCH '\"dependency injection\"'
   ORDER BY rank
   LIMIT 10"

# Boolean search (AND, OR, NOT)
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40) AS snippet
   FROM docs_fts
   WHERE docs_fts MATCH 'middleware AND authentication NOT deprecated'
   ORDER BY rank
   LIMIT 10"

# Prefix search
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40) AS snippet
   FROM docs_fts
   WHERE docs_fts MATCH 'serial*'
   ORDER BY rank
   LIMIT 10"
```

**Fallback when the index is not yet built:** Use `rg` (ripgrep) to search docs directly.

```bash
# Search all docs with ripgrep (slower but no index needed)
rg -i -n --glob '*.{md,mdx,rst,txt}' -C 3 -m 20 "async generator" \
  /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/
```

---

### 19. build_index (build the FTS5 search index)

**Not present in either MCP.** Builds the SQLite FTS5 index over all documentation in `$DOCS`.

**Classification:** LOCAL (fully offline)

```bash
# Build or rebuild the full-text search index
python3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/tools/index-docs

# The script:
# 1. Scans all files under $DOCS matching: *.md, *.mdx, *.rst, *.txt, *.py, *.js, *.ts, *.rs, *.go
# 2. Reads each file's content
# 3. Inserts (path, content) rows into a SQLite FTS5 table
# 4. Writes the database to $DATA/docs-index.db

# Verify the index
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT COUNT(*) FROM docs_fts"

# Check index size
ls -lh /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db
```

**Index schema:**

```sql
CREATE VIRTUAL TABLE docs_fts USING fts5(path, content);
```

**When to rebuild:**
- After cloning new repos into `$DOCS`
- After pulling updates to existing repos (`git pull`)
- After deleting or restructuring repos

## Workflow Examples

### Workflow 1: "Search the web for Python asyncio best practices"

```bash
# Step 1: Web search via DuckDuckGo
python3 tools/search web "Python asyncio best practices 2025"

# Step 2: Pick the most relevant URL and scrape it
curl -sL -A "Mozilla/5.0" "https://example.com/asyncio-guide" | pandoc -f html -t gfm | head -100

# Step 3: Also check local docs for asyncio content
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40)
   FROM docs_fts WHERE docs_fts MATCH 'asyncio best practices'
   ORDER BY rank LIMIT 10"

# Step 4: Read the most relevant local doc
cat /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/python/cpython/Doc/library/asyncio.rst | head -200
```

### Workflow 2: "Scrape this documentation page and extract the API reference"

```bash
# Step 1: Fetch and convert the page to markdown
curl -sL -A "Mozilla/5.0" "https://docs.example.com/api/v2/endpoints" | \
  pandoc -f html -t gfm -o /tmp/api-reference.md

# Step 2: Extract just the API section
rg -A 20 "^## (API|Endpoints|Methods|Routes)" /tmp/api-reference.md

# Step 3: If the page is JavaScript-rendered, use Playwright MCP instead
# -> browser_navigate(url: "https://docs.example.com/api/v2/endpoints")
# -> browser_snapshot()
```

### Workflow 3: "Find all docs about middleware across my local repos"

```bash
# Step 1: Full-text search across all 50 repos via FTS5
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40)
   FROM docs_fts WHERE docs_fts MATCH 'middleware'
   ORDER BY rank LIMIT 30"

# Step 2: Narrow to a specific framework
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40)
   FROM docs_fts WHERE docs_fts MATCH 'middleware' AND path LIKE '%next.js%'
   ORDER BY rank LIMIT 10"

# Step 3: Read the most relevant file
cat /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/javascript/next.js/docs/01-getting-started/01-middleware.mdx
```

### Workflow 4: "Extract text from a PDF research paper and search related work online"

```bash
# Step 1: Extract content from the local PDF
docling /path/to/paper.pdf --to md --output /tmp/

# Step 2: Read the extracted markdown
cat /tmp/paper.md | head -100

# Step 3: Search the web for related papers using key terms
python3 tools/search web "attention mechanism transformer architecture arxiv 2024"

# Step 4: Scrape a related paper's abstract page
curl -sL "https://arxiv.org/abs/2401.12345" | pandoc -f html -t gfm | \
  rg -A 20 "Abstract"
```

### Workflow 5: "Build the search index and then find all references to 'dependency injection'"

```bash
# Step 1: Build (or rebuild) the FTS5 index
python3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/tools/index-docs

# Step 2: Verify the index was built
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT COUNT(*) FROM docs_fts"

# Step 3: Search for dependency injection
sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/docs-index.db \
  "SELECT path, snippet(docs_fts, 1, '>>>', '<<<', '...', 40)
   FROM docs_fts WHERE docs_fts MATCH '\"dependency injection\"'
   ORDER BY rank LIMIT 20"

# Step 4: Cross-reference with a web search for latest patterns
python3 tools/search web "dependency injection Python 2025 best practices"
```

## Troubleshooting

### "No results" from local FTS5 search

1. **Index not built.** Run `python3 tools/index-docs` to build the FTS5 index.
2. **Index is stale.** Rebuild after pulling updates to doc repos.
3. **Query syntax error.** FTS5 uses its own syntax -- quote phrases with double quotes (`"dependency injection"`), use `AND`/`OR`/`NOT` for boolean, use `*` for prefix matching.
4. **Fallback to ripgrep.** If the index is unavailable, search directly:
   ```bash
   rg -i -n --glob '*.{md,mdx,rst,txt}' -C 3 -m 20 "your query" \
     /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs/
   ```

### Web search returns empty results

1. **Rate limited by DuckDuckGo.** Wait 30 seconds and try again, or reduce frequency.
2. **Network offline.** Web search operations are NETWORK-REQUIRED. Use `local_search` (FTS5) or `rg` for offline searching.
3. **Query too specific.** Broaden the search terms.
4. **User-agent blocked.** Ensure the `curl` command includes a realistic user-agent string.

### `curl | pandoc` returns garbled output

1. **JavaScript-rendered page.** Use Playwright MCP for SPA/dynamic pages.
2. **Malformed HTML.** Pipe through `tidy` first:
   ```bash
   curl -sL URL | tidy -q -ashtml 2>/dev/null | pandoc -f html -t gfm
   ```
3. **Encoding issues.** Force UTF-8:
   ```bash
   curl -sL URL | iconv -f latin1 -t utf-8 | pandoc -f html -t gfm
   ```

### `docling` fails on a PDF

1. **Scanned PDF without text layer.** Add `--ocr` flag.
2. **Corrupted PDF.** Try `pandoc` as fallback: `pandoc input.pdf -t gfm`.
3. **Out of memory.** Process fewer pages or use a simpler extraction method.

### `ddgr` not found

- Install with `brew install ddgr`.
- Alternatively, use the Python search script or manual `curl` commands -- `ddgr` is optional.

### SQLite FTS5 not available

- macOS ships with SQLite that includes FTS5 by default. Verify:
  ```bash
  sqlite3 :memory: "CREATE VIRTUAL TABLE t USING fts5(x); DROP TABLE t;" && echo "FTS5 OK"
  ```
- If FTS5 is missing, install a newer SQLite: `brew install sqlite3` and use `$(brew --prefix sqlite3)/bin/sqlite3`.

### Search script (`tools/search`) not found

- The search script must be created at `$TOOLS/search`. See the Update Procedure for how to create it.
- As a fallback, use `ddgr` or manual `curl` commands for web search.

## Update Procedure

### Update local dependencies

```bash
# Update CLI tools
brew upgrade ripgrep curl pandoc ddgr

# Update Python packages
pip install --upgrade docling requests beautifulsoup4
```

### Rebuild the FTS5 index after repo updates

```bash
# Pull latest changes for all doc repos
for repo in $(find /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/docs \
  -maxdepth 2 -mindepth 2 -type d -not -name ".*"); do
  echo "Updating $(basename $repo)..."
  cd "$repo" && git pull --depth 1 2>/dev/null; cd -
done

# Rebuild the index
python3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/tools/index-docs
```

### Create the search script (if not yet present)

Create `tools/search` as a Python script that wraps DuckDuckGo HTML search:

```bash
# The script should support:
#   python3 tools/search web "query" [--max-results N] [--urls-only]
#   python3 tools/search news "query" [--max-results N]
#
# It uses requests + BeautifulSoup to parse DuckDuckGo HTML results.
# No API key required.
```

### Track upstream changes

The original MCP servers are at:
- [exa-labs/exa-mcp-server](https://github.com/exa-labs/exa-mcp-server)
- [mendableai/firecrawl-mcp](https://github.com/mendableai/firecrawl-mcp)

Monitor for new tools, parameter changes, or deprecated endpoints. If new tools are added to either MCP, map them to local CLI equivalents and update this SKILL.md.

```bash
# Check for upstream changes
cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/mcp-phonebooks/exa-mcp
git fetch origin && git log HEAD..origin/main --oneline

cd /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/mcp-phonebooks/firecrawl-mcp
git fetch origin && git log HEAD..origin/main --oneline
```
