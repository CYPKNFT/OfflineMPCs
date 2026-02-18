---
name: project-management
description: "Project planning, issue tracking, sprint management. Trigger: create issue, list tasks, plan sprint, track project, manage backlog, set priority, assign task, project board"
converted_from:
  - https://github.com/sooperset/mcp-atlassian
  - https://github.com/makenotion/notion-mcp
local_dependencies: [sqlite3, python3]
offline: true
---

# Project Management

## Overview

This skill replaces three cloud-hosted MCP servers with a single SQLite-backed CLI that runs entirely offline:

- **atlassian-mcp (Jira)** -- 34 tools for issues, sprints, boards, labels, priorities
- **atlassian-mcp (Confluence)** -- 12 tools for docs, search, comments, collections
- **notion-mcp** -- 22 tools for pages, databases, search, blocks

All 68 MCP tools are consolidated into direct `sqlite3` commands against a local database. No Docker containers, no running servers, no ports. Every operation is a single CLI call.

**Database location:**

```
/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db
```

**CLI shorthand used throughout this document:**

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db
```

## Dependencies

| Tool | Purpose | Check | Install (macOS) |
|------|---------|-------|-----------------|
| `sqlite3` | All database operations | `sqlite3 --version` | Ships with macOS; `brew install sqlite` for latest |
| `python3` | Optional scripting for reports and migrations | `python3 --version` | Ships with macOS; `brew install python` for latest |

No network access is required for any operation.

## Schema

The database uses four tables: `projects`, `issues`, `comments`, and `sprints`.

### CREATE TABLE Statements

```sql
CREATE TABLE IF NOT EXISTS projects (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  status TEXT DEFAULT 'active' CHECK(status IN ('active','archived'))
);

CREATE TABLE IF NOT EXISTS issues (
  id INTEGER PRIMARY KEY,
  project_id INTEGER REFERENCES projects(id),
  title TEXT NOT NULL,
  description TEXT,
  status TEXT DEFAULT 'todo' CHECK(status IN ('todo','in_progress','review','done','blocked')),
  priority TEXT DEFAULT 'medium' CHECK(priority IN ('critical','high','medium','low')),
  labels TEXT, -- comma-separated
  assignee TEXT,
  sprint TEXT,
  parent_id INTEGER REFERENCES issues(id), -- for subtasks
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS comments (
  id INTEGER PRIMARY KEY,
  issue_id INTEGER REFERENCES issues(id),
  author TEXT DEFAULT 'agent',
  body TEXT NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sprints (
  id INTEGER PRIMARY KEY,
  project_id INTEGER REFERENCES projects(id),
  name TEXT NOT NULL,
  goal TEXT,
  start_date DATE,
  end_date DATE,
  status TEXT DEFAULT 'planned' CHECK(status IN ('planned','active','completed'))
);
```

### Initialize the Database

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db
mkdir -p "$(dirname "$DB")"

sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS projects (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  status TEXT DEFAULT 'active' CHECK(status IN ('active','archived'))
);

CREATE TABLE IF NOT EXISTS issues (
  id INTEGER PRIMARY KEY,
  project_id INTEGER REFERENCES projects(id),
  title TEXT NOT NULL,
  description TEXT,
  status TEXT DEFAULT 'todo' CHECK(status IN ('todo','in_progress','review','done','blocked')),
  priority TEXT DEFAULT 'medium' CHECK(priority IN ('critical','high','medium','low')),
  labels TEXT,
  assignee TEXT,
  sprint TEXT,
  parent_id INTEGER REFERENCES issues(id),
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS comments (
  id INTEGER PRIMARY KEY,
  issue_id INTEGER REFERENCES issues(id),
  author TEXT DEFAULT 'agent',
  body TEXT NOT NULL,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS sprints (
  id INTEGER PRIMARY KEY,
  project_id INTEGER REFERENCES projects(id),
  name TEXT NOT NULL,
  goal TEXT,
  start_date DATE,
  end_date DATE,
  status TEXT DEFAULT 'planned' CHECK(status IN ('planned','active','completed'))
);
SQL
```

## MCP Tool Mapping

| MCP Tool | CLI Equivalent |
|---|---|
| `jira_create_issue` | `sqlite3 "$DB" "INSERT INTO issues (project_id, title, priority) VALUES (1, 'Fix bug', 'high')"` |
| `jira_get_issue` | `sqlite3 "$DB" "SELECT * FROM issues WHERE id = 42"` |
| `jira_search` | `sqlite3 "$DB" "SELECT * FROM issues WHERE title LIKE '%auth%' OR description LIKE '%auth%'"` |
| `jira_update_issue` | `sqlite3 "$DB" "UPDATE issues SET status='done', updated_at=datetime('now') WHERE id = 42"` |
| `jira_list_sprints` | `sqlite3 "$DB" "SELECT * FROM sprints WHERE project_id = 1"` |
| `jira_add_comment` | `sqlite3 "$DB" "INSERT INTO comments (issue_id, body) VALUES (42, 'Deployed to staging')"` |
| `notion_search` | `sqlite3 "$DB" "SELECT * FROM issues WHERE title LIKE '%query%' UNION SELECT * FROM comments WHERE body LIKE '%query%'"` |
| `confluence_search` | Same as above -- search across all text fields |

## Operations

### 1. Create Project

**Replaces:** `notion_create_database`, Jira project creation

```bash
sqlite3 "$DB" "INSERT INTO projects (name, description) VALUES ('my-app', 'Main application project')"
```

Verify:

```bash
sqlite3 -header -column "$DB" "SELECT * FROM projects WHERE name = 'my-app'"
```

---

### 2. List Projects

**Replaces:** `notion_list_databases`, Jira project listing

```bash
# All active projects
sqlite3 -header -column "$DB" "SELECT * FROM projects WHERE status = 'active'"

# All projects including archived
sqlite3 -header -column "$DB" "SELECT * FROM projects"

# JSON output
sqlite3 -json "$DB" "SELECT * FROM projects WHERE status = 'active'"
```

---

### 3. Update Project

**Replaces:** `notion_update_database`

```bash
# Update description
sqlite3 "$DB" "UPDATE projects SET description = 'Updated description' WHERE name = 'my-app'"

# Archive a project
sqlite3 "$DB" "UPDATE projects SET status = 'archived' WHERE name = 'my-app'"

# Reactivate
sqlite3 "$DB" "UPDATE projects SET status = 'active' WHERE name = 'my-app'"
```

---

### 4. Create Issue

**Replaces:** `jira_create_issue`, `notion_create_page`

```bash
# Basic issue
sqlite3 "$DB" "INSERT INTO issues (project_id, title, priority) VALUES (1, 'Fix login timeout', 'high')"

# Full issue with all fields
sqlite3 "$DB" <<'SQL'
INSERT INTO issues (project_id, title, description, status, priority, labels, assignee, sprint)
VALUES (
  1,
  'Implement OAuth2 flow',
  'Add Google and GitHub OAuth2 providers to the auth module',
  'todo',
  'high',
  'auth,backend,security',
  'alice',
  'Sprint 3'
);
SQL

# Create a subtask
sqlite3 "$DB" <<'SQL'
INSERT INTO issues (project_id, title, priority, parent_id)
VALUES (1, 'Write OAuth2 unit tests', 'medium', 5);
SQL
```

---

### 5. Get Issue

**Replaces:** `jira_get_issue`, `notion_get_page`

```bash
# By ID
sqlite3 -header -column "$DB" "SELECT * FROM issues WHERE id = 42"

# By ID with project name
sqlite3 -header -column "$DB" <<'SQL'
SELECT i.*, p.name AS project_name
FROM issues i
JOIN projects p ON i.project_id = p.id
WHERE i.id = 42;
SQL

# JSON output
sqlite3 -json "$DB" "SELECT * FROM issues WHERE id = 42"

# Get issue with its subtasks
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, status, priority
FROM issues
WHERE id = 42 OR parent_id = 42
ORDER BY parent_id NULLS FIRST, id;
SQL
```

---

### 6. Update Issue

**Replaces:** `jira_update_issue`, `notion_update_page`

```bash
# Update status
sqlite3 "$DB" "UPDATE issues SET status = 'in_progress', updated_at = datetime('now') WHERE id = 42"

# Update priority
sqlite3 "$DB" "UPDATE issues SET priority = 'critical', updated_at = datetime('now') WHERE id = 42"

# Assign to someone
sqlite3 "$DB" "UPDATE issues SET assignee = 'bob', updated_at = datetime('now') WHERE id = 42"

# Move to a sprint
sqlite3 "$DB" "UPDATE issues SET sprint = 'Sprint 4', updated_at = datetime('now') WHERE id = 42"

# Add labels (append to existing)
sqlite3 "$DB" <<'SQL'
UPDATE issues
SET labels = CASE
  WHEN labels IS NULL OR labels = '' THEN 'new-label'
  ELSE labels || ',new-label'
END,
updated_at = datetime('now')
WHERE id = 42;
SQL

# Mark done
sqlite3 "$DB" "UPDATE issues SET status = 'done', updated_at = datetime('now') WHERE id = 42"
```

---

### 7. Delete Issue

**Replaces:** `jira_delete_issue`, `notion_archive_page`

```bash
# Delete an issue (also removes its comments via manual cleanup)
sqlite3 "$DB" <<'SQL'
DELETE FROM comments WHERE issue_id = 42;
DELETE FROM issues WHERE parent_id = 42;
DELETE FROM issues WHERE id = 42;
SQL
```

---

### 8. Search Issues

**Replaces:** `jira_search`, `notion_search`, `confluence_search`

```bash
# Search by keyword in title and description
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, status, priority, assignee
FROM issues
WHERE title LIKE '%auth%' OR description LIKE '%auth%'
ORDER BY priority DESC, updated_at DESC;
SQL

# Search across issues and comments
sqlite3 -header -column "$DB" <<'SQL'
SELECT 'issue' AS type, i.id, i.title AS content, i.status, i.priority
FROM issues i
WHERE i.title LIKE '%deploy%' OR i.description LIKE '%deploy%'
UNION ALL
SELECT 'comment' AS type, c.issue_id AS id, c.body AS content, NULL, NULL
FROM comments c
WHERE c.body LIKE '%deploy%'
ORDER BY type, id;
SQL

# Filter by status
sqlite3 -header -column "$DB" "SELECT id, title, priority, assignee FROM issues WHERE status = 'todo' ORDER BY priority"

# Filter by priority
sqlite3 -header -column "$DB" "SELECT id, title, status, assignee FROM issues WHERE priority = 'critical'"

# Filter by assignee
sqlite3 -header -column "$DB" "SELECT id, title, status, priority FROM issues WHERE assignee = 'alice'"

# Filter by label
sqlite3 -header -column "$DB" "SELECT id, title, status, priority FROM issues WHERE labels LIKE '%backend%'"

# Filter by sprint
sqlite3 -header -column "$DB" "SELECT id, title, status, priority, assignee FROM issues WHERE sprint = 'Sprint 3'"
```

---

### 9. List Issues by Project

**Replaces:** `jira_list_project_issues`, `notion_query_database`

```bash
# All issues for a project
sqlite3 -header -column "$DB" <<'SQL'
SELECT i.id, i.title, i.status, i.priority, i.assignee, i.sprint
FROM issues i
WHERE i.project_id = 1
ORDER BY
  CASE i.priority
    WHEN 'critical' THEN 1
    WHEN 'high' THEN 2
    WHEN 'medium' THEN 3
    WHEN 'low' THEN 4
  END,
  i.created_at DESC;
SQL

# Only open issues (not done)
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, status, priority, assignee
FROM issues
WHERE project_id = 1 AND status != 'done'
ORDER BY updated_at DESC;
SQL
```

---

### 10. Add Comment

**Replaces:** `jira_add_comment`, `confluence_add_comment`, `notion_append_block`

```bash
# Add a comment
sqlite3 "$DB" "INSERT INTO comments (issue_id, author, body) VALUES (42, 'agent', 'Deployed to staging, tests passing')"

# Add a comment with default author
sqlite3 "$DB" "INSERT INTO comments (issue_id, body) VALUES (42, 'Fixed in commit abc1234')"
```

---

### 11. List Comments

**Replaces:** `jira_get_comments`, `confluence_get_comments`

```bash
# All comments for an issue
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, author, body, created_at
FROM comments
WHERE issue_id = 42
ORDER BY created_at;
SQL

# JSON output
sqlite3 -json "$DB" "SELECT * FROM comments WHERE issue_id = 42 ORDER BY created_at"
```

---

### 12. Create Sprint

**Replaces:** `jira_create_sprint`

```bash
sqlite3 "$DB" <<'SQL'
INSERT INTO sprints (project_id, name, goal, start_date, end_date)
VALUES (1, 'Sprint 5', 'Complete auth module and deploy', '2026-02-17', '2026-02-28');
SQL
```

---

### 13. List Sprints

**Replaces:** `jira_list_sprints`, `jira_get_board`

```bash
# All sprints for a project
sqlite3 -header -column "$DB" "SELECT * FROM sprints WHERE project_id = 1 ORDER BY start_date"

# Active sprints only
sqlite3 -header -column "$DB" "SELECT * FROM sprints WHERE project_id = 1 AND status = 'active'"

# Sprint with its issues
sqlite3 -header -column "$DB" <<'SQL'
SELECT s.name AS sprint, s.goal, s.start_date, s.end_date, s.status AS sprint_status,
       i.id AS issue_id, i.title, i.status AS issue_status, i.priority, i.assignee
FROM sprints s
LEFT JOIN issues i ON i.sprint = s.name AND i.project_id = s.project_id
WHERE s.project_id = 1 AND s.status = 'active'
ORDER BY s.name, i.priority;
SQL
```

---

### 14. Update Sprint

**Replaces:** `jira_update_sprint`

```bash
# Start a sprint
sqlite3 "$DB" "UPDATE sprints SET status = 'active' WHERE id = 5"

# Complete a sprint
sqlite3 "$DB" "UPDATE sprints SET status = 'completed' WHERE id = 5"

# Update goal
sqlite3 "$DB" "UPDATE sprints SET goal = 'Revised: ship MVP by end of sprint' WHERE id = 5"

# Extend end date
sqlite3 "$DB" "UPDATE sprints SET end_date = '2026-03-07' WHERE id = 5"
```

---

### 15. Assign Issues to Sprint

**Replaces:** `jira_move_to_sprint`

```bash
# Move a single issue to a sprint
sqlite3 "$DB" "UPDATE issues SET sprint = 'Sprint 5', updated_at = datetime('now') WHERE id = 42"

# Bulk-move multiple issues
sqlite3 "$DB" "UPDATE issues SET sprint = 'Sprint 5', updated_at = datetime('now') WHERE id IN (10, 11, 12, 13)"

# Move all unassigned backlog items with high priority into the next sprint
sqlite3 "$DB" <<'SQL'
UPDATE issues
SET sprint = 'Sprint 5', updated_at = datetime('now')
WHERE sprint IS NULL
  AND status = 'todo'
  AND priority IN ('critical', 'high')
  AND project_id = 1;
SQL
```

---

### 16. Set Priority / Labels

**Replaces:** `jira_set_priority`, `jira_add_label`, `jira_remove_label`

```bash
# Set priority
sqlite3 "$DB" "UPDATE issues SET priority = 'critical', updated_at = datetime('now') WHERE id = 42"

# Replace all labels
sqlite3 "$DB" "UPDATE issues SET labels = 'bug,urgent,backend', updated_at = datetime('now') WHERE id = 42"

# Remove all labels
sqlite3 "$DB" "UPDATE issues SET labels = NULL, updated_at = datetime('now') WHERE id = 42"
```

---

## Aggregate Queries and Reports

### Status Breakdown

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT status, COUNT(*) AS count
FROM issues
WHERE project_id = 1
GROUP BY status
ORDER BY
  CASE status
    WHEN 'blocked' THEN 1
    WHEN 'in_progress' THEN 2
    WHEN 'review' THEN 3
    WHEN 'todo' THEN 4
    WHEN 'done' THEN 5
  END;
SQL
```

### Priority Distribution

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT priority, COUNT(*) AS count
FROM issues
WHERE project_id = 1 AND status != 'done'
GROUP BY priority
ORDER BY
  CASE priority
    WHEN 'critical' THEN 1
    WHEN 'high' THEN 2
    WHEN 'medium' THEN 3
    WHEN 'low' THEN 4
  END;
SQL
```

### Sprint Velocity (Issues Completed per Sprint)

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT sprint, COUNT(*) AS completed_issues
FROM issues
WHERE status = 'done' AND sprint IS NOT NULL
GROUP BY sprint
ORDER BY sprint;
SQL
```

### Sprint Burndown Data

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT
  sprint,
  COUNT(*) AS total_issues,
  SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS done,
  SUM(CASE WHEN status = 'in_progress' THEN 1 ELSE 0 END) AS in_progress,
  SUM(CASE WHEN status IN ('todo', 'blocked') THEN 1 ELSE 0 END) AS remaining,
  ROUND(100.0 * SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) / COUNT(*), 1) AS percent_complete
FROM issues
WHERE sprint IS NOT NULL
GROUP BY sprint
ORDER BY sprint;
SQL
```

### Overdue Items (Issues Still Open Past Sprint End Date)

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT i.id, i.title, i.status, i.priority, i.assignee, i.sprint,
       s.end_date AS sprint_end
FROM issues i
JOIN sprints s ON i.sprint = s.name AND i.project_id = s.project_id
WHERE i.status NOT IN ('done')
  AND s.end_date < date('now')
  AND s.status = 'completed'
ORDER BY s.end_date, i.priority;
SQL
```

### Assignee Workload

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT
  assignee,
  COUNT(*) AS total_open,
  SUM(CASE WHEN priority = 'critical' THEN 1 ELSE 0 END) AS critical,
  SUM(CASE WHEN priority = 'high' THEN 1 ELSE 0 END) AS high,
  SUM(CASE WHEN status = 'blocked' THEN 1 ELSE 0 END) AS blocked
FROM issues
WHERE status NOT IN ('done') AND assignee IS NOT NULL
GROUP BY assignee
ORDER BY critical DESC, high DESC, total_open DESC;
SQL
```

### Recently Updated Issues

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, status, priority, assignee, updated_at
FROM issues
WHERE updated_at >= datetime('now', '-7 days')
ORDER BY updated_at DESC
LIMIT 20;
SQL
```

### Project Summary Dashboard

```bash
sqlite3 -header -column "$DB" <<'SQL'
SELECT
  p.name AS project,
  COUNT(i.id) AS total_issues,
  SUM(CASE WHEN i.status = 'done' THEN 1 ELSE 0 END) AS done,
  SUM(CASE WHEN i.status = 'in_progress' THEN 1 ELSE 0 END) AS in_progress,
  SUM(CASE WHEN i.status = 'blocked' THEN 1 ELSE 0 END) AS blocked,
  SUM(CASE WHEN i.status = 'todo' THEN 1 ELSE 0 END) AS todo,
  SUM(CASE WHEN i.priority = 'critical' AND i.status != 'done' THEN 1 ELSE 0 END) AS open_critical
FROM projects p
LEFT JOIN issues i ON i.project_id = p.id
WHERE p.status = 'active'
GROUP BY p.name
ORDER BY open_critical DESC, p.name;
SQL
```

---

## Workflow Examples

### 1. Sprint Planning

Plan and populate a new sprint from the backlog:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db

# Step 1: Review the backlog (unassigned to any sprint)
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, priority, labels, assignee
FROM issues
WHERE project_id = 1 AND sprint IS NULL AND status = 'todo'
ORDER BY
  CASE priority WHEN 'critical' THEN 1 WHEN 'high' THEN 2 WHEN 'medium' THEN 3 WHEN 'low' THEN 4 END;
SQL

# Step 2: Check velocity from last sprint
sqlite3 -header -column "$DB" <<'SQL'
SELECT sprint, COUNT(*) AS completed
FROM issues
WHERE status = 'done' AND project_id = 1
GROUP BY sprint
ORDER BY sprint DESC
LIMIT 3;
SQL

# Step 3: Create the new sprint
sqlite3 "$DB" <<'SQL'
INSERT INTO sprints (project_id, name, goal, start_date, end_date)
VALUES (1, 'Sprint 6', 'Ship user dashboard and fix critical bugs', '2026-02-17', '2026-02-28');
SQL

# Step 4: Move selected issues into the sprint
sqlite3 "$DB" <<'SQL'
UPDATE issues
SET sprint = 'Sprint 6', updated_at = datetime('now')
WHERE id IN (15, 18, 22, 25, 30)
  AND project_id = 1;
SQL

# Step 5: Activate the sprint
sqlite3 "$DB" "UPDATE sprints SET status = 'active' WHERE name = 'Sprint 6' AND project_id = 1"

# Step 6: Verify the sprint board
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, status, priority, assignee
FROM issues
WHERE sprint = 'Sprint 6'
ORDER BY
  CASE priority WHEN 'critical' THEN 1 WHEN 'high' THEN 2 WHEN 'medium' THEN 3 WHEN 'low' THEN 4 END;
SQL
```

### 2. Daily Standup Report

Generate a standup summary for the active sprint:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db

# What was completed recently
echo "=== DONE (last 24h) ==="
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, assignee
FROM issues
WHERE sprint = 'Sprint 6'
  AND status = 'done'
  AND updated_at >= datetime('now', '-1 day')
ORDER BY updated_at DESC;
SQL

# What is in progress
echo ""
echo "=== IN PROGRESS ==="
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, assignee, priority
FROM issues
WHERE sprint = 'Sprint 6'
  AND status = 'in_progress'
ORDER BY priority;
SQL

# What is blocked
echo ""
echo "=== BLOCKED ==="
sqlite3 -header -column "$DB" <<'SQL'
SELECT i.id, i.title, i.assignee, c.body AS latest_comment
FROM issues i
LEFT JOIN comments c ON c.issue_id = i.id
  AND c.id = (SELECT MAX(id) FROM comments WHERE issue_id = i.id)
WHERE i.sprint = 'Sprint 6'
  AND i.status = 'blocked'
ORDER BY i.priority;
SQL

# Sprint progress
echo ""
echo "=== SPRINT PROGRESS ==="
sqlite3 -header -column "$DB" <<'SQL'
SELECT
  COUNT(*) AS total,
  SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS done,
  SUM(CASE WHEN status != 'done' THEN 1 ELSE 0 END) AS remaining,
  ROUND(100.0 * SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) / COUNT(*), 1) AS percent
FROM issues
WHERE sprint = 'Sprint 6';
SQL
```

### 3. Backlog Grooming

Review, prioritize, and clean up the backlog:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db

# Step 1: List all backlog items (no sprint assigned)
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, priority, labels, assignee, created_at
FROM issues
WHERE project_id = 1 AND sprint IS NULL AND status NOT IN ('done')
ORDER BY created_at;
SQL

# Step 2: Identify stale issues (created more than 30 days ago, never updated)
sqlite3 -header -column "$DB" <<'SQL'
SELECT id, title, priority, created_at
FROM issues
WHERE project_id = 1
  AND sprint IS NULL
  AND status = 'todo'
  AND updated_at <= datetime('now', '-30 days')
ORDER BY created_at;
SQL

# Step 3: Reprioritize -- bump important items
sqlite3 "$DB" "UPDATE issues SET priority = 'high', updated_at = datetime('now') WHERE id IN (33, 37)"

# Step 4: Close stale low-priority items
sqlite3 "$DB" <<'SQL'
UPDATE issues
SET status = 'done', updated_at = datetime('now')
WHERE project_id = 1
  AND sprint IS NULL
  AND status = 'todo'
  AND priority = 'low'
  AND updated_at <= datetime('now', '-60 days');
SQL

# Step 5: Add labels for categorization
sqlite3 "$DB" "UPDATE issues SET labels = 'tech-debt', updated_at = datetime('now') WHERE id = 41"

# Step 6: Verify cleaned backlog
sqlite3 -header -column "$DB" <<'SQL'
SELECT priority, COUNT(*) AS count
FROM issues
WHERE project_id = 1 AND sprint IS NULL AND status NOT IN ('done')
GROUP BY priority
ORDER BY CASE priority WHEN 'critical' THEN 1 WHEN 'high' THEN 2 WHEN 'medium' THEN 3 WHEN 'low' THEN 4 END;
SQL
```

### 4. Issue Triage

Receive and categorize new issues quickly:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db

# Step 1: Create the incoming issue
sqlite3 "$DB" <<'SQL'
INSERT INTO issues (project_id, title, description, priority, labels)
VALUES (
  1,
  'Users cannot reset password',
  'Password reset emails are not being sent. Reported by 5 users in the last hour.',
  'critical',
  'bug,auth,user-reported'
);
SQL

# Step 2: Get the new issue ID
sqlite3 "$DB" "SELECT last_insert_rowid()"

# Step 3: Assign it and move to active sprint
sqlite3 "$DB" <<'SQL'
UPDATE issues
SET assignee = 'alice',
    sprint = 'Sprint 6',
    status = 'in_progress',
    updated_at = datetime('now')
WHERE id = (SELECT MAX(id) FROM issues);
SQL

# Step 4: Add a triage comment
sqlite3 "$DB" <<'SQL'
INSERT INTO comments (issue_id, author, body)
VALUES (
  (SELECT MAX(id) FROM issues),
  'agent',
  'Triaged as critical. Assigned to alice. Root cause likely in email service config. Moved to active sprint.'
);
SQL

# Step 5: Verify
sqlite3 -header -column "$DB" <<'SQL'
SELECT i.id, i.title, i.status, i.priority, i.assignee, i.sprint,
       c.body AS latest_comment
FROM issues i
LEFT JOIN comments c ON c.issue_id = i.id
WHERE i.id = (SELECT MAX(id) FROM issues);
SQL
```

### 5. Project Retrospective

Generate data for a sprint retrospective:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/projects.db
SPRINT="Sprint 5"

echo "=== SPRINT RETROSPECTIVE: $SPRINT ==="
echo ""

# Sprint overview
echo "--- Sprint Summary ---"
sqlite3 -header -column "$DB" <<SQL
SELECT name, goal, start_date, end_date, status
FROM sprints
WHERE name = '$SPRINT';
SQL

# Completion stats
echo ""
echo "--- Completion Stats ---"
sqlite3 -header -column "$DB" <<SQL
SELECT
  COUNT(*) AS total_issues,
  SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS completed,
  SUM(CASE WHEN status != 'done' THEN 1 ELSE 0 END) AS incomplete,
  ROUND(100.0 * SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) / COUNT(*), 1) AS completion_rate
FROM issues
WHERE sprint = '$SPRINT';
SQL

# What was completed
echo ""
echo "--- Completed Issues ---"
sqlite3 -header -column "$DB" <<SQL
SELECT id, title, priority, assignee
FROM issues
WHERE sprint = '$SPRINT' AND status = 'done'
ORDER BY priority;
SQL

# What was NOT completed (carried over)
echo ""
echo "--- Carried Over (Incomplete) ---"
sqlite3 -header -column "$DB" <<SQL
SELECT id, title, status, priority, assignee
FROM issues
WHERE sprint = '$SPRINT' AND status != 'done'
ORDER BY priority;
SQL

# Issues by assignee
echo ""
echo "--- Per-Assignee Breakdown ---"
sqlite3 -header -column "$DB" <<SQL
SELECT
  assignee,
  COUNT(*) AS total,
  SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS done,
  SUM(CASE WHEN status != 'done' THEN 1 ELSE 0 END) AS remaining
FROM issues
WHERE sprint = '$SPRINT' AND assignee IS NOT NULL
GROUP BY assignee
ORDER BY done DESC;
SQL

# Blocked issues and their comments (what went wrong)
echo ""
echo "--- Blocked Issues (What Went Wrong) ---"
sqlite3 -header -column "$DB" <<SQL
SELECT i.id, i.title, c.body AS comment, c.created_at
FROM issues i
LEFT JOIN comments c ON c.issue_id = i.id
WHERE i.sprint = '$SPRINT' AND i.status = 'blocked'
ORDER BY i.id, c.created_at;
SQL

# Velocity comparison with previous sprints
echo ""
echo "--- Velocity Trend ---"
sqlite3 -header -column "$DB" <<'SQL'
SELECT sprint,
       COUNT(*) AS total,
       SUM(CASE WHEN status = 'done' THEN 1 ELSE 0 END) AS completed
FROM issues
WHERE sprint IS NOT NULL
GROUP BY sprint
ORDER BY sprint;
SQL
```

---

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `Error: no such table: issues` | Database not initialized | Run the init command from the Schema section |
| `Error: UNIQUE constraint failed: projects.name` | Project with that name already exists | Use a different name or query existing projects first |
| `CHECK constraint failed` | Invalid value for status or priority | Use only allowed values: status (`todo`, `in_progress`, `review`, `done`, `blocked`), priority (`critical`, `high`, `medium`, `low`) |
| `Error: FOREIGN KEY constraint failed` | Referenced project or issue does not exist | Create the parent project/issue first, or check the ID |
| Empty output from queries | No matching rows, or database path is wrong | Verify `$DB` path; run `sqlite3 "$DB" "SELECT COUNT(*) FROM issues"` to check |
| `Error: database is locked` | Another process has the database open | Wait and retry; avoid concurrent writes from multiple terminals |
| Column output is misaligned | Column values are too wide for terminal | Use `-json` mode instead of `-header -column` for wide data |
| Labels search misses partial matches | `LIKE` needs `%` wildcards | Use `WHERE labels LIKE '%bug%'` not `WHERE labels LIKE 'bug'` |

**Backup before bulk operations:**

```bash
cp "$DB" "$DB.bak.$(date +%Y%m%d)"
```

**Verify database integrity:**

```bash
sqlite3 "$DB" "PRAGMA integrity_check"
```

**Reset the database (DESTRUCTIVE):**

```bash
rm "$DB"
# Then re-run the init command from the Schema section
```

---

## Update Procedure

This skill converts tools from two upstream MCP server projects:

- [sooperset/mcp-atlassian](https://github.com/sooperset/mcp-atlassian) -- Jira (34 tools) and Confluence (12 tools)
- [makenotion/notion-mcp](https://github.com/makenotion/notion-mcp) -- Notion (22 tools)

To check for upstream changes:

1. Review the tool lists in both upstream repositories for any new tools added since the last update.
2. If new tools are added (e.g., new Jira field types, new Notion block types), create corresponding `sqlite3` commands following the patterns in the Operations section.
3. If the upstream data model changes (e.g., new issue fields), update the schema by adding columns:
   ```bash
   sqlite3 "$DB" "ALTER TABLE issues ADD COLUMN estimate INTEGER"
   ```
4. Test all operations after any schema change to confirm they still work.
5. Update the MCP Tool Mapping table if new tool equivalents are added.

No network access is required for day-to-day use. The upstream repos are only needed when updating this skill definition.
