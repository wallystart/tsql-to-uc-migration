-- ============================================================================
-- Source     : input/functions/dbo.fn_FormatOrderNumber.sql (scalar UDF)
-- Target     : dev_catalog.sales.fn_format_order_number (SQL UDF)
-- Status     : REVIEW
-- Depends on : none
-- Changes    : IF and variables changed to one CASE expression.
--              G04: LEN changed to length(rtrim()).
--              G31: VARCHAR(3) parameter cut changed to left(p_channel_code, 3).
--              REVIEW: order IDs with more than 8 digits give a different result.
-- ============================================================================
CREATE OR REPLACE FUNCTION dev_catalog.sales.fn_format_order_number(
    p_channel_code STRING,
    p_order_id     INT
)
RETURNS STRING
COMMENT 'Migrated from dbo.fn_FormatOrderNumber'
RETURN
  CASE
    WHEN p_channel_code IS NULL OR length(rtrim(left(p_channel_code, 3))) = 0 THEN 'GEN'
    ELSE upper(left(p_channel_code, 3))
  END
  || '-'
  -- REVIEW: source gives '0000000*' for IDs with more than 8 digits. lpad gives the first 8 digits.
  || lpad(CAST(p_order_id AS STRING), 8, '0');
