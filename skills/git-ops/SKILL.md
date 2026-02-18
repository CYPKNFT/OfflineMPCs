---
name: git-ops
description: Use for all git operations including repository management, version control, diffs, staging, commits, branches, and log inspection. Also covers basic GitHub-like operations (commit history, branching, diffing) that can be done locally via the git CLI. For full GitHub platform features (issues, pull requests, code review, webhooks, CI/CD), see the FUTURE section on Gitea integration.
converted_from: https://github.com/modelcontextprotocol/servers (official-servers/git — 12 tools), https://github.com/github/github-mcp-server (github-mcp — 82 tools, FUTURE)
local_dependencies: git, rg
offline: true
---

# Git Operations

## Overview

This skill provides local git CLI equivalents for all 12 tools from the official MCP `git` server. Every operation runs entirely offline using the `git` binary already installed on the system.

For full GitHub-like platform features (issues, pull requests, code review, CI/CD pipelines, webhooks, security scanning, project boards), a self-hosted Gitea/Forgejo instance needs to be deployed. Those 82 tools from `github-mcp` are catalogued in the **FUTURE** section at the bottom of this document and are marked as **NOT YET AVAILABLE**.

## Dependencies

| Dependency | Purpose | Check |
|------------|---------|-------|
| `git` | All version control operations | `git --version` |
| `rg` (ripgrep) | Fast content search within repositories | `rg --version` |

Both are expected to be pre-installed. No network access is required for any operation in this skill.

## Operations

### 1. git_status

**MCP tool:** `git_status(repo_path)`
**Description:** Shows the working tree status of a git repository.

```bash
git -C <repo_path> status
```

**Variants:**
```bash
# Short format
git -C <repo_path> status --short

# Show branch tracking info
git -C <repo_path> status --branch --short

# Show ignored files as well
git -C <repo_path> status --ignored
```

---

### 2. git_diff_unstaged

**MCP tool:** `git_diff_unstaged(repo_path)`
**Description:** Shows changes in the working directory that are not yet staged.

```bash
git -C <repo_path> diff
```

**Variants:**
```bash
# Show only file names
git -C <repo_path> diff --name-only

# Show stat summary (insertions/deletions per file)
git -C <repo_path> diff --stat

# Diff a specific file
git -C <repo_path> diff -- <file_path>

# Word-level diff (useful for prose)
git -C <repo_path> diff --word-diff
```

---

### 3. git_diff_staged

**MCP tool:** `git_diff_staged(repo_path)`
**Description:** Shows changes that are staged for commit.

```bash
git -C <repo_path> diff --cached
```

**Variants:**
```bash
# Show only file names of staged changes
git -C <repo_path> diff --cached --name-only

# Stat summary of staged changes
git -C <repo_path> diff --cached --stat

# Staged diff for a specific file
git -C <repo_path> diff --cached -- <file_path>
```

---

### 4. git_diff

**MCP tool:** `git_diff(repo_path, target)`
**Description:** Shows differences between branches or commits.

```bash
# Diff current HEAD against a branch or commit
git -C <repo_path> diff <target>

# Diff between two refs (three-dot shows changes since divergence)
git -C <repo_path> diff <ref1>...<ref2>

# Two-dot diff (direct comparison)
git -C <repo_path> diff <ref1>..<ref2>
```

**Variants:**
```bash
# File names only
git -C <repo_path> diff --name-only <target>

# Stat summary between branches
git -C <repo_path> diff --stat <ref1>..<ref2>

# Diff a specific file between branches
git -C <repo_path> diff <ref1>..<ref2> -- <file_path>
```

---

### 5. git_commit

**MCP tool:** `git_commit(repo_path, message)`
**Description:** Records changes to the repository. Commits currently staged changes.

```bash
git -C <repo_path> commit -m "<message>"
```

**Variants:**
```bash
# Multi-line commit message via heredoc
git -C <repo_path> commit -m "$(cat <<'EOF'
Subject line

Body of the commit message.
EOF
)"

# Amend the last commit (use with caution)
git -C <repo_path> commit --amend -m "<new_message>"

# Commit with author override
git -C <repo_path> commit -m "<message>" --author="Name <email>"

# Stage all tracked modified files and commit in one step
git -C <repo_path> commit -a -m "<message>"
```

**Important:** Always stage changes with `git_add` before committing. The `commit` command only records what is in the staging area.

---

### 6. git_add

**MCP tool:** `git_add(repo_path, files)`
**Description:** Adds file contents to the staging area.

```bash
# Stage specific files
git -C <repo_path> add <file1> <file2> ...

# Stage all changes (tracked and untracked)
git -C <repo_path> add -A

# Stage all changes in current directory
git -C <repo_path> add .
```

**Variants:**
```bash
# Stage only tracked files (no new files)
git -C <repo_path> add -u

# Stage with dry-run (show what would be added)
git -C <repo_path> add --dry-run <file_or_pattern>

# Stage by glob pattern
git -C <repo_path> add '*.py'
```

**Caution:** Prefer staging specific files by name over `git add -A` or `git add .` to avoid accidentally staging sensitive files (`.env`, credentials, large binaries).

---

### 7. git_reset

**MCP tool:** `git_reset(repo_path)`
**Description:** Unstages all staged changes.

```bash
git -C <repo_path> reset
```

**Variants:**
```bash
# Unstage a specific file
git -C <repo_path> reset -- <file_path>

# Unstage and discard changes (DESTRUCTIVE — use with caution)
git -C <repo_path> reset --hard

# Reset to a specific commit (keeps changes unstaged)
git -C <repo_path> reset <commit_hash>
```

**Warning:** `git reset --hard` is destructive and cannot be undone for uncommitted changes. Use plain `git reset` (mixed mode) to safely unstage.

---

### 8. git_log

**MCP tool:** `git_log(repo_path, max_count=10)`
**Description:** Shows the commit logs.

```bash
git -C <repo_path> log -n <max_count>
```

**Variants:**
```bash
# One-line format
git -C <repo_path> log --oneline -n <max_count>

# With graph visualization
git -C <repo_path> log --oneline --graph --all -n <max_count>

# Log for a specific file
git -C <repo_path> log -n <max_count> -- <file_path>

# Log with diff (patch)
git -C <repo_path> log -p -n <max_count>

# Log with stat summary
git -C <repo_path> log --stat -n <max_count>

# Custom format
git -C <repo_path> log --format="%h %an %s" -n <max_count>

# Log since a date
git -C <repo_path> log --since="2025-01-01" -n <max_count>
```

---

### 9. git_create_branch

**MCP tool:** `git_create_branch(repo_path, branch_name, base_branch=None)`
**Description:** Creates a new branch from an optional base branch.

```bash
# Create from current HEAD
git -C <repo_path> branch <branch_name>

# Create from a specific base branch
git -C <repo_path> branch <branch_name> <base_branch>

# Create and switch to the new branch
git -C <repo_path> checkout -b <branch_name>

# Create from a base and switch
git -C <repo_path> checkout -b <branch_name> <base_branch>
```

**Variants:**
```bash
# Using the newer `switch` command
git -C <repo_path> switch -c <branch_name>
git -C <repo_path> switch -c <branch_name> <base_branch>
```

---

### 10. git_checkout

**MCP tool:** `git_checkout(repo_path, branch_name)`
**Description:** Switches branches.

```bash
git -C <repo_path> checkout <branch_name>
```

**Variants:**
```bash
# Using the newer `switch` command (preferred for branch switching)
git -C <repo_path> switch <branch_name>

# Checkout a specific commit (detached HEAD)
git -C <repo_path> checkout <commit_hash>

# Checkout a file from another branch (does not switch branches)
git -C <repo_path> checkout <branch_name> -- <file_path>
```

---

### 11. git_show

**MCP tool:** `git_show(repo_path, revision)`
**Description:** Shows the contents of a commit.

```bash
git -C <repo_path> show <revision>
```

**Variants:**
```bash
# Show only the stat summary
git -C <repo_path> show --stat <revision>

# Show a specific file at a revision
git -C <repo_path> show <revision>:<file_path>

# Show only the commit message (no diff)
git -C <repo_path> show --no-patch <revision>

# Show names of changed files only
git -C <repo_path> show --name-only <revision>
```

---

### 12. git_branch

**MCP tool:** `git_branch(repo_path, all=False)`
**Description:** Lists all local branches. Use the `all` flag to include remote-tracking branches.

```bash
# List local branches
git -C <repo_path> branch

# List all branches (local + remote-tracking)
git -C <repo_path> branch -a
```

**Variants:**
```bash
# List with last commit info
git -C <repo_path> branch -v

# List verbose with upstream tracking
git -C <repo_path> branch -vv

# List only remote-tracking branches
git -C <repo_path> branch -r

# Delete a branch (safe — refuses if unmerged)
git -C <repo_path> branch -d <branch_name>

# Force-delete a branch (DESTRUCTIVE)
git -C <repo_path> branch -D <branch_name>

# Rename current branch
git -C <repo_path> branch -m <new_name>

# List branches containing a specific commit
git -C <repo_path> branch --contains <commit_hash>
```

---

## Supplemental Operations (Not in MCP, but commonly needed)

These are additional `git` operations that go beyond the 12 MCP tools but are frequently needed in practice:

### git merge

```bash
# Merge a branch into the current branch
git -C <repo_path> merge <branch_name>

# Merge with no fast-forward (always create a merge commit)
git -C <repo_path> merge --no-ff <branch_name>

# Abort a merge in progress
git -C <repo_path> merge --abort
```

### git stash

```bash
# Stash current changes
git -C <repo_path> stash

# Stash with a description
git -C <repo_path> stash push -m "<description>"

# List stashes
git -C <repo_path> stash list

# Apply most recent stash (keep in stash list)
git -C <repo_path> stash apply

# Pop most recent stash (remove from stash list)
git -C <repo_path> stash pop

# Drop a stash
git -C <repo_path> stash drop stash@{<n>}
```

### git tag

```bash
# List tags
git -C <repo_path> tag

# Create a lightweight tag
git -C <repo_path> tag <tag_name>

# Create an annotated tag
git -C <repo_path> tag -a <tag_name> -m "<message>"

# Tag a specific commit
git -C <repo_path> tag -a <tag_name> <commit_hash> -m "<message>"

# Delete a tag
git -C <repo_path> tag -d <tag_name>
```

### git init

```bash
# Initialize a new repository
git init <repo_path>

# Initialize with a specific default branch name
git init -b main <repo_path>
```

### Content search with rg (ripgrep)

```bash
# Search for a pattern in a repo
rg "<pattern>" <repo_path>

# Search specific file types
rg "<pattern>" <repo_path> --type py

# Search with context lines
rg -C 3 "<pattern>" <repo_path>

# Search for file names matching a glob
rg --files <repo_path> --glob '*.rs'
```

---

## FUTURE --- Gitea Integration (Not Yet Deployed)

The following 82 tools from `github-mcp` require a GitHub-compatible API server. When a self-hosted **Gitea** (or Forgejo) instance is deployed, these tools can be converted to use the Gitea API (which is largely GitHub-compatible).

**Status: NOT YET AVAILABLE** --- requires deploying Gitea/Forgejo as a local service.

### User and Team Management (3 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_me` | Get details of the authenticated user | NOT YET AVAILABLE |
| `get_teams` | Get teams for the authenticated user | NOT YET AVAILABLE |
| `get_team_members` | Get members of a specific team | NOT YET AVAILABLE |

### Toolset Management (3 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `enable_toolset` | Enable a toolset by name | NOT YET AVAILABLE |
| `list_available_toolsets` | List all available toolsets | NOT YET AVAILABLE |
| `get_toolset_tools` | Get tools in a specific toolset | NOT YET AVAILABLE |

### Repository Management (11 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_commit` | Get details of a specific commit | NOT YET AVAILABLE (local: `git show`) |
| `list_commits` | List commits in a repository | NOT YET AVAILABLE (local: `git log`) |
| `list_branches` | List branches in a repository | NOT YET AVAILABLE (local: `git branch`) |
| `create_or_update_file` | Create or update a file via API | NOT YET AVAILABLE |
| `create_repository` | Create a new repository | NOT YET AVAILABLE |
| `get_file_contents` | Get file contents via API | NOT YET AVAILABLE |
| `fork_repository` | Fork a repository | NOT YET AVAILABLE |
| `delete_file` | Delete a file via API | NOT YET AVAILABLE |
| `create_branch` | Create a new branch via API | NOT YET AVAILABLE (local: `git branch`) |
| `push_files` | Push multiple files in a single commit | NOT YET AVAILABLE |
| `get_repository_tree` | Get the file tree of a repository | NOT YET AVAILABLE |

### Tags and Releases (5 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_tags` | List tags in a repository | NOT YET AVAILABLE (local: `git tag`) |
| `get_tag` | Get details of a specific tag | NOT YET AVAILABLE (local: `git show <tag>`) |
| `list_releases` | List releases in a repository | NOT YET AVAILABLE |
| `get_latest_release` | Get the latest release | NOT YET AVAILABLE |
| `get_release_by_tag` | Get a release by tag name | NOT YET AVAILABLE |

### Stars and Discovery (4 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_starred_repositories` | List starred repositories | NOT YET AVAILABLE |
| `star_repository` | Star a repository | NOT YET AVAILABLE |
| `unstar_repository` | Unstar a repository | NOT YET AVAILABLE |
| `search_repositories` | Search for repositories | NOT YET AVAILABLE |

### Code and User Search (3 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `search_code` | Search code across repositories | NOT YET AVAILABLE |
| `search_users` | Search for users | NOT YET AVAILABLE |
| `search_orgs` | Search for organizations | NOT YET AVAILABLE |

### Issues (8 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `issue_read` | Get details of a specific issue | NOT YET AVAILABLE |
| `list_issues` | List issues with filtering | NOT YET AVAILABLE |
| `list_issue_types` | List issue types for a repository | NOT YET AVAILABLE |
| `add_issue_comment` | Add a comment to an issue | NOT YET AVAILABLE |
| `sub_issue_write` | Manage sub-issues on a parent issue | NOT YET AVAILABLE |
| `search_issues` | Search issues across repositories | NOT YET AVAILABLE |
| `issue_write` | Create or update an issue | NOT YET AVAILABLE |
| `assign_copilot_to_issue` | Assign Copilot to an issue | NOT YET AVAILABLE (GitHub-specific) |

### Pull Requests (9 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `pull_request_read` | Get details of a pull request | NOT YET AVAILABLE |
| `create_pull_request` | Create a new pull request | NOT YET AVAILABLE |
| `update_pull_request` | Update a pull request | NOT YET AVAILABLE |
| `list_pull_requests` | List pull requests | NOT YET AVAILABLE |
| `merge_pull_request` | Merge a pull request | NOT YET AVAILABLE |
| `search_pull_requests` | Search pull requests | NOT YET AVAILABLE |
| `update_pull_request_branch` | Update PR branch with base changes | NOT YET AVAILABLE |
| `pull_request_review_write` | Create a review on a PR | NOT YET AVAILABLE |
| `add_comment_to_pending_review` | Add comment to pending review | NOT YET AVAILABLE |

### Pull Request Comments (2 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `add_reply_to_pull_request_comment` | Reply to a review comment | NOT YET AVAILABLE |
| `request_copilot_review` | Request Copilot review on PR | NOT YET AVAILABLE (GitHub-specific) |

### Discussions (4 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_discussions` | List discussions in a repository | NOT YET AVAILABLE |
| `get_discussion` | Get a specific discussion | NOT YET AVAILABLE |
| `get_discussion_comments` | Get comments for a discussion | NOT YET AVAILABLE |
| `list_discussion_categories` | List discussion categories | NOT YET AVAILABLE |

### Notifications (5 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_notifications` | List notifications | NOT YET AVAILABLE |
| `dismiss_notification` | Mark a notification as read | NOT YET AVAILABLE |
| `mark_all_notifications_read` | Mark all notifications as read | NOT YET AVAILABLE |
| `get_notification_details` | Get notification details | NOT YET AVAILABLE |
| `manage_notification_subscription` | Manage thread subscription | NOT YET AVAILABLE |

### Repository Notifications (1 tool)

| Tool | Description | Status |
|------|-------------|--------|
| `manage_repository_notification_subscription` | Manage repo notification subscription | NOT YET AVAILABLE |

### Gists (4 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_gists` | List gists for the authenticated user | NOT YET AVAILABLE |
| `get_gist` | Get a specific gist | NOT YET AVAILABLE |
| `create_gist` | Create a new gist | NOT YET AVAILABLE |
| `update_gist` | Update an existing gist | NOT YET AVAILABLE |

### Labels (3 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_label` | Get a specific label | NOT YET AVAILABLE |
| `list_label` | List labels in a repository | NOT YET AVAILABLE |
| `label_write` | Create or update a label | NOT YET AVAILABLE |

### Projects (3 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `projects_list` | List projects (V2) | NOT YET AVAILABLE |
| `projects_get` | Get a specific project | NOT YET AVAILABLE |
| `projects_write` | Create or update a project | NOT YET AVAILABLE |

### CI/CD --- Actions and Workflows (4 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `actions_list` | List workflow runs | NOT YET AVAILABLE |
| `actions_get` | Get workflow run details | NOT YET AVAILABLE |
| `actions_run_trigger` | Trigger a workflow run | NOT YET AVAILABLE |
| `get_job_logs` | Get logs for a workflow job | NOT YET AVAILABLE |

### Security --- Code Scanning (2 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_code_scanning_alert` | Get a code scanning alert | NOT YET AVAILABLE |
| `list_code_scanning_alerts` | List code scanning alerts | NOT YET AVAILABLE |

### Security --- Dependabot (2 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_dependabot_alert` | Get a Dependabot alert | NOT YET AVAILABLE |
| `list_dependabot_alerts` | List Dependabot alerts | NOT YET AVAILABLE |

### Security --- Secret Scanning (2 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `get_secret_scanning_alert` | Get a secret scanning alert | NOT YET AVAILABLE |
| `list_secret_scanning_alerts` | List secret scanning alerts | NOT YET AVAILABLE |

### Security --- Advisories (4 tools)

| Tool | Description | Status |
|------|-------------|--------|
| `list_global_security_advisories` | List global security advisories | NOT YET AVAILABLE |
| `list_repository_security_advisories` | List repo security advisories | NOT YET AVAILABLE |
| `get_global_security_advisory` | Get a global advisory by GHSA ID | NOT YET AVAILABLE |
| `list_org_repository_security_advisories` | List org repo advisories | NOT YET AVAILABLE |

---

## Workflow Examples

### 1. Feature Branch Workflow

Create a feature branch, make changes, and commit:

```bash
# Start from main
git -C /path/to/repo checkout main

# Create and switch to feature branch
git -C /path/to/repo checkout -b feature/add-auth

# ... make changes ...

# Check what changed
git -C /path/to/repo status --short
git -C /path/to/repo diff

# Stage specific files
git -C /path/to/repo add src/auth.py src/config.py

# Verify staged changes
git -C /path/to/repo diff --cached

# Commit
git -C /path/to/repo commit -m "Add authentication module with JWT support"

# Verify
git -C /path/to/repo log --oneline -n 5
```

### 2. Reviewing Changes Before Commit

Inspect and selectively stage changes:

```bash
# See overall status
git -C /path/to/repo status

# Review unstaged changes
git -C /path/to/repo diff

# Review changes file by file
git -C /path/to/repo diff -- src/models.py
git -C /path/to/repo diff -- src/views.py

# Stage only the files you want
git -C /path/to/repo add src/models.py

# Confirm what is staged vs unstaged
git -C /path/to/repo diff --cached --stat
git -C /path/to/repo diff --stat

# Commit staged changes only
git -C /path/to/repo commit -m "Update data models for new schema"
```

### 3. Comparing Branches

Understand what diverged between two branches:

```bash
# See commits on feature not yet in main
git -C /path/to/repo log main..feature/refactor --oneline

# See the actual code diff
git -C /path/to/repo diff main...feature/refactor

# See only which files changed
git -C /path/to/repo diff main...feature/refactor --name-only

# See stat summary
git -C /path/to/repo diff main...feature/refactor --stat
```

### 4. Investigating a Specific Commit

Drill into what a commit changed:

```bash
# Find the commit
git -C /path/to/repo log --oneline --all -n 20

# Show full commit details and diff
git -C /path/to/repo show abc1234

# Show only the stat
git -C /path/to/repo show --stat abc1234

# Show a specific file at that commit
git -C /path/to/repo show abc1234:src/main.py

# Search commit messages
git -C /path/to/repo log --grep="fix" --oneline -n 10
```

### 5. Undo and Recovery

Common undo scenarios:

```bash
# Unstage everything (keep working directory changes)
git -C /path/to/repo reset

# Unstage a specific file
git -C /path/to/repo reset -- src/temp.py

# Discard unstaged changes to a specific file (DESTRUCTIVE)
git -C /path/to/repo checkout -- src/temp.py

# Stash changes temporarily
git -C /path/to/repo stash push -m "WIP: halfway through refactor"

# List stashes
git -C /path/to/repo stash list

# Restore stashed changes
git -C /path/to/repo stash pop
```

---

## Troubleshooting

### "fatal: not a git repository"
The `repo_path` does not point to a git repository. Verify with:
```bash
ls -la <repo_path>/.git
```
If missing, either navigate to the correct path or initialize with `git init`.

### "pathspec did not match any file(s)"
The file you are trying to add or checkout does not exist at that path. Check with:
```bash
git -C <repo_path> status
ls <repo_path>/<file_path>
```

### "your branch is ahead of origin"
Local commits exist that have not been pushed. This is normal for offline work. When a remote is available:
```bash
git -C <repo_path> push origin <branch_name>
```

### Merge conflicts
When a merge produces conflicts:
```bash
# See which files conflict
git -C <repo_path> status

# After resolving conflicts in the files, stage them
git -C <repo_path> add <resolved_file>

# Complete the merge
git -C <repo_path> commit -m "Merge branch 'feature' into main"

# Or abort the merge entirely
git -C <repo_path> merge --abort
```

### Detached HEAD state
You checked out a commit instead of a branch:
```bash
# See where you are
git -C <repo_path> log --oneline -1

# Return to a branch
git -C <repo_path> checkout main

# Or create a branch at this point
git -C <repo_path> checkout -b new-branch-name
```

### Large diffs overwhelming output
Use `--stat` for summaries instead of full diffs:
```bash
git -C <repo_path> diff --stat <target>
git -C <repo_path> show --stat <revision>
```

---

## Update Procedure

This skill wraps the local `git` CLI and requires no server or container updates.

1. **git itself:** Update via system package manager (`brew upgrade git` on macOS).
2. **ripgrep:** Update via system package manager (`brew upgrade ripgrep` on macOS).
3. **This skill file:** Update when:
   - New tools are added to the official MCP `git` server upstream.
   - Gitea/Forgejo is deployed (move tools from FUTURE to active operations).
   - New workflow patterns are identified.

**Gitea deployment checklist** (for when the FUTURE section becomes active):
- [ ] Deploy Gitea or Forgejo (Docker or native)
- [ ] Configure API token for authenticated access
- [ ] Map each github-mcp tool to the equivalent Gitea API endpoint
- [ ] Create a `gitea-ops` skill or extend this skill with Gitea operations
- [ ] Test all converted endpoints against the local Gitea instance
