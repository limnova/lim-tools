-- Run in a fresh psql session against the disposable test database.
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL statement_timeout = '15s';
CREATE TEMP TABLE demo_pagination (
    id bigint PRIMARY KEY,
    name text NOT NULL,
    version bigint NOT NULL DEFAULT 1
) ON COMMIT DROP;
INSERT INTO pg_temp.demo_pagination (id, name)
SELECT i, 'Project ' || i FROM generate_series(1, 50000) AS series(i);
ANALYZE pg_temp.demo_pagination;

\echo 'A. OFFSET'
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, name, version FROM pg_temp.demo_pagination
ORDER BY id LIMIT 21 OFFSET 45000;

\echo 'B. Keyset'
EXPLAIN (ANALYZE, BUFFERS, TIMING OFF)
SELECT id, name, version FROM pg_temp.demo_pagination
WHERE id > 45000 ORDER BY id LIMIT 21;
ROLLBACK;
