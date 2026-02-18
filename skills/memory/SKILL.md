---
name: memory
description: Persistent knowledge graph storage for remembering facts, entities, relationships between concepts, and observations. Use when the user wants to store, recall, search, or manage structured knowledge -- creating entities, linking them with relations, attaching observations, querying the graph, or deleting nodes/edges. Covers all knowledge graph operations offline via a local JSON file or SQLite database.
converted_from: https://github.com/modelcontextprotocol/servers (memory)
local_dependencies: jq, sqlite3
offline: true
---

# Knowledge Graph Memory

## Overview

This skill replaces the official MCP `memory` server with purely local commands. All 9 knowledge graph operations are supported against either a flat JSON file (using `jq`) or a SQLite database (using `sqlite3`). No network access is required.

The knowledge graph stores three kinds of data:

- **Entities** -- named nodes with a type and a list of observations.
- **Relations** -- directed edges connecting two entities with a labeled relationship.
- **Observations** -- free-text facts attached to an entity.

## Dependencies

| Tool | Purpose | Install (macOS) |
|------|---------|-----------------|
| `jq` | JSON querying and manipulation | `brew install jq` |
| `sqlite3` | Relational queries on the graph | Ships with macOS; `brew install sqlite` for latest |

Both are optional -- pick whichever backend you prefer.

## Local Data Sources

### JSON file (default)

```
~/.local/share/memory/knowledge-graph.json
```

Initialize if it does not exist:

```bash
mkdir -p ~/.local/share/memory
echo '{"entities":[],"relations":[]}' > ~/.local/share/memory/knowledge-graph.json
```

### SQLite database (alternative)

```
~/.local/share/memory/knowledge-graph.db
```

Initialize:

```bash
mkdir -p ~/.local/share/memory
sqlite3 ~/.local/share/memory/knowledge-graph.db <<'SQL'
CREATE TABLE IF NOT EXISTS entities (
    name        TEXT PRIMARY KEY,
    entityType  TEXT NOT NULL
);
CREATE TABLE IF NOT EXISTS observations (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    entityName  TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    content     TEXT NOT NULL,
    UNIQUE(entityName, content)
);
CREATE TABLE IF NOT EXISTS relations (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    "from"          TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    "to"            TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    relationType    TEXT NOT NULL,
    UNIQUE("from", "to", relationType)
);
PRAGMA foreign_keys = ON;
SQL
```

## Operations

All paths below use these shorthands:

- `KG=~/.local/share/memory/knowledge-graph.json`
- `DB=~/.local/share/memory/knowledge-graph.db`

---

### 1. create_entities

Create multiple new entities in the knowledge graph.

**Parameters:** `entities` -- array of `{name, entityType, observations}`.

**JSON / jq:**

```bash
# Example: create two entities
jq --argjson new '[
  {"name":"Claude","entityType":"AI","observations":["Made by Anthropic","LLM assistant"]},
  {"name":"Anthropic","entityType":"Company","observations":["AI safety company","Founded 2021"]}
]' '
  .entities += [
    $new[] | select(.name as $n | any(input.entities[]; .name == $n) | not)
  ] | . as $base |
  # Simpler: just append entities that do not already exist
  reduce ($new[]) as $e (.;
    if (.entities | map(.name) | index($e.name)) then .
    else .entities += [$e]
    end
  )
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

Simplified single-entity form:

```bash
jq --arg name "Claude" --arg type "AI" --argjson obs '["Made by Anthropic","LLM assistant"]' '
  if (.entities | map(.name) | index($name)) then .
  else .entities += [{"name":$name,"entityType":$type,"observations":$obs}]
  end
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;
INSERT OR IGNORE INTO entities (name, entityType) VALUES ('Claude', 'AI');
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Claude', 'Made by Anthropic');
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Claude', 'LLM assistant');

INSERT OR IGNORE INTO entities (name, entityType) VALUES ('Anthropic', 'Company');
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Anthropic', 'AI safety company');
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Anthropic', 'Founded 2021');
SQL
```

---

### 2. create_relations

Create multiple new relations between entities in the knowledge graph.

**Parameters:** `relations` -- array of `{from, to, relationType}`.

**JSON / jq:**

```bash
jq --argjson rels '[
  {"from":"Claude","to":"Anthropic","relationType":"created_by"}
]' '
  reduce ($rels[]) as $r (.;
    if (.relations | map(select(.from == $r.from and .to == $r.to and .relationType == $r.relationType)) | length > 0)
    then .
    else .relations += [$r]
    end
  )
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;
INSERT OR IGNORE INTO relations ("from", "to", relationType)
  VALUES ('Claude', 'Anthropic', 'created_by');
SQL
```

---

### 3. add_observations

Add new observations to existing entities in the knowledge graph.

**Parameters:** `observations` -- array of `{entityName, contents}` where `contents` is a string array.

**JSON / jq:**

```bash
jq --arg entity "Claude" --argjson contents '["Supports tool use","Released 2024"]' '
  .entities |= map(
    if .name == $entity then
      .observations += [$contents[] | select(. as $o | any($entity.observations[]; . == $o) | not)]
      | .observations |= unique
    else . end
  )
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Claude', 'Supports tool use');
INSERT OR IGNORE INTO observations (entityName, content) VALUES ('Claude', 'Released 2024');
SQL
```

---

### 4. delete_entities

Delete multiple entities and their associated relations from the knowledge graph.

**Parameters:** `entityNames` -- string array.

**JSON / jq:**

```bash
jq --argjson names '["Claude"]' '
  .entities |= map(select(.name as $n | $names | index($n) | not)) |
  .relations |= map(select(
    (.from as $f | $names | index($f) | not) and
    (.to as $t | $names | index($t) | not)
  ))
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
# With foreign_keys ON and CASCADE, deleting from entities auto-removes
# related observations and relations.
sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;
DELETE FROM entities WHERE name = 'Claude';
SQL
```

---

### 5. delete_observations

Delete specific observations from entities in the knowledge graph.

**Parameters:** `deletions` -- array of `{entityName, observations}` where `observations` is a string array.

**JSON / jq:**

```bash
jq --arg entity "Anthropic" --argjson obs '["Founded 2021"]' '
  .entities |= map(
    if .name == $entity then
      .observations |= map(select(. as $o | $obs | index($o) | not))
    else . end
  )
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
sqlite3 "$DB" <<'SQL'
DELETE FROM observations WHERE entityName = 'Anthropic' AND content = 'Founded 2021';
SQL
```

---

### 6. delete_relations

Delete multiple relations from the knowledge graph.

**Parameters:** `relations` -- array of `{from, to, relationType}`.

**JSON / jq:**

```bash
jq --argjson rels '[{"from":"Claude","to":"Anthropic","relationType":"created_by"}]' '
  reduce ($rels[]) as $r (.;
    .relations |= map(select(
      .from != $r.from or .to != $r.to or .relationType != $r.relationType
    ))
  )
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"
```

**SQLite:**

```bash
sqlite3 "$DB" <<'SQL'
DELETE FROM relations
  WHERE "from" = 'Claude' AND "to" = 'Anthropic' AND relationType = 'created_by';
SQL
```

---

### 7. read_graph

Read the entire knowledge graph.

**Parameters:** none.

**JSON / jq:**

```bash
jq '.' "$KG"
```

Pretty-print summary:

```bash
jq '{
  entity_count: (.entities | length),
  relation_count: (.relations | length),
  entities: [.entities[] | {name, entityType, observation_count: (.observations | length)}],
  relations: .relations
}' "$KG"
```

**SQLite:**

```bash
# Entities with their observations
sqlite3 -json "$DB" <<'SQL'
SELECT e.name, e.entityType,
       GROUP_CONCAT(o.content, '||') AS observations
FROM entities e
LEFT JOIN observations o ON o.entityName = e.name
GROUP BY e.name;
SQL

# Relations
sqlite3 -json "$DB" 'SELECT "from", "to", relationType FROM relations;'
```

---

### 8. search_nodes

Search for nodes in the knowledge graph based on a query string. Searches entity names, types, and observations.

**Parameters:** `query` -- string.

**JSON / jq:**

```bash
jq --arg q "Anthropic" '
  .entities |= map(select(
    (.name | test($q; "i")) or
    (.entityType | test($q; "i")) or
    (.observations | any(test($q; "i")))
  )) |
  .entities as $matched |
  .relations |= map(select(
    (.from as $f | $matched | any(.name == $f)) or
    (.to as $t | $matched | any(.name == $t))
  ))
' "$KG"
```

**SQLite:**

```bash
sqlite3 -json "$DB" <<'SQL'
SELECT DISTINCT e.name, e.entityType,
       GROUP_CONCAT(o.content, '||') AS observations
FROM entities e
LEFT JOIN observations o ON o.entityName = e.name
WHERE e.name LIKE '%Anthropic%'
   OR e.entityType LIKE '%Anthropic%'
   OR o.content LIKE '%Anthropic%'
GROUP BY e.name;
SQL
```

---

### 9. open_nodes

Open specific nodes by their names in the knowledge graph. Returns the requested entities and all relations involving them.

**Parameters:** `names` -- string array.

**JSON / jq:**

```bash
jq --argjson names '["Claude","Anthropic"]' '
  .entities |= map(select(.name as $n | $names | index($n))) |
  .entities as $matched |
  .relations |= map(select(
    (.from as $f | $matched | any(.name == $f)) or
    (.to as $t | $matched | any(.name == $t))
  ))
' "$KG"
```

**SQLite:**

```bash
sqlite3 -json "$DB" <<'SQL'
SELECT e.name, e.entityType,
       GROUP_CONCAT(o.content, '||') AS observations
FROM entities e
LEFT JOIN observations o ON o.entityName = e.name
WHERE e.name IN ('Claude', 'Anthropic')
GROUP BY e.name;

SELECT "from", "to", relationType
FROM relations
WHERE "from" IN ('Claude', 'Anthropic')
   OR "to" IN ('Claude', 'Anthropic');
SQL
```

## Data Schema

### JSON file structure

```json
{
  "entities": [
    {
      "name": "Claude",
      "entityType": "AI",
      "observations": [
        "Made by Anthropic",
        "LLM assistant",
        "Supports tool use"
      ]
    },
    {
      "name": "Anthropic",
      "entityType": "Company",
      "observations": [
        "AI safety company",
        "Founded 2021"
      ]
    }
  ],
  "relations": [
    {
      "from": "Claude",
      "to": "Anthropic",
      "relationType": "created_by"
    }
  ]
}
```

**Field definitions:**

| Field | Type | Description |
|-------|------|-------------|
| `entities[].name` | string | Unique identifier for the entity |
| `entities[].entityType` | string | Category label (e.g., "Person", "Tool", "Company") |
| `entities[].observations` | string[] | Free-text facts about the entity |
| `relations[].from` | string | Source entity name (must exist in entities) |
| `relations[].to` | string | Target entity name (must exist in entities) |
| `relations[].relationType` | string | Label for the relationship (e.g., "created_by", "depends_on") |

### SQLite schema (equivalent)

```sql
CREATE TABLE entities (
    name        TEXT PRIMARY KEY,
    entityType  TEXT NOT NULL
);

CREATE TABLE observations (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    entityName  TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    content     TEXT NOT NULL,
    UNIQUE(entityName, content)
);

CREATE TABLE relations (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    "from"          TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    "to"            TEXT NOT NULL REFERENCES entities(name) ON DELETE CASCADE,
    relationType    TEXT NOT NULL,
    UNIQUE("from", "to", relationType)
);
```

### Conversion between formats

**JSON to SQLite:**

```bash
jq -r '.entities[] | "INSERT OR IGNORE INTO entities (name, entityType) VALUES (\(.name | @sh), \(.entityType | @sh));"' "$KG" | sqlite3 "$DB"
jq -r '.entities[] | .name as $n | .observations[] | "INSERT OR IGNORE INTO observations (entityName, content) VALUES (\($n | @sh), \(. | @sh));"' "$KG" | sqlite3 "$DB"
jq -r '.relations[] | "INSERT OR IGNORE INTO relations (\"from\", \"to\", relationType) VALUES (\(.from | @sh), \(.to | @sh), \(.relationType | @sh));"' "$KG" | sqlite3 "$DB"
```

**SQLite to JSON:**

```bash
sqlite3 "$DB" <<'SQL' > "$KG"
.mode json
SELECT json_object(
  'entities', (
    SELECT json_group_array(json_object(
      'name', e.name,
      'entityType', e.entityType,
      'observations', (
        SELECT json_group_array(o.content)
        FROM observations o
        WHERE o.entityName = e.name
      )
    ))
    FROM entities e
  ),
  'relations', (
    SELECT json_group_array(json_object(
      'from', r."from",
      'to', r."to",
      'relationType', r.relationType
    ))
    FROM relations r
  )
);
SQL
```

## Workflow Examples

### 1. Build a project dependency graph

Track projects, libraries, and their relationships:

```bash
KG=~/.local/share/memory/knowledge-graph.json

# Create entities for a project and its dependencies
jq '. |
  .entities += [
    {"name":"my-web-app","entityType":"Project","observations":["Next.js frontend","Deployed on Vercel"]},
    {"name":"React","entityType":"Library","observations":["UI framework","Version 18"]},
    {"name":"PostgreSQL","entityType":"Database","observations":["Primary data store","Hosted on Supabase"]},
    {"name":"NextAuth","entityType":"Library","observations":["Authentication provider","OAuth support"]}
  ] |
  .relations += [
    {"from":"my-web-app","to":"React","relationType":"depends_on"},
    {"from":"my-web-app","to":"PostgreSQL","relationType":"uses"},
    {"from":"my-web-app","to":"NextAuth","relationType":"depends_on"}
  ]
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Query: what does my-web-app depend on?
jq '.relations | map(select(.from == "my-web-app"))' "$KG"
```

### 2. Track people and team relationships

```bash
KG=~/.local/share/memory/knowledge-graph.json

# Add team members
jq '. |
  .entities += [
    {"name":"Alice","entityType":"Person","observations":["Backend lead","Prefers Rust","Timezone: PST"]},
    {"name":"Bob","entityType":"Person","observations":["Frontend dev","React expert","Timezone: EST"]},
    {"name":"Core-API","entityType":"Team","observations":["Owns /api endpoints","On-call rotation weekly"]}
  ] |
  .relations += [
    {"from":"Alice","to":"Core-API","relationType":"leads"},
    {"from":"Bob","to":"Core-API","relationType":"member_of"}
  ]
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Later: who is on Core-API?
jq --arg team "Core-API" '
  .relations | map(select(.to == $team)) | map({member: .from, role: .relationType})
' "$KG"
```

### 3. Maintain a personal learning log

```bash
KG=~/.local/share/memory/knowledge-graph.json

# Record things you learn
jq '. |
  .entities += [
    {"name":"Rust-Ownership","entityType":"Concept","observations":["Each value has exactly one owner","Owner goes out of scope -> value dropped","Borrowing allows references without ownership"]},
    {"name":"Rust-Lifetimes","entityType":"Concept","observations":["Compiler ensures references are valid","Annotated with tick syntax: '"'"'a","Elision rules reduce annotation burden"]}
  ] |
  .relations += [
    {"from":"Rust-Lifetimes","to":"Rust-Ownership","relationType":"extends"}
  ]
' "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Search everything you know about "Rust"
jq --arg q "Rust" '
  .entities | map(select(
    (.name | test($q; "i")) or
    (.entityType | test($q; "i")) or
    (.observations | any(test($q; "i")))
  ))
' "$KG"
```

### 4. Incremental updates -- adding observations over time

```bash
KG=~/.local/share/memory/knowledge-graph.json

# Day 1: create the entity
jq '.entities += [{"name":"ProjectX","entityType":"Project","observations":["Kickoff: Jan 15","Goal: reduce latency by 50%"]}]' \
  "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Day 5: add new observations
jq '(.entities[] | select(.name == "ProjectX")).observations += ["Profiling complete: DB queries are bottleneck"]' \
  "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Day 12: add more findings
jq '(.entities[] | select(.name == "ProjectX")).observations += ["Added connection pooling","Latency reduced 35% so far"]' \
  "$KG" > /tmp/kg_tmp.json && mv /tmp/kg_tmp.json "$KG"

# Review the full timeline
jq '.entities[] | select(.name == "ProjectX")' "$KG"
```

### 5. SQLite workflow -- complex queries across the graph

```bash
DB=~/.local/share/memory/knowledge-graph.db

# Populate (assumes tables exist from initialization above)
sqlite3 "$DB" <<'SQL'
PRAGMA foreign_keys = ON;

INSERT OR IGNORE INTO entities VALUES ('Python', 'Language');
INSERT OR IGNORE INTO entities VALUES ('FastAPI', 'Framework');
INSERT OR IGNORE INTO entities VALUES ('SQLAlchemy', 'Library');
INSERT OR IGNORE INTO entities VALUES ('Pydantic', 'Library');
INSERT OR IGNORE INTO entities VALUES ('my-api', 'Project');

INSERT OR IGNORE INTO observations (entityName, content) VALUES
  ('FastAPI', 'Async web framework'),
  ('FastAPI', 'Built on Starlette'),
  ('SQLAlchemy', 'Python ORM'),
  ('Pydantic', 'Data validation library'),
  ('my-api', 'REST API for inventory system');

INSERT OR IGNORE INTO relations ("from", "to", relationType) VALUES
  ('FastAPI', 'Python', 'written_in'),
  ('FastAPI', 'Pydantic', 'depends_on'),
  ('my-api', 'FastAPI', 'built_with'),
  ('my-api', 'SQLAlchemy', 'uses');
SQL

# Find all transitive dependencies of my-api (2 levels deep)
sqlite3 -column -header "$DB" <<'SQL'
WITH RECURSIVE deps(name, depth) AS (
    SELECT "to", 1 FROM relations WHERE "from" = 'my-api'
    UNION
    SELECT r."to", d.depth + 1
    FROM relations r
    JOIN deps d ON r."from" = d.name
    WHERE d.depth < 3
)
SELECT DISTINCT name, MIN(depth) as depth FROM deps GROUP BY name ORDER BY depth;
SQL
```

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `jq: error - Cannot iterate over null` | JSON file missing or empty | Run the initialization command from Local Data Sources |
| `jq` writes empty file | Syntax error in filter | Test the filter with `jq '...' "$KG"` (no redirect) first |
| SQLite `FOREIGN KEY constraint failed` | Entity referenced in relation does not exist | Create the entity before the relation |
| SQLite `UNIQUE constraint failed` | Duplicate entity/relation/observation | Use `INSERT OR IGNORE` to silently skip duplicates |
| `mv` permission denied on temp file | `/tmp` permissions issue | Use `"$KG.tmp"` as the intermediate file instead of `/tmp/kg_tmp.json` |
| Large JSON file slows down `jq` | Graph has thousands of nodes | Migrate to the SQLite backend for better performance |
| Search returns nothing | Case mismatch | Use case-insensitive matching: `test($q; "i")` in jq, `LIKE` in SQLite |

**Backup before bulk operations:**

```bash
cp "$KG" "$KG.bak.$(date +%Y%m%d)"
# or
cp "$DB" "$DB.bak.$(date +%Y%m%d)"
```

## Update Procedure

This skill converts the official `memory` MCP server from [modelcontextprotocol/servers](https://github.com/modelcontextprotocol/servers). To check for upstream changes:

1. Review the upstream source at `packages/server-memory/` in the MCP servers repo.
2. Compare the tool list -- if new tools are added, create corresponding `jq` and `sqlite3` commands following the patterns above.
3. Check for schema changes -- if entity/relation structure changes, update both the JSON schema and the SQLite `CREATE TABLE` statements.
4. Test all 9 operations after any update to confirm they still work against both backends.

No network access is required for day-to-day use. The upstream repo is only needed when updating this skill definition.
