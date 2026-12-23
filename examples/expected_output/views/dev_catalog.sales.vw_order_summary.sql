-- ============================================================================
-- Source     : input/views/dbo.vw_OrderSummary.sql (view)
-- Target     : dev_catalog.sales.vw_order_summary (view)
-- Status     : REVIEW
-- Depends on : dev_catalog.sales.fn_format_order_number, dev_catalog.bronze.orders,
--              dev_catalog.bronze.customer
-- Changes    : Removed TOP 100 PERCENT, ORDER BY, SCHEMABINDING and NOLOCK.
--              G01, G03: join and status filter use rtrim and UTF8_LCASE (target.yaml).
--              G04: LEN changed to length(rtrim()).
--              G05: CONCAT changed to concat_ws('', ...). Two spaces stay when middle_name is NULL.
--              G07: integer division changed to div.
--              G09: DATEDIFF(month) changed to a month boundary count.
-- ============================================================================
CREATE OR REPLACE VIEW dev_catalog.sales.vw_order_summary
COMMENT 'Migrated from dbo.vw_OrderSummary'
AS
SELECT
  o.order_id,
  dev_catalog.sales.fn_format_order_number(o.channel_code, o.order_id)          AS order_number,
  concat_ws('', c.first_name, ' ', c.middle_name, ' ', c.last_name)            AS customer_name,
  coalesce(o.total_amount, 0)                                                   AS total_amount,
  o.total_units div o.installments                                              AS units_per_installment,
  (year(o.delivery_date) * 12 + month(o.delivery_date))
    - (year(o.order_date) * 12 + month(o.order_date))                           AS months_to_deliver,
  CASE WHEN rtrim(o.status) COLLATE UTF8_LCASE = 'a' THEN 'Active' ELSE 'Inactive' END AS status_desc
FROM dev_catalog.bronze.orders AS o
JOIN dev_catalog.bronze.customer AS c
  ON rtrim(c.customer_code) COLLATE UTF8_LCASE = rtrim(o.customer_code) COLLATE UTF8_LCASE
WHERE length(rtrim(o.external_ref)) > 0;
