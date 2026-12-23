-- ============================================================================
-- Source     : input/procedures/dbo.usp_LoadDailySales.sql (procedure)
-- Target     : dev_catalog.sales.usp_load_daily_sales (UC procedure)
-- Status     : REVIEW
-- Depends on : dev_catalog.bronze.sales_transaction, dev_catalog.sales.daily_sales,
--              dev_catalog.sales.sales_alert
-- Changes    : #daily changed to a subquery in each statement (G36).
--              UPDATE ... FROM and INSERT ... NOT EXISTS changed to one MERGE.
--              Cursor changed to one INSERT ... SELECT.
--              TRY/CATCH removed. The error goes to the caller, as in the source.
--              G32: parameters have the prefix p_.
--              G35: @@ROWCOUNT gave the inserted rows only. The count occurs before the MERGE.
--              G13: GETDATE() changed to localtimestamp().
--              REVIEW: the source used one transaction for two tables (see below).
-- ============================================================================
CREATE OR REPLACE PROCEDURE dev_catalog.sales.usp_load_daily_sales(
    IN  p_load_date   DATE,
    OUT p_rows_loaded BIGINT
)
LANGUAGE SQL
SQL SECURITY INVOKER
COMMENT 'Migrated from dbo.usp_LoadDailySales'
AS BEGIN
  -- Rows that the MERGE will insert. The source returned this count with @@ROWCOUNT.
  SET p_rows_loaded = (
    SELECT count(*)
    FROM (SELECT order_id
          FROM dev_catalog.bronze.sales_transaction
          WHERE CAST(transaction_date AS DATE) = p_load_date
          GROUP BY order_id) AS d
    WHERE NOT EXISTS (
      SELECT 1 FROM dev_catalog.sales.daily_sales AS x
      WHERE x.order_id = d.order_id AND x.load_date = p_load_date));

  -- REVIEW: G13. localtimestamp() uses the session time zone. GETDATE() used the server time zone.
  MERGE INTO dev_catalog.sales.daily_sales AS t
  USING (SELECT order_id, sum(amount) AS amount
         FROM dev_catalog.bronze.sales_transaction
         WHERE CAST(transaction_date AS DATE) = p_load_date
         GROUP BY order_id) AS s
    ON t.order_id = s.order_id AND t.load_date = p_load_date
  WHEN MATCHED THEN UPDATE SET
    t.amount = s.amount,
    t.updated_at = localtimestamp()
  WHEN NOT MATCHED THEN INSERT (order_id, load_date, amount, updated_at)
    VALUES (s.order_id, p_load_date, s.amount, localtimestamp());

  -- REVIEW: the source used one transaction for daily_sales and sales_alert.
  -- If this INSERT fails, daily_sales keeps the new rows and sales_alert has no alerts.
  -- A new run with the same p_load_date gives the correct state.
  INSERT INTO dev_catalog.sales.sales_alert (order_id, load_date, reason)
  SELECT order_id, p_load_date, 'NEGATIVE'
  FROM (SELECT order_id, sum(amount) AS amount
        FROM dev_catalog.bronze.sales_transaction
        WHERE CAST(transaction_date AS DATE) = p_load_date
        GROUP BY order_id) AS d
  WHERE amount < 0;
END;
