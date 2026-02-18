---
name: doc-conversion
description: Converting documents to markdown, PDF to text, DOCX to markdown, spreadsheets to markdown tables, PPTX to markdown, image metadata extraction, audio transcription to markdown, web pages to markdown, YouTube transcript extraction, and general document processing
converted_from: https://github.com/zcaceres/markdownify-mcp
local_dependencies: pandoc, docling, curl, yt-dlp, whisper
offline: true
---

# Document Conversion

## Overview

This skill replaces the **markdownify-mcp** MCP server with local CLI tools for converting documents, media, and web content into markdown. All 10 original MCP tools are covered: 7 operate fully offline using `pandoc` and `docling`, and 3 require network access but can be partially replicated with self-hosted alternatives.

**Tool summary:**

| # | Original MCP Tool | Classification | Local Replacement |
|---|-------------------|----------------|-------------------|
| 1 | `pdf-to-markdown` | LOCAL | `docling` or `pandoc` |
| 2 | `docx-to-markdown` | LOCAL | `pandoc` |
| 3 | `xlsx-to-markdown` | LOCAL | `docling` or `pandoc` |
| 4 | `pptx-to-markdown` | LOCAL | `docling` or `pandoc` |
| 5 | `image-to-markdown` | LOCAL | `docling` (OCR) + `exiftool`/`mdls` |
| 6 | `audio-to-markdown` | LOCAL | `whisper` (OpenAI open-source) |
| 7 | `get-markdown-file` | LOCAL | `cat` |
| 8 | `youtube-to-markdown` | NETWORK-REQUIRED | `yt-dlp` (downloads transcript) |
| 9 | `webpage-to-markdown` | NETWORK-REQUIRED | `curl` + `pandoc`, or Playwright MCP |
| 10 | `bing-search-to-markdown` | NETWORK-REQUIRED | `curl` + `pandoc` against search URL |

## Dependencies

### Required (install all)

```bash
# pandoc -- universal document converter
brew install pandoc

# docling -- AI-powered document processing (PDF, images, tables)
pip install docling

# whisper -- local speech-to-text for audio transcription
pip install openai-whisper
```

### Optional (for NETWORK-REQUIRED operations)

```bash
# yt-dlp -- YouTube transcript/subtitle downloader
brew install yt-dlp

# curl -- HTTP fetching (usually pre-installed on macOS)
brew install curl
```

### Verify installation

```bash
pandoc --version        # expect 3.x+
docling --version       # expect 2.x+
whisper --help          # expect usage output
yt-dlp --version        # expect 2024.x+
curl --version          # expect 8.x+
```

## Operations

### 1. pdf-to-markdown

**Original MCP tool:** `pdf-to-markdown` -- Convert a PDF file to markdown.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

#### Using docling (recommended -- handles complex layouts, tables, OCR)

```bash
# Basic PDF to markdown
docling /path/to/document.pdf --to md

# Output to a specific file
docling /path/to/document.pdf --to md --output /path/to/output/

# With OCR enabled for scanned PDFs
docling /path/to/document.pdf --to md --ocr

# Process all PDFs in a directory
docling /path/to/pdf-folder/ --to md --output /path/to/output/
```

#### Using pandoc (simpler, works for text-based PDFs)

```bash
# Basic conversion (requires pdftotext or pdflatex backend)
pandoc /path/to/document.pdf -t markdown -o document.md

# With standalone output
pandoc /path/to/document.pdf -t markdown --standalone -o document.md
```

**Notes:** `docling` is preferred for PDFs with complex tables, multi-column layouts, or scanned content. `pandoc` works well for simple text-heavy PDFs.

---

### 2. docx-to-markdown

**Original MCP tool:** `docx-to-markdown` -- Convert a DOCX file to markdown.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

```bash
# Basic DOCX to markdown
pandoc /path/to/document.docx -t markdown -o document.md

# Preserve images by extracting media to a folder
pandoc /path/to/document.docx -t markdown --extract-media=./media -o document.md

# GitHub-flavored markdown output
pandoc /path/to/document.docx -t gfm -o document.md

# With table of contents
pandoc /path/to/document.docx -t gfm --toc -o document.md

# Using docling as alternative
docling /path/to/document.docx --to md
```

---

### 3. xlsx-to-markdown

**Original MCP tool:** `xlsx-to-markdown` -- Convert an XLSX file to markdown tables.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

#### Using docling (recommended -- handles multi-sheet workbooks)

```bash
# Convert spreadsheet to markdown tables
docling /path/to/spreadsheet.xlsx --to md

# Output to specific directory
docling /path/to/spreadsheet.xlsx --to md --output /path/to/output/
```

#### Using pandoc

```bash
# Direct conversion (pandoc reads xlsx natively)
pandoc /path/to/spreadsheet.xlsx -t markdown -o spreadsheet.md

# GitHub-flavored markdown for better table rendering
pandoc /path/to/spreadsheet.xlsx -t gfm -o spreadsheet.md
```

#### Using Python one-liner (alternative for quick inspection)

```bash
python3 -c "
import openpyxl, sys
wb = openpyxl.load_workbook(sys.argv[1], data_only=True)
for sheet in wb.sheetnames:
    ws = wb[sheet]
    rows = list(ws.iter_rows(values_only=True))
    if not rows: continue
    print(f'## {sheet}\n')
    header = rows[0]
    print('| ' + ' | '.join(str(c) if c else '' for c in header) + ' |')
    print('| ' + ' | '.join('---' for _ in header) + ' |')
    for row in rows[1:]:
        print('| ' + ' | '.join(str(c) if c else '' for c in row) + ' |')
    print()
" /path/to/spreadsheet.xlsx
```

**Notes:** Install `openpyxl` with `pip install openpyxl` if using the Python method.

---

### 4. pptx-to-markdown

**Original MCP tool:** `pptx-to-markdown` -- Convert a PPTX file to markdown.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

#### Using docling (recommended -- extracts text, tables, and slide structure)

```bash
# Convert presentation to markdown
docling /path/to/presentation.pptx --to md

# Output to specific directory
docling /path/to/presentation.pptx --to md --output /path/to/output/
```

#### Using pandoc

```bash
# Basic PPTX to markdown
pandoc /path/to/presentation.pptx -t markdown -o presentation.md

# Extract embedded media
pandoc /path/to/presentation.pptx -t markdown --extract-media=./slides-media -o presentation.md

# GitHub-flavored markdown
pandoc /path/to/presentation.pptx -t gfm -o presentation.md
```

---

### 5. image-to-markdown

**Original MCP tool:** `image-to-markdown` -- Convert an image to markdown, including metadata and description.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

#### Using docling (OCR -- extracts text from images)

```bash
# Extract text from image via OCR
docling /path/to/image.png --to md --ocr

# Process multiple images
docling /path/to/image-folder/ --to md --ocr --output /path/to/output/
```

#### Metadata extraction with macOS built-in tools

```bash
# Extract image metadata using mdls (macOS Spotlight metadata)
mdls /path/to/image.png

# Extract EXIF data using sips (macOS built-in)
sips --getProperty all /path/to/image.jpg

# Generate a markdown summary combining metadata + OCR
echo "# Image: $(basename /path/to/image.png)" > image.md
echo "" >> image.md
echo "## Metadata" >> image.md
echo '```' >> image.md
mdls /path/to/image.png >> image.md
echo '```' >> image.md
echo "" >> image.md
echo "## Extracted Text" >> image.md
docling /path/to/image.png --to md --ocr >> image.md
```

#### Using exiftool (if installed)

```bash
brew install exiftool
exiftool /path/to/image.jpg
```

**Notes:** For AI-powered image description (not just OCR), you would need a vision model. `docling` handles text extraction from images; `mdls`/`exiftool` provides EXIF/metadata. The original MCP tool combined both metadata and AI description.

---

### 6. audio-to-markdown

**Original MCP tool:** `audio-to-markdown` -- Convert an audio file to markdown, including transcription.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

```bash
# Transcribe audio using Whisper (base model -- fast, decent accuracy)
whisper /path/to/audio.mp3 --model base --output_format txt --output_dir /path/to/output/

# Use larger model for better accuracy
whisper /path/to/audio.mp3 --model medium --output_format txt --output_dir /path/to/output/

# Specify language (skip auto-detection for speed)
whisper /path/to/audio.mp3 --model base --language en --output_format txt

# Generate markdown output with timestamps
whisper /path/to/audio.mp3 --model base --output_format vtt --output_dir /path/to/output/

# Full markdown document from audio
echo "# Transcription: $(basename /path/to/audio.mp3)" > transcription.md
echo "" >> transcription.md
echo "**File:** $(basename /path/to/audio.mp3)" >> transcription.md
echo "**Duration:** $(ffprobe -v error -show_entries format=duration -of csv=p=0 /path/to/audio.mp3 2>/dev/null || echo 'unknown') seconds" >> transcription.md
echo "" >> transcription.md
echo "## Transcript" >> transcription.md
echo "" >> transcription.md
whisper /path/to/audio.mp3 --model base --output_format txt --output_dir /tmp/ 2>/dev/null
cat /tmp/audio.txt >> transcription.md
```

**Whisper model sizes:**

| Model | Size | Speed | Accuracy |
|-------|------|-------|----------|
| `tiny` | 39M | Fastest | Low |
| `base` | 74M | Fast | Moderate |
| `small` | 244M | Medium | Good |
| `medium` | 769M | Slow | High |
| `large` | 1550M | Slowest | Best |

**Supported audio formats:** mp3, wav, m4a, flac, ogg, wma, aac

---

### 7. get-markdown-file

**Original MCP tool:** `get-markdown-file` -- Get a markdown file by absolute file path.
**Classification:** LOCAL
**Parameters:** `filepath` (string, required)

```bash
# Read a markdown file (simplest possible operation)
cat /path/to/document.md

# Read with line numbers
cat -n /path/to/document.md

# Read first N lines (preview)
head -50 /path/to/document.md
```

**Notes:** This is a trivial operation. The original MCP tool existed for sandboxed environments where direct file access was restricted. In a local CLI context, `cat` is the direct equivalent.

---

### 8. youtube-to-markdown (NETWORK-REQUIRED)

**Original MCP tool:** `youtube-to-markdown` -- Convert a YouTube video to markdown, including transcript if available.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

> **Requires internet access.** This operation fetches video metadata and transcripts from YouTube.

```bash
# Download auto-generated subtitles as text
yt-dlp --write-auto-sub --sub-lang en --skip-download --convert-subs srt \
  -o "/path/to/output/%(title)s.%(ext)s" "https://www.youtube.com/watch?v=VIDEO_ID"

# Download manual subtitles if available
yt-dlp --write-sub --sub-lang en --skip-download --convert-subs srt \
  -o "/path/to/output/%(title)s.%(ext)s" "https://www.youtube.com/watch?v=VIDEO_ID"

# Get video metadata as JSON
yt-dlp --dump-json --skip-download "https://www.youtube.com/watch?v=VIDEO_ID" > video-info.json

# Full markdown document from YouTube video
URL="https://www.youtube.com/watch?v=VIDEO_ID"
yt-dlp --dump-json --skip-download "$URL" | python3 -c "
import json, sys
info = json.load(sys.stdin)
print(f'# {info[\"title\"]}')
print(f'')
print(f'**Channel:** {info[\"uploader\"]}')
print(f'**Duration:** {info.get(\"duration_string\", \"unknown\")}')
print(f'**Published:** {info.get(\"upload_date\", \"unknown\")}')
print(f'**URL:** {info[\"webpage_url\"]}')
print(f'')
print(f'## Description')
print(f'')
print(info.get('description', 'No description.'))
"

# Then append transcript
yt-dlp --write-auto-sub --sub-lang en --skip-download --convert-subs srt \
  -o "/tmp/yt-transcript" "$URL"
echo "" >> output.md
echo "## Transcript" >> output.md
echo "" >> output.md
cat /tmp/yt-transcript.en.srt >> output.md
```

**Self-hosted alternative:** For fully offline YouTube transcript access, pre-download transcripts with `yt-dlp` while online and store them locally.

---

### 9. webpage-to-markdown (NETWORK-REQUIRED)

**Original MCP tool:** `webpage-to-markdown` -- Convert a webpage to markdown.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

> **Requires internet access.** This operation fetches and converts remote web pages.

#### Using curl + pandoc

```bash
# Fetch webpage and convert to markdown
curl -sL "https://example.com/page" | pandoc -f html -t markdown -o page.md

# GitHub-flavored markdown
curl -sL "https://example.com/page" | pandoc -f html -t gfm -o page.md

# With a user-agent to avoid blocks
curl -sL -A "Mozilla/5.0" "https://example.com/page" | pandoc -f html -t gfm -o page.md

# Strip scripts and styles, then convert
curl -sL "https://example.com/page" | \
  pandoc -f html -t gfm --strip-comments -o page.md
```

#### Using Playwright MCP (for JavaScript-rendered pages)

If the Playwright MCP server is still active, use it for pages that require JavaScript rendering. Otherwise, `curl + pandoc` handles static HTML pages.

**Self-hosted alternative:** Deploy a local instance of [Firecrawl](https://github.com/mendableai/firecrawl) for full-featured web scraping with JavaScript rendering:

```bash
# Self-hosted Firecrawl via Docker
docker run -d -p 3002:3002 ghcr.io/mendableai/firecrawl:latest
# Then use its API locally at http://localhost:3002
```

---

### 10. bing-search-to-markdown (NETWORK-REQUIRED)

**Original MCP tool:** `bing-search-to-markdown` -- Convert Bing search results to markdown.
**Classification:** NETWORK-REQUIRED
**Parameters:** `url` (string, required)

> **Requires internet access.** This operation fetches search result pages from Bing.

```bash
# Fetch Bing search results and convert to markdown
QUERY="your+search+query"
curl -sL -A "Mozilla/5.0" "https://www.bing.com/search?q=${QUERY}" | \
  pandoc -f html -t gfm -o search-results.md

# DuckDuckGo alternative (more scraping-friendly)
curl -sL -A "Mozilla/5.0" "https://html.duckduckgo.com/html/?q=${QUERY}" | \
  pandoc -f html -t gfm -o search-results.md
```

**Self-hosted alternatives:**
- [SearXNG](https://github.com/searxng/searxng) -- self-hosted metasearch engine
- [Firecrawl](https://github.com/mendableai/firecrawl) with search endpoint (self-hosted)

```bash
# Self-hosted SearXNG via Docker
docker run -d -p 8080:8080 searxng/searxng:latest
# Then query locally
curl -sL "http://localhost:8080/search?q=${QUERY}&format=json" | \
  python3 -c "
import json, sys
data = json.load(sys.stdin)
for r in data.get('results', []):
    print(f'- [{r[\"title\"]}]({r[\"url\"]})')
    print(f'  {r.get(\"content\", \"\")}\n')
"
```

## Workflow Examples

### 1. Convert a batch of project documents to markdown for search indexing

```bash
# Convert all PDFs in a directory
docling /path/to/project/docs/*.pdf --to md --output /path/to/markdown-index/

# Convert all DOCX files
for f in /path/to/project/docs/*.docx; do
  pandoc "$f" -t gfm -o "/path/to/markdown-index/$(basename "${f%.docx}.md")"
done

# Convert all PPTX files
for f in /path/to/project/docs/*.pptx; do
  docling "$f" --to md --output /path/to/markdown-index/
done
```

### 2. Extract meeting notes from audio recording

```bash
# Step 1: Transcribe the audio
whisper /path/to/meeting-recording.m4a --model medium --language en \
  --output_format txt --output_dir /tmp/

# Step 2: Format as markdown
echo "# Meeting Notes -- $(date +%Y-%m-%d)" > meeting-notes.md
echo "" >> meeting-notes.md
echo "**Source:** $(basename /path/to/meeting-recording.m4a)" >> meeting-notes.md
echo "" >> meeting-notes.md
echo "## Transcript" >> meeting-notes.md
echo "" >> meeting-notes.md
cat /tmp/meeting-recording.txt >> meeting-notes.md
```

### 3. Archive a webpage and its linked resources as markdown

```bash
# Fetch main page
curl -sL -A "Mozilla/5.0" "https://example.com/article" | \
  pandoc -f html -t gfm --extract-media=./archived-media -o article.md

# Add retrieval metadata
echo "" >> article.md
echo "---" >> article.md
echo "*Archived on $(date +%Y-%m-%d) from https://example.com/article*" >> article.md
```

### 4. Convert a scanned PDF with tables into a clean markdown report

```bash
# Use docling with OCR for scanned content and table detection
docling /path/to/scanned-report.pdf --to md --ocr --output /path/to/output/

# Review and verify table extraction
cat /path/to/output/scanned-report.md
```

### 5. Build a local knowledge base from YouTube lecture series

```bash
# Download transcripts for a playlist
PLAYLIST="https://www.youtube.com/playlist?list=PLAYLIST_ID"

yt-dlp --write-auto-sub --sub-lang en --skip-download --convert-subs srt \
  -o "/path/to/lectures/%(playlist_index)s-%(title)s.%(ext)s" "$PLAYLIST"

# Convert SRT files to clean markdown
for srt in /path/to/lectures/*.srt; do
  name=$(basename "${srt%.en.srt}")
  echo "# $name" > "/path/to/lectures/${name}.md"
  echo "" >> "/path/to/lectures/${name}.md"
  # Strip SRT timestamps and sequence numbers, keep only text
  grep -v '^[0-9]*$' "$srt" | grep -v '^\-\->' | grep -v '^$' \
    >> "/path/to/lectures/${name}.md"
done
```

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `pandoc: command not found` | pandoc not installed | `brew install pandoc` |
| `docling: command not found` | docling not installed | `pip install docling` |
| `whisper: command not found` | whisper not installed | `pip install openai-whisper` |
| PDF conversion produces empty output | Scanned PDF without text layer | Use `docling --ocr` instead of `pandoc` |
| DOCX images missing in output | Media not extracted | Add `--extract-media=./media` to pandoc |
| XLSX has merged cells / complex formatting | pandoc struggles with complex sheets | Use `docling` instead |
| Whisper runs out of memory | Model too large for available RAM | Use a smaller model: `--model base` or `--model tiny` |
| `yt-dlp` fails to get transcript | Video has no subtitles, or geo-blocked | Try `--write-auto-sub` (auto-generated) or check video availability |
| `curl` returns empty HTML | JavaScript-rendered page | Use Playwright MCP or self-hosted Firecrawl |
| pandoc HTML conversion garbled | Malformed HTML input | Pipe through `tidy -q -ashtml` first: `curl -sL URL \| tidy -q -ashtml \| pandoc -f html -t gfm` |

## Update Procedure

### Update local dependencies

```bash
# Update pandoc
brew upgrade pandoc

# Update docling
pip install --upgrade docling

# Update whisper
pip install --upgrade openai-whisper

# Update yt-dlp (frequent updates needed for YouTube compatibility)
brew upgrade yt-dlp
# or
yt-dlp --update
```

### Track upstream changes

The original MCP server is at [zcaceres/markdownify-mcp](https://github.com/zcaceres/markdownify-mcp). Monitor for:

- New file format support (would need new pandoc/docling commands)
- Changes to conversion quality or parameters
- New tools added to the MCP server

```bash
# Check for upstream updates
cd /path/to/markdownify-mcp
git fetch origin
git log HEAD..origin/main --oneline
```
