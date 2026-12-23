-- ============================================================================
-- Read-only queries to find UC candidates for a SQL Server reference.
-- Run on the SQL warehouse. The agent replaces the :parameters.
-- system.information_schema shows only the objects that you can access.
-- ============================================================================

-- 1) Normalize a SQL Server name to the UC style.
--    OrderLines -> order_lines, tbl_Customer -> customer
--    The agent uses this expression in the queries below.
--    lower(regexp_replace(regexp_replace(:name, '^(tbl|vw|v|fn|udf|usp|sp)_', ''), '([a-z0-9])([A-Z])', '$1_$2'))

-- 2) Table and view candidates: exact name, normalized name, or similar name.
WITH ref AS (
  SELECT
    :ref_name AS raw_name,
    lower(regexp_replace(regexp_replace(:ref_name, '^(tbl|vw|v|fn|udf|usp|sp)_', ''),
                         '([a-z0-9])([A-Z])', '$1_$2')) AS norm_name
)
SELECT
  t.table_catalog, t.table_schema, t.table_name, t.table_type,
  CASE
    WHEN lower(t.table_name) = lower(r.raw_name) THEN 'exact'
    WHEN lower(t.table_name) = r.norm_name       THEN 'normalized'
    WHEN levenshtein(lower(t.table_name), r.norm_name) <= 3 THEN 'similar'
    ELSE 'contains'
  END AS name_match,
  levenshtein(lower(t.table_name), r.norm_name) AS name_distance
FROM system.information_schema.tables AS t
CROSS JOIN ref AS r
WHERE t.table_schema <> 'information_schema'
  AND (lower(t.table_name) = lower(r.raw_name)
       OR lower(t.table_name) = r.norm_name
       OR levenshtein(lower(t.table_name), r.norm_name) <= 3
       OR lower(t.table_name) LIKE concat('%', r.norm_name, '%'))
  -- Optional filter from config/target.yaml search_catalogs:
  -- AND t.table_catalog IN (:catalog_list)
ORDER BY name_distance, t.table_catalog, t.table_schema
LIMIT 20;

-- 3) Column coverage for one candidate.
--    :ref_columns is the list of columns that the source object uses, normalized.
SELECT
  c.column_name,
  c.full_data_type,
  array_contains(:ref_columns, lower(c.column_name)) AS used_by_source
FROM system.information_schema.columns AS c
WHERE c.table_catalog = :catalog
  AND c.table_schema  = :schema
  AND c.table_name    = :table
ORDER BY c.ordinal_position;

-- 4) Function and procedure candidates.
SELECT routine_catalog, routine_schema, routine_name, routine_type, data_type
FROM system.information_schema.routines
WHERE lower(routine_name) IN (lower(:ref_name),
        lower(regexp_replace(regexp_replace(:ref_name, '^(tbl|vw|v|fn|udf|usp|sp)_', ''),
                             '([a-z0-9])([A-Z])', '$1_$2')))
   OR levenshtein(lower(routine_name), lower(:ref_name)) <= 3
LIMIT 20;

-- 5) Table comment and owner. These help to choose between candidates.
SELECT table_catalog, table_schema, table_name, table_owner, comment, last_altered
FROM system.information_schema.tables
WHERE table_catalog = :catalog AND table_schema = :schema AND table_name = :table;
