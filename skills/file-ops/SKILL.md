---
name: file-ops
description: Local file reading, writing, searching, and directory operations. Use when you need to read file contents, write or edit files, search for files by name or content, list or create directories, move/rename files, inspect metadata, or visualize directory trees.
converted_from: https://github.com/modelcontextprotocol/servers (official-servers/filesystem)
local_dependencies: bash, find, rg, cat, head, tail, ls, mkdir, mv, cp, stat, file, tree, sed, base64, tee
offline: true
---

# File Operations

## Overview

This skill converts all 14 tools from the MCP `official-servers/filesystem` server into local bash equivalents. Every operation runs entirely offline using standard macOS/Linux CLI utilities. No MCP server process, no Node.js runtime, and no network access required.

## Dependencies

| Tool | Purpose | Install (macOS) | Install (Linux) |
|------|---------|-----------------|-----------------|
| `cat` | Read file contents | built-in | built-in |
| `head` / `tail` | Partial file reads | built-in | built-in |
| `base64` | Binary-to-text encoding | built-in | built-in |
| `tee` | Write to files | built-in | built-in |
| `sed` | Stream editing (search/replace) | built-in | built-in |
| `mkdir` | Create directories | built-in | built-in |
| `ls` | List directory contents | built-in | built-in |
| `stat` | File metadata | built-in | built-in |
| `file` | Detect file type / MIME | built-in | built-in |
| `mv` | Move / rename | built-in | built-in |
| `cp` | Copy files | built-in | built-in |
| `find` | Recursive file search | built-in | built-in |
| `rg` | Ripgrep content search | `brew install ripgrep` | `apt install ripgrep` |
| `tree` | Directory tree view | `brew install tree` | `apt install tree` |

Verify all dependencies are available:

```bash
for cmd in cat head tail base64 tee sed mkdir ls stat file mv cp find rg tree; do
  command -v "$cmd" >/dev/null 2>&1 && echo "[OK] $cmd" || echo "[MISSING] $cmd"
done
```

## Local Data Sources

All operations target the local filesystem. There are no remote endpoints. Paths are absolute or relative to the current working directory.

- Working directories: any path accessible to the current user
- No sandboxing is enforced (unlike the MCP server, which restricts to `allowed_directories`). Use caution with write/move/delete operations.

## Operations

### 1. read_file

**MCP tool:** `read_file` -- Read the complete contents of a file from the file system.

**Parameters:** `path` (required)

**Local command:**

```bash
cat "/path/to/file"
```

For large files, use pagination:

```bash
head -n 100 "/path/to/file"          # first 100 lines
tail -n 50 "/path/to/file"           # last 50 lines
sed -n '50,100p' "/path/to/file"     # lines 50-100
```

---

### 2. read_text_file

**MCP tool:** `read_text_file` -- Read a text file with explicit UTF-8 encoding.

**Parameters:** `path` (required)

**Local command:**

```bash
cat "/path/to/file.txt"
```

To verify encoding before reading:

```bash
file -I "/path/to/file.txt"
# expected: text/plain; charset=utf-8
```

Force UTF-8 interpretation (if locale differs):

```bash
LC_ALL=en_US.UTF-8 cat "/path/to/file.txt"
```

---

### 3. read_media_file

**MCP tool:** `read_media_file` -- Read a media/binary file and return as base64-encoded content.

**Parameters:** `path` (required)

**Local command:**

```bash
base64 < "/path/to/image.png"
```

On macOS, for inline base64 without line wrapping:

```bash
base64 -i "/path/to/image.png"
```

To also detect the MIME type:

```bash
file --mime-type -b "/path/to/image.png"
# image/png
```

---

### 4. read_multiple_files

**MCP tool:** `read_multiple_files` -- Read multiple files simultaneously.

**Parameters:** `paths` (required, array of strings)

**Local command:**

```bash
cat "/path/to/file1" "/path/to/file2" "/path/to/file3"
```

With file-name headers between each file:

```bash
for f in "/path/to/file1" "/path/to/file2" "/path/to/file3"; do
  echo "=== $f ==="
  cat "$f"
  echo ""
done
```

Using `head` to preview multiple files (built-in headers):

```bash
head -n 20 "/path/to/file1" "/path/to/file2" "/path/to/file3"
```

---

### 5. write_file

**MCP tool:** `write_file` -- Create a new file or overwrite an existing file with new content.

**Parameters:** `path` (required), `content` (required)

**Local command:**

```bash
# Write content to a file (creates parent directories if needed)
mkdir -p "$(dirname "/path/to/newfile.txt")"
cat << 'EOF' > "/path/to/newfile.txt"
Your file content here.
Multiple lines supported.
EOF
```

For single-line content:

```bash
printf '%s\n' "single line content" > "/path/to/file.txt"
```

To append instead of overwrite:

```bash
cat << 'EOF' >> "/path/to/file.txt"
Appended content.
EOF
```

---

### 6. edit_file

**MCP tool:** `edit_file` -- Make line-based edits to a text file using search/replace patterns.

**Parameters:** `path` (required), `edits` (array of `{oldText, newText}`), `dryRun` (optional)

**Local command:**

```bash
# Replace first occurrence of a string in a file (in-place)
sed -i '' 's/oldText/newText/' "/path/to/file.txt"        # macOS
sed -i 's/oldText/newText/' "/path/to/file.txt"            # Linux
```

Replace all occurrences:

```bash
sed -i '' 's/oldText/newText/g' "/path/to/file.txt"       # macOS
```

Dry run (preview without modifying):

```bash
sed 's/oldText/newText/g' "/path/to/file.txt"
```

For multi-line or complex replacements, use a delimiter other than `/`:

```bash
sed -i '' 's|old/path/value|new/path/value|g' "/path/to/file.txt"
```

Multiple edits in one pass:

```bash
sed -i '' -e 's/old1/new1/g' -e 's/old2/new2/g' "/path/to/file.txt"
```

---

### 7. create_directory

**MCP tool:** `create_directory` -- Create a new directory or ensure a directory exists.

**Parameters:** `path` (required)

**Local command:**

```bash
mkdir -p "/path/to/new/directory"
```

The `-p` flag creates parent directories recursively and does not error if the directory already exists.

---

### 8. list_directory

**MCP tool:** `list_directory` -- Get a detailed listing of all files and directories in a specified path.

**Parameters:** `path` (required)

**Local command:**

```bash
ls -1F "/path/to/directory"
```

- `-1` outputs one entry per line
- `-F` appends `/` to directories, `*` to executables, `@` to symlinks

To mimic the MCP `[FILE]` / `[DIR]` prefix format:

```bash
for entry in "/path/to/directory"/*; do
  if [ -d "$entry" ]; then
    echo "[DIR]  $(basename "$entry")"
  else
    echo "[FILE] $(basename "$entry")"
  fi
done
```

---

### 9. list_directory_with_sizes

**MCP tool:** `list_directory_with_sizes` -- List directory contents including file sizes.

**Parameters:** `path` (required)

**Local command:**

```bash
ls -lhF "/path/to/directory"
```

- `-l` long format (permissions, owner, size, date)
- `-h` human-readable sizes (K, M, G)
- `-F` type indicators

For a cleaner size-focused output:

```bash
ls -1shF "/path/to/directory"
```

To include hidden files:

```bash
ls -lahF "/path/to/directory"
```

---

### 10. directory_tree

**MCP tool:** `directory_tree` -- Get a recursive tree view of files and directories.

**Parameters:** `path` (required)

**Local command:**

```bash
tree "/path/to/directory"
```

Common options:

```bash
tree -L 3 "/path/to/directory"               # limit depth to 3 levels
tree -I 'node_modules|.git' "/path/to/dir"   # exclude patterns
tree -a "/path/to/directory"                  # include hidden files
tree --dirsfirst "/path/to/directory"         # directories before files
tree -h "/path/to/directory"                  # show file sizes
```

If `tree` is not installed, fallback using `find`:

```bash
find "/path/to/directory" -print | sed -e 's;[^/]*/;|-- ;g'
```

---

### 11. move_file

**MCP tool:** `move_file` -- Move or rename files and directories.

**Parameters:** `source` (required), `destination` (required)

**Local command:**

```bash
mv "/path/to/source" "/path/to/destination"
```

Create the destination parent directory if it does not exist:

```bash
mkdir -p "$(dirname "/path/to/destination")" && mv "/path/to/source" "/path/to/destination"
```

Interactive mode (prompt before overwrite):

```bash
mv -i "/path/to/source" "/path/to/destination"
```

Verbose mode:

```bash
mv -v "/path/to/source" "/path/to/destination"
```

---

### 12. search_files

**MCP tool:** `search_files` -- Recursively search for files and directories matching a pattern.

**Parameters:** `path` (required), `pattern` (required), `excludePatterns` (optional)

**Local command (by filename):**

```bash
find "/path/to/search" -iname "*pattern*"
```

With exclusions:

```bash
find "/path/to/search" -iname "*pattern*" \
  -not -path "*/node_modules/*" \
  -not -path "*/.git/*"
```

**Search by file content (ripgrep):**

```bash
rg "pattern" "/path/to/search"
```

With exclusions:

```bash
rg "pattern" "/path/to/search" --glob '!node_modules' --glob '!.git'
```

Search only specific file types:

```bash
rg "pattern" "/path/to/search" --type py
rg "pattern" "/path/to/search" --glob '*.ts'
```

List only matching filenames (no content):

```bash
rg -l "pattern" "/path/to/search"
```

---

### 13. get_file_info

**MCP tool:** `get_file_info` -- Retrieve detailed metadata about a file or directory.

**Parameters:** `path` (required)

**Local command (macOS):**

```bash
stat -f "Name: %N
Size: %z bytes
Type: %HT
Permissions: %Sp
Created: %SB
Modified: %Sm
Accessed: %Sa
Device: %Sd" "/path/to/file"
```

**Local command (Linux):**

```bash
stat --printf="Name: %n\nSize: %s bytes\nType: %F\nPermissions: %A\nCreated: %w\nModified: %y\nAccessed: %x\nDevice: %D\n" "/path/to/file"
```

Quick summary (both platforms):

```bash
stat "/path/to/file"
file "/path/to/file"
```

---

### 14. list_allowed_directories

**MCP tool:** `list_allowed_directories` -- Returns the list of directories the server is allowed to access.

**Parameters:** none

**Local equivalent:**

There is no sandbox enforced locally. The equivalent is checking which directories the current user can access.

```bash
# Show home directory and common workspace paths
echo "Home: $HOME"
echo "Current: $(pwd)"
```

To check read/write access on a specific path:

```bash
[ -r "/path/to/dir" ] && echo "Readable" || echo "Not readable"
[ -w "/path/to/dir" ] && echo "Writable" || echo "Not writable"
```

To list all mounted filesystems:

```bash
df -h
```

---

## Workflow Examples

### Workflow 1: Scaffold a new project directory and populate files

```bash
# Create the project structure
mkdir -p ~/Projects/my-app/{src,tests,docs,config}

# Verify the structure
tree -L 2 ~/Projects/my-app

# Write an initial config file
cat << 'EOF' > ~/Projects/my-app/config/settings.json
{
  "app_name": "my-app",
  "version": "0.1.0",
  "debug": true
}
EOF

# Write a placeholder source file
cat << 'EOF' > ~/Projects/my-app/src/main.py
def main():
    print("Hello, world!")

if __name__ == "__main__":
    main()
EOF

# Confirm all files are in place
tree ~/Projects/my-app
```

### Workflow 2: Search for a pattern across a codebase and batch-edit matches

```bash
# Find all Python files containing "deprecated_function"
rg -l "deprecated_function" ~/Projects/my-app --type py

# Preview what the replacement would look like (dry run)
for f in $(rg -l "deprecated_function" ~/Projects/my-app --type py); do
  echo "=== $f ==="
  sed 's/deprecated_function/new_function/g' "$f" | head -5
done

# Apply the replacement across all matching files (macOS)
for f in $(rg -l "deprecated_function" ~/Projects/my-app --type py); do
  sed -i '' 's/deprecated_function/new_function/g' "$f"
done

# Verify no occurrences remain
rg "deprecated_function" ~/Projects/my-app --type py || echo "All replaced."
```

### Workflow 3: Audit a directory -- list large files and inspect metadata

```bash
# List all files in the directory with sizes, sorted largest first
ls -lhS ~/Projects/my-app/

# Find files larger than 1 MB anywhere under the project
find ~/Projects/my-app -type f -size +1M -exec ls -lh {} \;

# Get detailed metadata on a suspicious file
stat ~/Projects/my-app/data/large-dump.csv
file ~/Projects/my-app/data/large-dump.csv

# Check total disk usage of the project
du -sh ~/Projects/my-app
du -sh ~/Projects/my-app/*
```

### Workflow 4: Reorganize files -- move, rename, and verify

```bash
# See current layout
tree -L 2 ~/Projects/my-app

# Create a new subdirectory for utilities
mkdir -p ~/Projects/my-app/src/utils

# Move helper files into the utils directory
mv ~/Projects/my-app/src/helpers.py ~/Projects/my-app/src/utils/helpers.py
mv ~/Projects/my-app/src/validators.py ~/Projects/my-app/src/utils/validators.py

# Rename a file
mv ~/Projects/my-app/src/utils/helpers.py ~/Projects/my-app/src/utils/common.py

# Verify the new structure
tree ~/Projects/my-app/src

# Update imports in all Python files that referenced the old paths
rg -l "from helpers import" ~/Projects/my-app/src --type py | while read f; do
  sed -i '' 's/from helpers import/from utils.common import/g' "$f"
done
```

### Workflow 5: Read and compare multiple configuration files

```bash
# List all JSON config files in the project
find ~/Projects/my-app -name "*.json" -type f

# Read them all with headers
for f in $(find ~/Projects/my-app -name "*.json" -type f); do
  echo "=========================================="
  echo "FILE: $f"
  echo "SIZE: $(stat -f '%z bytes' "$f" 2>/dev/null || stat --printf='%s bytes' "$f" 2>/dev/null)"
  echo "=========================================="
  cat "$f"
  echo ""
done

# Search for a specific key across all config files
rg '"debug"' ~/Projects/my-app --glob '*.json'

# Check which configs have a "version" field and extract its value
rg '"version"' ~/Projects/my-app --glob '*.json' -C 0
```

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `rg: command not found` | ripgrep not installed | `brew install ripgrep` (macOS) or `apt install ripgrep` (Linux) |
| `tree: command not found` | tree not installed | `brew install tree` (macOS) or `apt install tree` (Linux) |
| `sed: invalid command code` on macOS | macOS `sed` requires `''` after `-i` | Use `sed -i '' 's/...'` on macOS |
| `sed` not matching multiline content | `sed` operates line-by-line by default | Use `perl -0pe 's/old/new/gs'` for multiline, or split into line-level patterns |
| `Permission denied` on write/move | Insufficient file permissions | Check with `ls -la`; fix with `chmod` or run with elevated privileges |
| `find` returns too many results | No exclusions set | Add `-not -path "*/node_modules/*"` and similar filters |
| `stat` format flags differ across OS | macOS uses `-f`, Linux uses `--printf` | Use the platform-specific format strings shown in Operation 13 |
| `base64` output has line breaks | Default behavior on some systems | Use `base64 -w 0` (Linux) to disable wrapping |

## Update Procedure

These operations use standard POSIX utilities and coreutils. They do not require version tracking against an upstream MCP server. However, if the `official-servers/filesystem` MCP server adds new tools:

1. Check the upstream tool list at `https://github.com/modelcontextprotocol/servers/tree/main/src/filesystem`
2. Compare against the 14 operations documented above
3. Map any new tool to its local bash equivalent
4. Add a new `### N. tool_name` section under **Operations**
5. Update the tool count in the **Overview** section
6. Update `phonebook-index.json` if the manifest is being maintained
