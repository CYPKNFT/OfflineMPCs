---
name: database
description: "SQL queries, data analysis, schema management. Trigger: query database, run SQL, analyze data, create table, CSV analysis, JSON query, data pipeline"
converted_from:
  - https://github.com/supabase-community/supabase-mcp
local_dependencies: [duckdb, sqlite3, python3]
offline: true
---

# Database Operations

## Overview

This skill replaces all 32 tools from `supabase-community/supabase-mcp` with local CLI equivalents. The original MCP server exposes 11 self-hostable database operations, 13 cloud-only operations (auth, storage, edge functions), and 8 general management tools. This skill covers the 11 self-hostable operations fully and maps cloud-adjacent operations (export, migration, schema inspection) to offline equivalents.

Every operation runs entirely offline using embedded SQL engines. No MCP server process, no Docker containers, no running services, no open ports, and no network access required.

**Two complementary engines:**

- **DuckDB** -- Embedded analytical SQL engine. Queries CSV, JSON, and Parquet files directly without importing. Best for ad-hoc analysis, data profiling, ETL pipelines, and columnar workloads.
- **SQLite** -- Embedded relational database. Full SQL with triggers, views, FTS5 full-text search, and WAL mode. Best for persistent application databases, schema management, and transactional workloads.

**Data directory:** `/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/`

## Dependencies

| Tool | Purpose | Check Command | Install (macOS) |
|------|---------|---------------|-----------------|
| `duckdb` | Analytical SQL engine, direct file queries | `duckdb --version` | `brew install duckdb` |
| `sqlite3` | Relational database engine | `sqlite3 --version` | Built-in (`/usr/bin/sqlite3`) |
| `python3` | Programmatic database access via `sqlite3` module | `python3 --version` | Built-in or `brew install python` |

Verify all dependencies are available:

```bash
for cmd in duckdb sqlite3 python3; do
  command -v "$cmd" >/dev/null 2>&1 && echo "[OK] $cmd ($(command -v "$cmd"))" || echo "[MISSING] $cmd"
done
```

## Supabase MCP Tool Mapping

| Supabase MCP Tool | Local CLI Equivalent | Engine |
|---|---|---|
| `query` | `duckdb -c "SQL"` or `sqlite3 db.db "SQL"` | Both |
| `select` | `duckdb -c "SELECT ... FROM 'file.csv'"` | DuckDB |
| `insert` | `sqlite3 db.db "INSERT INTO ..."` | SQLite |
| `update` | `sqlite3 db.db "UPDATE ... SET ..."` | SQLite |
| `delete` | `sqlite3 db.db "DELETE FROM ... WHERE ..."` | SQLite |
| `create_table` | `sqlite3 db.db "CREATE TABLE ..."` | SQLite |
| `alter_table` | `sqlite3 db.db "ALTER TABLE ..."` | SQLite |
| `list_tables` | `sqlite3 db.db ".tables"` or `duckdb -c "SHOW TABLES"` | Both |
| `describe_table` | `sqlite3 db.db ".schema tablename"` or `duckdb -c "DESCRIBE tablename"` | Both |
| `run_migration` | `sqlite3 db.db < migration.sql` | SQLite |
| `export_data` | `duckdb -c "COPY (SELECT ...) TO 'out.csv'"` | DuckDB |

## Operations

### 1. query

**Supabase MCP tool:** `query` -- Execute arbitrary SQL against the database.

**Parameters:** `sql` (required)

**Local command (DuckDB -- ad-hoc queries, file queries):**

```bash
duckdb -c "SELECT 42 AS answer"
```

**Local command (SQLite -- persistent database):**

```bash
sqlite3 mydb.db "SELECT * FROM users LIMIT 10"
```

With formatted output:

```bash
# DuckDB -- default table output is already formatted
duckdb -c "SELECT * FROM 'data.csv' LIMIT 10"

# SQLite -- column mode with headers
sqlite3 -header -column mydb.db "SELECT * FROM users LIMIT 10"
```

Multi-statement queries:

```bash
# DuckDB
duckdb -c "
  CREATE TABLE temp AS SELECT * FROM 'input.csv';
  SELECT COUNT(*) FROM temp;
"

# SQLite
sqlite3 mydb.db << 'EOF'
.headers on
.mode column
SELECT * FROM users WHERE active = 1;
SELECT COUNT(*) AS total FROM orders;
EOF
```

---

### 2. select (Direct File Query)

**Supabase MCP tool:** `select` -- Query rows from a table with filters.

**DuckDB special power:** Query CSV, JSON, and Parquet files directly without importing.

**Local command:**

```bash
# Query a CSV file directly
duckdb -c "SELECT * FROM 'data.csv' WHERE age > 25 ORDER BY name"

# Query a JSON file
duckdb -c "SELECT * FROM 'records.json' WHERE status = 'active'"

# Query a Parquet file
duckdb -c "SELECT * FROM 'dataset.parquet' LIMIT 100"

# Query multiple CSV files with a glob pattern
duckdb -c "SELECT * FROM 'logs_*.csv' WHERE level = 'ERROR'"

# Query a remote Parquet file (requires network)
duckdb -c "SELECT * FROM 'https://example.com/data.parquet' LIMIT 10"

# Query with aggregation
duckdb -c "
  SELECT department, COUNT(*) AS headcount, AVG(salary) AS avg_salary
  FROM 'employees.csv'
  GROUP BY department
  ORDER BY headcount DESC
"
```

**SQLite equivalent (requires import first):**

```bash
sqlite3 mydb.db "SELECT * FROM users WHERE age > 25 ORDER BY name"
```

---

### 3. insert

**Supabase MCP tool:** `insert` -- Insert rows into a table.

**Local command:**

```bash
# Single row
sqlite3 mydb.db "INSERT INTO users (name, email, age) VALUES ('Alice', 'alice@example.com', 30)"

# Multiple rows
sqlite3 mydb.db << 'EOF'
INSERT INTO users (name, email, age) VALUES
  ('Bob', 'bob@example.com', 25),
  ('Carol', 'carol@example.com', 28),
  ('Dave', 'dave@example.com', 35);
EOF

# Insert from a CSV file (DuckDB)
duckdb mydb.duckdb -c "
  INSERT INTO users
  SELECT * FROM 'new_users.csv'
"

# Bulk import CSV into SQLite
sqlite3 mydb.db << 'EOF'
.mode csv
.import new_users.csv users
EOF
```

---

### 4. update

**Supabase MCP tool:** `update` -- Update existing rows in a table.

**Local command:**

```bash
# Update specific rows
sqlite3 mydb.db "UPDATE users SET active = 0 WHERE last_login < '2025-01-01'"

# Update with calculation
sqlite3 mydb.db "UPDATE products SET price = price * 1.1 WHERE category = 'electronics'"

# Update with subquery
sqlite3 mydb.db "
  UPDATE orders SET status = 'archived'
  WHERE customer_id IN (SELECT id FROM customers WHERE inactive = 1)
"
```

---

### 5. delete

**Supabase MCP tool:** `delete` -- Delete rows from a table.

**Local command:**

```bash
# Delete specific rows
sqlite3 mydb.db "DELETE FROM sessions WHERE expires_at < datetime('now')"

# Delete with confirmation (count first)
sqlite3 mydb.db "SELECT COUNT(*) FROM logs WHERE created_at < '2025-01-01'"
sqlite3 mydb.db "DELETE FROM logs WHERE created_at < '2025-01-01'"

# Delete all rows (truncate equivalent)
sqlite3 mydb.db "DELETE FROM temp_data"
```

---

### 6. create_table

**Supabase MCP tool:** `create_table` -- Create a new table with a specified schema.

**Local command (SQLite):**

```bash
sqlite3 mydb.db << 'EOF'
CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  age INTEGER,
  active INTEGER DEFAULT 1,
  created_at TEXT DEFAULT (datetime('now'))
);
EOF
```

**Local command (DuckDB):**

```bash
duckdb mydb.duckdb -c "
  CREATE TABLE IF NOT EXISTS users (
    id INTEGER PRIMARY KEY,
    name VARCHAR NOT NULL,
    email VARCHAR UNIQUE NOT NULL,
    age INTEGER,
    active BOOLEAN DEFAULT TRUE,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
  )
"
```

Create a table directly from a file (DuckDB):

```bash
duckdb mydb.duckdb -c "CREATE TABLE sales AS SELECT * FROM 'sales_data.csv'"
```

---

### 7. alter_table

**Supabase MCP tool:** `alter_table` -- Modify an existing table schema.

**Local command:**

```bash
# Add a column
sqlite3 mydb.db "ALTER TABLE users ADD COLUMN phone TEXT"

# Rename a column (SQLite 3.25+)
sqlite3 mydb.db "ALTER TABLE users RENAME COLUMN phone TO phone_number"

# Rename a table
sqlite3 mydb.db "ALTER TABLE users RENAME TO customers"

# DuckDB -- add column
duckdb mydb.duckdb -c "ALTER TABLE users ADD COLUMN phone VARCHAR"

# DuckDB -- drop column (not supported in SQLite)
duckdb mydb.duckdb -c "ALTER TABLE users DROP COLUMN phone"

# DuckDB -- change column type
duckdb mydb.duckdb -c "ALTER TABLE users ALTER COLUMN age TYPE BIGINT"
```

> **Note:** SQLite does not support `DROP COLUMN` prior to version 3.35.0 or `ALTER COLUMN TYPE`. For older SQLite versions, recreate the table:

```bash
sqlite3 mydb.db << 'EOF'
BEGIN TRANSACTION;
CREATE TABLE users_new (
  id INTEGER PRIMARY KEY,
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL
);
INSERT INTO users_new (id, name, email) SELECT id, name, email FROM users;
DROP TABLE users;
ALTER TABLE users_new RENAME TO users;
COMMIT;
EOF
```

---

### 8. list_tables

**Supabase MCP tool:** `list_tables` -- List all tables in the database.

**Local command (SQLite):**

```bash
# Simple list
sqlite3 mydb.db ".tables"

# Detailed list with SQL definitions
sqlite3 mydb.db "SELECT name, type FROM sqlite_master WHERE type='table' ORDER BY name"

# Include views
sqlite3 mydb.db "SELECT name, type FROM sqlite_master WHERE type IN ('table', 'view') ORDER BY name"
```

**Local command (DuckDB):**

```bash
# Show tables in current database
duckdb mydb.duckdb -c "SHOW TABLES"

# Show all tables with schema info
duckdb mydb.duckdb -c "SELECT table_name, table_type FROM information_schema.tables"
```

---

### 9. describe_table

**Supabase MCP tool:** `describe_table` -- Get the schema/structure of a table.

**Local command (SQLite):**

```bash
# Show CREATE statement
sqlite3 mydb.db ".schema users"

# Show column info with pragma
sqlite3 -header -column mydb.db "PRAGMA table_info(users)"

# Show indexes
sqlite3 mydb.db "PRAGMA index_list(users)"

# Show foreign keys
sqlite3 mydb.db "PRAGMA foreign_key_list(users)"
```

**Local command (DuckDB):**

```bash
# Describe table structure
duckdb mydb.duckdb -c "DESCRIBE users"

# Detailed column info
duckdb mydb.duckdb -c "SELECT * FROM information_schema.columns WHERE table_name = 'users'"

# Describe a CSV file without importing
duckdb -c "DESCRIBE SELECT * FROM 'data.csv'"
```

---

### 10. run_migration

**Supabase MCP tool:** `run_migration` -- Execute a migration SQL file against the database.

**Local command:**

```bash
# Run a migration file
sqlite3 mydb.db < migrations/001_create_users.sql

# Run with error handling
sqlite3 mydb.db ".read migrations/001_create_users.sql"

# Run all migrations in order
for f in migrations/*.sql; do
  echo "Running: $f"
  sqlite3 mydb.db < "$f" && echo "  OK" || echo "  FAILED"
done

# DuckDB migration
duckdb mydb.duckdb < migrations/001_create_tables.sql
```

Migration file example (`migrations/001_create_users.sql`):

```sql
-- Migration: 001_create_users
-- Date: 2026-02-13

BEGIN TRANSACTION;

CREATE TABLE IF NOT EXISTS schema_migrations (
  version INTEGER PRIMARY KEY,
  applied_at TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  created_at TEXT DEFAULT (datetime('now'))
);

INSERT INTO schema_migrations (version) VALUES (1);

COMMIT;
```

---

### 11. export_data

**Supabase MCP tool:** `export_data` -- Export query results to a file.

**Local command (DuckDB):**

```bash
# Export to CSV
duckdb -c "COPY (SELECT * FROM 'source.csv' WHERE active = 1) TO 'output.csv' (HEADER, DELIMITER ',')"

# Export to Parquet (columnar, compressed)
duckdb -c "COPY (SELECT * FROM 'source.csv') TO 'output.parquet' (FORMAT PARQUET)"

# Export to JSON
duckdb -c "COPY (SELECT * FROM 'source.csv') TO 'output.json'"

# Export with query from an existing database
duckdb mydb.duckdb -c "COPY (SELECT * FROM users WHERE active) TO 'users_export.csv' (HEADER)"
```

**Local command (SQLite):**

```bash
# Export to CSV
sqlite3 -header -csv mydb.db "SELECT * FROM users" > users_export.csv

# Export entire table
sqlite3 mydb.db << 'EOF'
.headers on
.mode csv
.output users_export.csv
SELECT * FROM users;
.output stdout
EOF

# Export as SQL dump
sqlite3 mydb.db ".dump users" > users_dump.sql

# Full database dump
sqlite3 mydb.db ".dump" > full_backup.sql
```

---

### 12. summarize (Data Profiling)

**DuckDB exclusive** -- No Supabase MCP equivalent. Quick statistical summary of any dataset.

**Local command:**

```bash
# Profile a CSV file
duckdb -c "SUMMARIZE SELECT * FROM 'data.csv'"

# Profile a table
duckdb mydb.duckdb -c "SUMMARIZE users"

# Profile with specific columns
duckdb -c "SUMMARIZE SELECT age, salary, department FROM 'employees.csv'"
```

Output includes: column name, type, min, max, unique count, nulls, and approximate percentiles.

---

### 13. pivot / unpivot

**DuckDB exclusive** -- Reshape data between wide and long formats.

**Local command:**

```bash
# Pivot: rows to columns
duckdb -c "
  PIVOT 'sales.csv'
  ON month
  USING SUM(revenue)
  GROUP BY product
"

# Unpivot: columns to rows
duckdb -c "
  UNPIVOT 'wide_data.csv'
  ON jan, feb, mar, apr
  INTO NAME month VALUE revenue
"
```

---

### 14. create_index

**No direct Supabase MCP equivalent** -- Create indexes for query performance.

**Local command:**

```bash
# Create an index
sqlite3 mydb.db "CREATE INDEX idx_users_email ON users(email)"

# Create a unique index
sqlite3 mydb.db "CREATE UNIQUE INDEX idx_users_email ON users(email)"

# Create a composite index
sqlite3 mydb.db "CREATE INDEX idx_orders_customer_date ON orders(customer_id, order_date)"

# List all indexes
sqlite3 mydb.db ".indexes"

# List indexes for a specific table
sqlite3 mydb.db ".indexes users"
```

---

### 15. full_text_search (FTS5)

**SQLite exclusive** -- Full-text search using the FTS5 extension.

**Local command:**

```bash
# Create an FTS5 virtual table
sqlite3 mydb.db "CREATE VIRTUAL TABLE docs_fts USING fts5(title, body, content=docs, content_rowid=id)"

# Populate FTS index
sqlite3 mydb.db "INSERT INTO docs_fts(rowid, title, body) SELECT id, title, body FROM docs"

# Search
sqlite3 -header -column mydb.db "SELECT * FROM docs_fts WHERE docs_fts MATCH 'database AND query' ORDER BY rank"

# Highlight matches
sqlite3 mydb.db "SELECT highlight(docs_fts, 1, '<b>', '</b>') FROM docs_fts WHERE docs_fts MATCH 'search term'"
```

## DuckDB Special Powers

Things DuckDB can do that SQLite cannot:

| Capability | Example |
|---|---|
| Query CSV/JSON/Parquet without importing | `SELECT * FROM 'data.csv'` |
| Read remote Parquet from URLs | `SELECT * FROM 'https://example.com/data.parquet'` |
| Glob patterns over multiple files | `SELECT * FROM 'logs_*.csv'` |
| `SUMMARIZE` for instant data profiling | `SUMMARIZE SELECT * FROM 'data.csv'` |
| `PIVOT` / `UNPIVOT` operations | See Operation 13 |
| Native Parquet export | `COPY (...) TO 'out.parquet' (FORMAT PARQUET)` |
| Aggregate over JSON arrays | `SELECT unnest(json_array) FROM 'data.json'` |
| Window functions with advanced frames | `ROWS BETWEEN ... AND ...` |
| Approximate aggregates | `APPROX_COUNT_DISTINCT(col)` |
| Built-in regex functions | `regexp_matches(col, 'pattern')` |

## Workflow Examples

### Workflow 1: Analyze a CSV dataset from scratch

Explore, profile, and extract insights from a CSV file without any setup.

```bash
# Preview the first few rows
duckdb -c "SELECT * FROM 'sales_2025.csv' LIMIT 5"

# Profile the entire dataset
duckdb -c "SUMMARIZE SELECT * FROM 'sales_2025.csv'"

# Count rows and check for nulls
duckdb -c "
  SELECT
    COUNT(*) AS total_rows,
    COUNT(*) - COUNT(region) AS null_regions,
    COUNT(DISTINCT product) AS unique_products
  FROM 'sales_2025.csv'
"

# Aggregate by category
duckdb -c "
  SELECT region, product,
    SUM(revenue) AS total_revenue,
    AVG(quantity) AS avg_quantity
  FROM 'sales_2025.csv'
  GROUP BY region, product
  ORDER BY total_revenue DESC
"

# Export results
duckdb -c "
  COPY (
    SELECT region, SUM(revenue) AS total
    FROM 'sales_2025.csv'
    GROUP BY region
  ) TO 'revenue_by_region.csv' (HEADER)
"
```

### Workflow 2: Build a persistent SQLite database from files

Import data, create schema, and set up a reusable database.

```bash
DATA_DIR="/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data"

# Create the database with schema
sqlite3 "$DATA_DIR/app.db" << 'EOF'
CREATE TABLE IF NOT EXISTS customers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL,
  email TEXT UNIQUE,
  tier TEXT DEFAULT 'free',
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  customer_id INTEGER REFERENCES customers(id),
  product TEXT NOT NULL,
  amount REAL NOT NULL,
  ordered_at TEXT DEFAULT (datetime('now'))
);

CREATE INDEX idx_orders_customer ON orders(customer_id);
CREATE INDEX idx_orders_date ON orders(ordered_at);
EOF

# Import customers from CSV
sqlite3 "$DATA_DIR/app.db" << 'EOF'
.mode csv
.import customers.csv customers
EOF

# Verify
sqlite3 -header -column "$DATA_DIR/app.db" "SELECT COUNT(*) AS customer_count FROM customers"
sqlite3 "$DATA_DIR/app.db" ".schema"
```

### Workflow 3: Convert between data formats (ETL pipeline)

Use DuckDB as a format conversion engine.

```bash
# CSV to Parquet
duckdb -c "COPY (SELECT * FROM 'raw_data.csv') TO 'optimized.parquet' (FORMAT PARQUET)"

# JSON to CSV
duckdb -c "COPY (SELECT * FROM 'api_response.json') TO 'flat_data.csv' (HEADER, DELIMITER ',')"

# Parquet to CSV (filtered)
duckdb -c "COPY (SELECT * FROM 'dataset.parquet' WHERE year = 2025) TO 'filtered_2025.csv' (HEADER)"

# Merge multiple CSVs into one Parquet
duckdb -c "COPY (SELECT * FROM 'monthly_*.csv') TO 'all_months.parquet' (FORMAT PARQUET)"

# CSV to SQLite (via DuckDB as intermediary)
duckdb -c "
  ATTACH 'output.db' AS sqlite_db (TYPE SQLITE);
  CREATE TABLE sqlite_db.imported AS SELECT * FROM 'source.csv';
"
```

### Workflow 4: Run database migrations with version tracking

Manage schema changes with a migrations table.

```bash
DB="/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/app.db"

# Initialize migrations tracking
sqlite3 "$DB" << 'EOF'
CREATE TABLE IF NOT EXISTS schema_migrations (
  version INTEGER PRIMARY KEY,
  name TEXT,
  applied_at TEXT DEFAULT (datetime('now'))
);
EOF

# Check current version
sqlite3 -header -column "$DB" "SELECT * FROM schema_migrations ORDER BY version DESC LIMIT 5"

# Apply a migration (idempotent)
NEXT_VERSION=2
sqlite3 "$DB" << EOF
BEGIN;
-- Guard: skip if already applied
SELECT CASE
  WHEN EXISTS (SELECT 1 FROM schema_migrations WHERE version = $NEXT_VERSION)
  THEN RAISE(ABORT, 'Migration $NEXT_VERSION already applied')
END;

-- Migration body
ALTER TABLE customers ADD COLUMN phone TEXT;
CREATE INDEX idx_customers_tier ON customers(tier);

-- Record the migration
INSERT INTO schema_migrations (version, name) VALUES ($NEXT_VERSION, 'add_phone_and_tier_index');
COMMIT;
EOF

# Verify
sqlite3 -header -column "$DB" "PRAGMA table_info(customers)"
```

### Workflow 5: Cross-query CSV and SQLite data with DuckDB

Join file-based data with an existing SQLite database.

```bash
DB="/Users/lucassaintlaurent/Desktop/Workspace/GitHubVault/OfflineMPCs/data/app.db"

# Attach SQLite database from DuckDB and join with a CSV
duckdb -c "
  ATTACH '$DB' AS app (TYPE SQLITE);
  SELECT
    c.name,
    c.tier,
    s.total_spent
  FROM app.customers c
  JOIN (
    SELECT customer_name, SUM(amount) AS total_spent
    FROM 'transactions.csv'
    GROUP BY customer_name
  ) s ON c.name = s.customer_name
  ORDER BY s.total_spent DESC
  LIMIT 20
"

# Export the joined result
duckdb -c "
  ATTACH '$DB' AS app (TYPE SQLITE);
  COPY (
    SELECT c.*, o.product, o.amount
    FROM app.customers c
    JOIN app.orders o ON c.id = o.customer_id
  ) TO 'customer_orders_report.csv' (HEADER)
"
```

## Troubleshooting

| Problem | Cause | Fix |
|---------|-------|-----|
| `duckdb: command not found` | DuckDB not installed | `brew install duckdb` |
| `Error: no such table` (SQLite) | Table does not exist or wrong database file | Check with `.tables`; verify the `.db` file path |
| `Error: no such table` (DuckDB) | Querying a file that does not exist | Verify the file path; use absolute paths if needed |
| CSV import column mismatch | CSV headers do not match table columns | Check with `head -1 data.csv`; use `.mode csv` before `.import` |
| `UNIQUE constraint failed` | Duplicate value in a unique column | Use `INSERT OR IGNORE` or `INSERT OR REPLACE` in SQLite |
| `database is locked` (SQLite) | Another process holds a write lock | Close other connections; consider WAL mode: `PRAGMA journal_mode=WAL` |
| DuckDB out of memory on large file | File exceeds available RAM | Add `SET memory_limit='2GB'` or process in chunks with `LIMIT/OFFSET` |
| SQLite `.import` treats first row as data | Missing `.headers on` before `.import` | Use `.import --skip 1 file.csv table` (SQLite 3.32+) or add `.mode csv` and `.headers on` |
| Parquet read fails | DuckDB version too old for the Parquet format | `brew upgrade duckdb` |
| JSON query returns nulls | Nested JSON structure not flattened | Use `unnest()` or `json_extract()` to access nested fields |
| Python `sqlite3` module missing | Rare on macOS, possible on minimal Linux | `apt install python3-dev libsqlite3-dev` or use system `sqlite3` CLI |
| DuckDB cannot attach SQLite database | SQLite extension not loaded | Run `INSTALL sqlite; LOAD sqlite;` before `ATTACH` |

## Update Procedure

DuckDB and SQLite are updated through your system package manager. There is no upstream MCP server to track.

```bash
# Update DuckDB
brew upgrade duckdb

# Check SQLite version (system binary, updated with macOS)
sqlite3 --version

# Update Python (if using python3 sqlite3 module)
brew upgrade python

# Verify versions after update
duckdb --version
sqlite3 --version
python3 -c "import sqlite3; print(f'Python sqlite3 module: {sqlite3.sqlite_version}')"
```

To check if the upstream Supabase MCP server has added new self-hostable tools:

1. Review the tool list at `https://github.com/supabase-community/supabase-mcp`
2. Compare against the 15 operations documented above
3. Map any new self-hostable tool to its DuckDB or SQLite CLI equivalent
4. Add a new `### N. tool_name` section under **Operations**
5. Update the tool count in the **Overview** section
