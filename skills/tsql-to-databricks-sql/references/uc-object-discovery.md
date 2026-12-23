# Find the UC object for each reference

Use this procedure in Phase 2 for each reference in a source object. The queries are in `tools/uc_discovery.sql`. All queries are read-only. You can run them without approval.

## 1. Order of resolution

Do these steps in sequence. Stop at the first step that gives a result.

1. The reference is another source object in `input/`. Use its target name. It is an internal dependency.
2. `config/target.yaml` has the reference in `table_mapping`. Use that mapping.
3. `config/decisions.md` has a confirmed answer for the reference. Use that answer.
4. `source_tables.default_target` is set, and the normalized name exists there. Suggest it and ask for confirmation.
5. Run the discovery queries. Score each candidate (section 2). Ask the user (section 3).

## 2. Score a candidate

Normalize the SQL Server name: remove the prefixes `tbl_`, `vw_`, `v_`, `fn_`, `udf_`, `usp_` and `sp_`. Change CamelCase to snake_case. Change all letters to lowercase.

| Evidence | Points |
|---|---|
| Name is equal to the source name or the normalized name | 40 |
| Name has a Levenshtein distance of 3 or less from the normalized name | 20 |
| Catalog is in `search_catalogs`, or schema has the same layer as `default_target` | 10 |
| Column coverage: points = 40 x (source columns found / source columns used) | 0 to 40 |
| Object type agrees (table or view for a table, function for a function) | 10 |

To compare columns, normalize the source column names in the same way.

## 3. Ask the user

| Result | Action |
|---|---|
| One candidate has 80 points or more, and the next candidate has 20 points fewer or less | Suggest the candidate. Ask for confirmation. |
| Two or more candidates have 50 points or more | Show the best three. Ask the user to select one. |
| No candidate has 50 points or more | Ask if the object has a different name, if it must also be migrated, or if it is out of scope. |
| A candidate has the correct name but column coverage is less than 100% | Show the missing columns. Ask for the column mapping. |

Use this format:

```
Q1. Which UC object replaces dbo.Orders?
  1) dev_catalog.bronze.orders (score 95: name normalized, 9 of 9 columns)
  2) dev_catalog.silver.orders_clean (score 60: name similar, 7 of 9 columns)
  3) Other: type the full name
  Suggested: 1. Same name and all columns found.
```

```
Q2. dev_catalog.bronze.orders does not have 2 columns that dbo.Orders uses. Which columns replace them?
  OrderDt     -> 1) order_date  2) order_ts  3) Other
  CustCode    -> 1) customer_code  2) Other
  Suggested: order_date, customer_code. Same meaning, normalized names.
```

## 4. Record the answer

After the user confirms:
1. Add the mapping to `source_tables.table_mapping` or `column_mapping` in `config/target.yaml`.
2. Add a line to `config/decisions.md`.
3. Use the same mapping for all source objects. Do not ask again.

## 5. Check the data types

When you find the mapping, compare the data types. These differences change results. Write them in the inventory:
- A SQL Server `BIT` column that is `BOOLEAN` in UC. The comparison `= 1` must change.
- A `DATETIME` column that is `TIMESTAMP` in UC and not `TIMESTAMP_NTZ`.
- A `CHAR(n)` column with trailing spaces in UC.
- A key column that has a different type. Joins use implicit casts.
