---
name: messaging
description: "Agent messaging, coordination logs, decision records. Trigger: send message, post to channel, read messages, agent communication, log decision, coordination, handoff note"
converted_from:
  - concept: slack/mattermost MCP replacement
  - purpose: agent-to-agent coordination without a chat server
local_dependencies: [sqlite3, python3]
offline: true
---

# Agent Messaging and Coordination

## Overview

This skill provides agent-to-agent and agent-to-human messaging via a local SQLite database. It replaces what Slack or Mattermost MCP tools would provide, but without running a chat server, daemon, or any network service. Everything is CLI-first: messages are posted and read using `sqlite3` commands directly against a local database file.

The messaging system supports:

- **Channels** -- Named topics for organizing messages (like Slack channels)
- **Threaded replies** -- Reply to any message to build context around a topic
- **Structured metadata** -- Attach JSON blobs to messages for tool results, code refs, etc.
- **Multi-agent coordination** -- Different agent sessions post to shared channels
- **Session handoff** -- One agent leaves context for the next via #handoff
- **Decision logging** -- Record WHY a choice was made, not just WHAT, in #decisions

No Docker containers. No running servers. No open ports. Just SQLite.

## Dependencies

| Tool | Purpose | Install (macOS) |
|------|---------|-----------------|
| `sqlite3` | All database operations | Ships with macOS; `brew install sqlite` for latest |
| `python3` | Optional: helper scripts for formatting, bulk ops | Ships with macOS; `brew install python` for latest |

Both are expected to be available on `$PATH`. Only `sqlite3` is strictly required.

## Local Data Sources

All message data lives in a single SQLite database:

```
/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db
```

Shorthand used throughout this document:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db
```

## Schema

### Database Initialization

Run this once to create the database and seed default channels:

```bash
mkdir -p /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data

sqlite3 /Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db <<'SQL'
CREATE TABLE IF NOT EXISTS channels (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS messages (
  id INTEGER PRIMARY KEY,
  channel_id INTEGER REFERENCES channels(id),
  author TEXT NOT NULL DEFAULT 'agent',
  content TEXT NOT NULL,
  thread_id INTEGER REFERENCES messages(id),  -- NULL for top-level, message ID for replies
  metadata TEXT,  -- JSON blob for structured data (tool results, code refs, etc.)
  created_at DATETIME DEFAULT CURRENT_TIMESTAMP
);

-- Default channels
INSERT OR IGNORE INTO channels (name, description) VALUES
  ('general', 'General discussion and status updates'),
  ('decisions', 'Architecture and design decisions with rationale'),
  ('handoff', 'Context handoff notes between sessions'),
  ('errors', 'Error logs and debugging notes'),
  ('progress', 'Task completion and milestone updates');
SQL
```

### Table Definitions

**channels** -- Named topics for organizing messages.

| Column | Type | Description |
|--------|------|-------------|
| `id` | INTEGER PRIMARY KEY | Auto-incrementing channel ID |
| `name` | TEXT NOT NULL UNIQUE | Channel name (e.g., `general`, `deploy`) |
| `description` | TEXT | What this channel is for |
| `created_at` | DATETIME | When the channel was created |

**messages** -- Individual messages posted to channels.

| Column | Type | Description |
|--------|------|-------------|
| `id` | INTEGER PRIMARY KEY | Auto-incrementing message ID |
| `channel_id` | INTEGER | Foreign key to `channels.id` |
| `author` | TEXT NOT NULL | Who posted (e.g., `claude-session-3`, `human`, `ci-bot`) |
| `content` | TEXT NOT NULL | The message body |
| `thread_id` | INTEGER | NULL for top-level messages; references `messages.id` for replies |
| `metadata` | TEXT | Optional JSON blob for structured data |
| `created_at` | DATETIME | When the message was posted |

## Operations

All paths below use this shorthand:

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db
```

---

### 1. create_channel

Create a new channel for organizing messages.

**Parameters:** `name` (string, required), `description` (string, optional).

```bash
sqlite3 "$DB" "INSERT INTO channels (name, description) VALUES ('deploy', 'Deployment logs and release notes');"
```

Verify:

```bash
sqlite3 -header -column "$DB" "SELECT * FROM channels WHERE name = 'deploy';"
```

---

### 2. list_channels

List all available channels with descriptions.

**Parameters:** none.

**Human-readable output:**

```bash
sqlite3 -header -column "$DB" "SELECT name, description, created_at FROM channels ORDER BY name;"
```

**Machine-readable (JSON) output:**

```bash
sqlite3 -json "$DB" "SELECT name, description, created_at FROM channels ORDER BY name;"
```

---

### 3. post_message

Post a message to a channel.

**Parameters:** `channel` (string, required), `content` (string, required), `author` (string, optional -- defaults to `agent`).

```bash
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content) VALUES (
  (SELECT id FROM channels WHERE name='general'),
  'claude-session-3',
  'Completed Phase 4 testing. All 14 unit tests pass. Ready for review.'
);"
```

Post as a different author:

```bash
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content) VALUES (
  (SELECT id FROM channels WHERE name='progress'),
  'human',
  'Approved Phase 4. Moving to Phase 5 deployment.'
);"
```

---

### 4. reply_to_thread

Reply to an existing message to create a threaded discussion.

**Parameters:** `thread_id` (integer, required -- the ID of the parent message), `channel` (string, required), `content` (string, required), `author` (string, optional).

```bash
# Reply to message #42
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, thread_id) VALUES (
  (SELECT id FROM channels WHERE name='decisions'),
  'claude-session-5',
  'Agreed on PostgreSQL. Added connection pooling config to .env.example.',
  42
);"
```

---

### 5. read_channel

Read recent messages from a channel.

**Parameters:** `channel` (string, required), `limit` (integer, optional -- default 20).

**Human-readable output:**

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at,
         CASE WHEN m.thread_id IS NOT NULL THEN 'reply-to:' || m.thread_id ELSE '' END AS thread
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'handoff'
  ORDER BY m.created_at DESC
  LIMIT 20;
"
```

**Machine-readable (JSON) output:**

```bash
sqlite3 -json "$DB" "
  SELECT m.id, m.author, m.content, m.thread_id, m.metadata, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'handoff'
  ORDER BY m.created_at DESC
  LIMIT 20;
"
```

---

### 6. read_thread

Read a full threaded conversation starting from the parent message.

**Parameters:** `message_id` (integer, required -- the parent message ID).

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at,
         CASE WHEN m.thread_id IS NULL THEN '[PARENT]' ELSE '  [REPLY]' END AS type
  FROM messages m
  WHERE m.id = 42 OR m.thread_id = 42
  ORDER BY m.created_at;
"
```

JSON output:

```bash
sqlite3 -json "$DB" "
  SELECT m.id, m.author, m.content, m.thread_id, m.metadata, m.created_at
  FROM messages m
  WHERE m.id = 42 OR m.thread_id = 42
  ORDER BY m.created_at;
"
```

---

### 7. search_messages

Search message content across all channels.

**Parameters:** `query` (string, required), `channel` (string, optional -- restrict to a specific channel).

**Search all channels:**

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, c.name AS channel, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE m.content LIKE '%authentication%'
  ORDER BY m.created_at DESC
  LIMIT 20;
"
```

**Search within a specific channel:**

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'errors' AND m.content LIKE '%timeout%'
  ORDER BY m.created_at DESC
  LIMIT 20;
"
```

---

### 8. post_structured

Post a message with structured JSON metadata (tool results, test output, code references, etc.).

**Parameters:** `channel` (string, required), `content` (string, required), `metadata` (JSON string, required), `author` (string, optional).

```bash
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, metadata) VALUES (
  (SELECT id FROM channels WHERE name='progress'),
  'ci-bot',
  'Test suite completed for auth-service',
  '{\"tool\": \"pytest\", \"passed\": 14, \"failed\": 0, \"skipped\": 2, \"duration_sec\": 8.3}'
);"
```

Read back structured messages with metadata:

```bash
sqlite3 -json "$DB" "
  SELECT m.id, m.author, m.content, m.metadata, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'progress' AND m.metadata IS NOT NULL
  ORDER BY m.created_at DESC
  LIMIT 10;
"
```

Extract a specific field from metadata using `json_extract`:

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author,
         json_extract(m.metadata, '$.tool') AS tool,
         json_extract(m.metadata, '$.passed') AS passed,
         json_extract(m.metadata, '$.failed') AS failed
  FROM messages m
  WHERE m.metadata IS NOT NULL
    AND json_extract(m.metadata, '$.failed') > 0
  ORDER BY m.created_at DESC;
"
```

---

### 9. read_latest

Read the most recent messages across all channels.

**Parameters:** `limit` (integer, optional -- default 10).

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, c.name AS channel, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  ORDER BY m.created_at DESC
  LIMIT 10;
"
```

JSON output:

```bash
sqlite3 -json "$DB" "
  SELECT m.id, c.name AS channel, m.author, m.content, m.thread_id, m.metadata, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  ORDER BY m.created_at DESC
  LIMIT 10;
"
```

---

### 10. channel_summary

Get an aggregate overview of all channels: message counts and latest message per channel.

**Parameters:** none.

**Message counts per channel:**

```bash
sqlite3 -header -column "$DB" "
  SELECT c.name AS channel,
         COUNT(m.id) AS total_messages,
         SUM(CASE WHEN m.thread_id IS NULL THEN 1 ELSE 0 END) AS top_level,
         SUM(CASE WHEN m.thread_id IS NOT NULL THEN 1 ELSE 0 END) AS replies,
         COUNT(DISTINCT m.author) AS unique_authors
  FROM channels c
  LEFT JOIN messages m ON m.channel_id = c.id
  GROUP BY c.name
  ORDER BY total_messages DESC;
"
```

**Latest message per channel:**

```bash
sqlite3 -header -column "$DB" "
  SELECT c.name AS channel, m.author, m.content,
         m.created_at AS latest_at
  FROM channels c
  LEFT JOIN messages m ON m.channel_id = c.id
    AND m.created_at = (
      SELECT MAX(m2.created_at)
      FROM messages m2
      WHERE m2.channel_id = c.id
    )
  ORDER BY m.created_at DESC;
"
```

---

### 11. delete_message

Delete a specific message by ID.

**Parameters:** `message_id` (integer, required).

```bash
# Delete a single message (replies to this message will remain but lose their thread context)
sqlite3 "$DB" "DELETE FROM messages WHERE id = 42;"
```

Delete a message and all its replies:

```bash
sqlite3 "$DB" "DELETE FROM messages WHERE id = 42 OR thread_id = 42;"
```

---

### 12. messages_by_author

Find all messages posted by a specific author across all channels.

**Parameters:** `author` (string, required), `limit` (integer, optional -- default 20).

```bash
sqlite3 -header -column "$DB" "
  SELECT m.id, c.name AS channel, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE m.author = 'claude-session-3'
  ORDER BY m.created_at DESC
  LIMIT 20;
"
```

List all known authors:

```bash
sqlite3 -header -column "$DB" "
  SELECT DISTINCT author, COUNT(*) AS message_count
  FROM messages
  GROUP BY author
  ORDER BY message_count DESC;
"
```

## Workflow Examples

### 1. Session Handoff

Agent A finishes work and posts a context summary to #handoff. Agent B starts a new session and reads the handoff to continue seamlessly.

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db

# Agent A: post handoff summary before ending session
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, metadata) VALUES (
  (SELECT id FROM channels WHERE name='handoff'),
  'claude-session-7',
  'Session ending. Summary:
- Completed auth module refactor (src/auth/*.ts)
- All 23 tests passing
- Remaining: rate limiting middleware not yet implemented
- Blocked on: need Redis config decision (see #decisions thread 15)
- Next step: implement rate limiter in src/middleware/rate-limit.ts',
  '{\"files_modified\": [\"src/auth/login.ts\", \"src/auth/session.ts\", \"src/auth/middleware.ts\"], \"tests_passing\": 23, \"blocked_on\": \"decisions#15\"}'
);"

# Agent B: read latest handoff notes at the start of a new session
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'handoff'
  ORDER BY m.created_at DESC
  LIMIT 5;
"

# Agent B: read the referenced decision thread
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at,
         CASE WHEN m.thread_id IS NULL THEN '[PARENT]' ELSE '  [REPLY]' END AS type
  FROM messages m
  WHERE m.id = 15 OR m.thread_id = 15
  ORDER BY m.created_at;
"
```

### 2. Decision Logging

Record architecture decisions with full rationale so future sessions understand WHY choices were made, not just WHAT was chosen.

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db

# Post the decision as a top-level message
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, metadata) VALUES (
  (SELECT id FROM channels WHERE name='decisions'),
  'claude-session-4',
  'DECISION: Use PostgreSQL over SQLite for the user service.
Rationale:
- Need concurrent writes from multiple API instances
- User data requires JSONB columns for flexible metadata
- SQLite would bottleneck under expected 500 req/s write load
- Postgres also gives us pub/sub via LISTEN/NOTIFY for real-time features
Trade-offs accepted:
- More operational complexity (need to manage Postgres instance)
- Slightly slower local dev setup',
  '{\"decision_type\": \"database\", \"chosen\": \"postgresql\", \"rejected\": [\"sqlite\", \"mysql\"], \"confidence\": \"high\"}'
);"

# Later: another agent adds context to the decision thread
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, thread_id) VALUES (
  (SELECT id FROM channels WHERE name='decisions'),
  'claude-session-6',
  'Update: confirmed Postgres choice. Benchmarked at 1200 writes/sec on dev machine. Added docker-compose.yml with Postgres 16.',
  (SELECT MAX(id) FROM messages WHERE channel_id = (SELECT id FROM channels WHERE name='decisions') AND content LIKE '%PostgreSQL over SQLite%')
);"

# Query all decisions
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, substr(m.content, 1, 80) AS summary, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'decisions' AND m.thread_id IS NULL
  ORDER BY m.created_at DESC;
"
```

### 3. Error Tracking

Post errors with full context to #errors so debugging can span sessions.

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db

# Post an error with structured metadata
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, metadata) VALUES (
  (SELECT id FROM channels WHERE name='errors'),
  'claude-session-9',
  'SEGFAULT in native module during image processing.
Stack trace points to sharp@0.33.2 resize operation.
Reproduces on: input images > 4096x4096 pixels.
Workaround: pre-resize to max 4096px before passing to sharp.',
  '{\"error_type\": \"segfault\", \"module\": \"sharp\", \"version\": \"0.33.2\", \"severity\": \"high\", \"reproducible\": true, \"file\": \"src/image/processor.ts\", \"line\": 142}'
);"

# Search errors by keyword
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, substr(m.content, 1, 100) AS summary,
         json_extract(m.metadata, '$.severity') AS severity,
         m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'errors'
  ORDER BY m.created_at DESC
  LIMIT 10;
"

# Find all high-severity errors
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, substr(m.content, 1, 100) AS summary, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'errors'
    AND json_extract(m.metadata, '$.severity') = 'high'
  ORDER BY m.created_at DESC;
"
```

### 4. Multi-Agent Coordination

Multiple agents working on different parts of a project coordinate through shared channels.

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db

# Create a project-specific channel
sqlite3 "$DB" "INSERT OR IGNORE INTO channels (name, description) VALUES ('project-atlas', 'Coordination for Project Atlas refactor');"

# Agent working on backend posts status
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, metadata) VALUES (
  (SELECT id FROM channels WHERE name='project-atlas'),
  'claude-backend',
  'API endpoints migrated to v2. Breaking changes in /users and /auth routes. Frontend team needs to update API client.',
  '{\"component\": \"backend\", \"status\": \"complete\", \"breaking_changes\": [\"/api/v2/users\", \"/api/v2/auth\"]}'
);"

# Agent working on frontend reads and acknowledges
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'project-atlas'
  ORDER BY m.created_at DESC
  LIMIT 10;
"

# Frontend agent replies in thread
sqlite3 "$DB" "INSERT INTO messages (channel_id, author, content, thread_id) VALUES (
  (SELECT id FROM channels WHERE name='project-atlas'),
  'claude-frontend',
  'Acknowledged. Updating API client now. Will post to #progress when done.',
  (SELECT MAX(id) FROM messages WHERE author = 'claude-backend' AND channel_id = (SELECT id FROM channels WHERE name='project-atlas'))
);"

# Check who has posted recently across all channels
sqlite3 -header -column "$DB" "
  SELECT DISTINCT m.author,
         COUNT(*) AS messages_today,
         MAX(m.created_at) AS last_active
  FROM messages m
  WHERE m.created_at >= date('now', '-1 day')
  GROUP BY m.author
  ORDER BY last_active DESC;
"
```

### 5. Daily Digest

Generate a summary of all activity across channels for the past 24 hours.

```bash
DB=/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/messages.db

# Overall activity summary
sqlite3 -header -column "$DB" "
  SELECT c.name AS channel,
         COUNT(m.id) AS messages_24h,
         COUNT(DISTINCT m.author) AS active_authors,
         MAX(m.created_at) AS latest
  FROM channels c
  LEFT JOIN messages m ON m.channel_id = c.id
    AND m.created_at >= datetime('now', '-24 hours')
  GROUP BY c.name
  HAVING messages_24h > 0
  ORDER BY messages_24h DESC;
"

# Recent decisions (last 24h)
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, substr(m.content, 1, 120) AS decision, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'decisions'
    AND m.thread_id IS NULL
    AND m.created_at >= datetime('now', '-24 hours')
  ORDER BY m.created_at DESC;
"

# Recent errors (last 24h)
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author,
         json_extract(m.metadata, '$.severity') AS severity,
         substr(m.content, 1, 100) AS summary,
         m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'errors'
    AND m.created_at >= datetime('now', '-24 hours')
  ORDER BY m.created_at DESC;
"

# Latest handoff notes
sqlite3 -header -column "$DB" "
  SELECT m.id, m.author, m.content, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE c.name = 'handoff'
    AND m.created_at >= datetime('now', '-24 hours')
  ORDER BY m.created_at DESC
  LIMIT 5;
"

# Full digest as JSON (for programmatic consumption)
sqlite3 -json "$DB" "
  SELECT c.name AS channel, m.id, m.author, m.content, m.thread_id, m.metadata, m.created_at
  FROM messages m
  JOIN channels c ON m.channel_id = c.id
  WHERE m.created_at >= datetime('now', '-24 hours')
  ORDER BY m.created_at DESC;
"
```

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `Error: no such table: messages` | Database not initialized | Run the initialization command from the Schema section |
| `Error: no such table: channels` | Database not initialized | Run the initialization command from the Schema section |
| `UNIQUE constraint failed: channels.name` | Channel already exists | Use `INSERT OR IGNORE` to silently skip duplicates |
| `no such function: json_extract` | SQLite version too old (< 3.9.0) | `brew install sqlite` to get a newer version with JSON1 |
| Messages not appearing in channel | Wrong channel name | Run `list_channels` to verify exact channel names |
| Thread replies not linked | `thread_id` does not match an existing message ID | Verify the parent message ID with `read_channel` first |
| Empty results from time-based queries | Timezone mismatch | SQLite `CURRENT_TIMESTAMP` uses UTC; adjust queries with `datetime('now', 'localtime')` if needed |
| `database is locked` | Another process has a write lock | Wait and retry; SQLite handles this with WAL mode (see below) |
| Large database slowing down | No indexes on frequently queried columns | Add indexes (see below) |

**Enable WAL mode for better concurrency** (run once):

```bash
sqlite3 "$DB" "PRAGMA journal_mode=WAL;"
```

**Add indexes for performance** (run once):

```bash
sqlite3 "$DB" <<'SQL'
CREATE INDEX IF NOT EXISTS idx_messages_channel_id ON messages(channel_id);
CREATE INDEX IF NOT EXISTS idx_messages_thread_id ON messages(thread_id);
CREATE INDEX IF NOT EXISTS idx_messages_created_at ON messages(created_at);
CREATE INDEX IF NOT EXISTS idx_messages_author ON messages(author);
SQL
```

**Backup before bulk operations:**

```bash
cp "$DB" "$DB.bak.$(date +%Y%m%d)"
```

**Reset the database** (destructive -- drops all messages):

```bash
rm "$DB"
# Then re-run the initialization command from the Schema section
```

## Update Procedure

This skill is a new creation, not a direct conversion of an existing MCP server. It provides the coordination primitives that Slack/Mattermost MCP tools would offer, but without any running service.

To update or extend this skill:

1. **Add new channels** -- Use `create_channel` to add project-specific or team-specific channels as needed. No schema changes required.
2. **Add new columns** -- If additional message metadata is needed as a first-class field (e.g., `priority`, `tags`), add columns with `ALTER TABLE`:
   ```bash
   sqlite3 "$DB" "ALTER TABLE messages ADD COLUMN priority TEXT DEFAULT 'normal';"
   ```
3. **Add new operations** -- Follow the existing operation format: document parameters, provide both `-header -column` and `-json` examples.
4. **Schema migrations** -- For breaking schema changes, export existing data to JSON, recreate tables, and re-import:
   ```bash
   # Export
   sqlite3 -json "$DB" "SELECT * FROM messages;" > /tmp/messages_backup.json
   sqlite3 -json "$DB" "SELECT * FROM channels;" > /tmp/channels_backup.json
   # Drop and recreate, then re-import
   ```
5. **Test after changes** -- Verify all 12 operations still work against the updated schema. Post a test message, read it back, search for it, and delete it.
