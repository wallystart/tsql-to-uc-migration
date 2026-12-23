-- ============================================================================
-- Run this script on the SOURCE SQL Server database.
-- Query 1 gives the definition of each view, function and procedure.
-- Query 2 gives the dependencies. Use it to check the agent inventory.
-- Query 3 gives the database collation. Write it in config/target.yaml.
-- Query 4 gives the columns and the types of the tables that the objects use.
-- Save each definition as input/<input_folder>/<file_name>.
-- Save the result of query 4 as input/tables/columns.csv, with the header row.
-- ============================================================================

-- 1) Definitions
SELECT
    s.name                          AS schema_name,
    o.name                          AS object_name,
    CASE o.type
        WHEN 'V'  THEN 'views'
        WHEN 'FN' THEN 'functions'  -- scalar
        WHEN 'IF' THEN 'functions'  -- inline table-valued
        WHEN 'TF' THEN 'functions'  -- multi-statement table-valued
        WHEN 'P'  THEN 'procedures'
    END                             AS input_folder,
    o.type_desc,
    s.name + '.' + o.name + '.sql'  AS file_name,
    m.definition,
    o.modify_date
FROM sys.objects     AS o
JOIN sys.schemas     AS s ON s.schema_id = o.schema_id
JOIN sys.sql_modules AS m ON m.object_id = o.object_id
WHERE o.type IN ('V', 'FN', 'IF', 'TF', 'P')
  AND o.is_ms_shipped = 0
ORDER BY input_folder, schema_name, object_name;

-- 2) Dependencies
SELECT
    OBJECT_SCHEMA_NAME(d.referencing_id) + '.' + OBJECT_NAME(d.referencing_id) AS referencing_object,
    COALESCE(d.referenced_server_name + '.', '')
      + COALESCE(d.referenced_database_name + '.', '')
      + COALESCE(d.referenced_schema_name, 'dbo') + '.' + d.referenced_entity_name AS referenced_object,
    d.referenced_class_desc,
    d.is_ambiguous
FROM sys.sql_expression_dependencies AS d
ORDER BY referencing_object, referenced_object;

-- 3) Database collation
SELECT DATABASEPROPERTYEX(DB_NAME(), 'Collation') AS database_collation;

-- 4) Columns and types of the referenced tables
-- This query finds the tables of this database that views, functions and procedures use.
-- It does not find a table that only dynamic SQL uses, or a table in another database.
-- Add these tables by hand. Use the list of query 2.
WITH referenced_tables AS (
    SELECT DISTINCT t.object_id, t.schema_id, t.name
    FROM sys.sql_expression_dependencies AS d
    JOIN sys.objects AS o ON o.object_id = d.referencing_id
                         AND o.type IN ('V', 'FN', 'IF', 'TF', 'P')
    JOIN sys.tables  AS t ON t.object_id = COALESCE(d.referenced_id,
             OBJECT_ID(QUOTENAME(COALESCE(d.referenced_schema_name, 'dbo')) + '.' + QUOTENAME(d.referenced_entity_name)))
    WHERE d.referenced_server_name IS NULL
      AND (d.referenced_database_name IS NULL OR d.referenced_database_name = DB_NAME())
)
SELECT
    s.name                          AS schema_name,
    r.name                          AS table_name,
    c.column_id,
    c.name                          AS column_name,
    UPPER(ty.name)
      + CASE
          WHEN ty.name IN ('varchar', 'char', 'varbinary', 'binary')
              THEN '(' + CASE WHEN c.max_length = -1 THEN 'MAX' ELSE CAST(c.max_length AS VARCHAR(10)) END + ')'
          WHEN ty.name IN ('nvarchar', 'nchar')
              THEN '(' + CASE WHEN c.max_length = -1 THEN 'MAX' ELSE CAST(c.max_length / 2 AS VARCHAR(10)) END + ')'
          WHEN ty.name IN ('decimal', 'numeric')
              THEN '(' + CAST(c.precision AS VARCHAR(10)) + ',' + CAST(c.scale AS VARCHAR(10)) + ')'
          WHEN ty.name IN ('datetime2', 'datetimeoffset', 'time')
              THEN '(' + CAST(c.scale AS VARCHAR(10)) + ')'
          ELSE ''
        END                         AS data_type,
    CASE WHEN c.is_nullable = 1 THEN 'YES' ELSE 'NO' END AS is_nullable,
    CASE WHEN EXISTS (
            SELECT 1
            FROM sys.indexes AS i
            JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
            WHERE i.object_id = c.object_id AND i.is_primary_key = 1 AND ic.column_id = c.column_id)
         THEN 'YES' ELSE 'NO' END   AS is_primary_key,
    c.collation_name
FROM referenced_tables AS r
JOIN sys.schemas AS s  ON s.schema_id = r.schema_id
JOIN sys.columns AS c  ON c.object_id = r.object_id
JOIN sys.types   AS ty ON ty.user_type_id = c.user_type_id
ORDER BY schema_name, table_name, c.column_id;

-- Note: "Results to Grid" in SSMS cuts long text. To export full definitions,
-- use "Results to File", or use Tasks > Generate Scripts (one file per object).
