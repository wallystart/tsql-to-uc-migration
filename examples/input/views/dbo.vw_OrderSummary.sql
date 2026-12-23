-- Example source object. It has these risks on purpose:
-- case-insensitive join, CONCAT with NULL, integer division, DATEDIFF(month),
-- LEN with trailing spaces, TOP 100 PERCENT with ORDER BY, NOLOCK, a scalar UDF call.
CREATE VIEW [dbo].[vw_OrderSummary]
WITH SCHEMABINDING
AS
SELECT TOP 100 PERCENT
    o.[OrderId],
    dbo.fn_FormatOrderNumber(o.ChannelCode, o.OrderId)          AS OrderNumber,
    CONCAT(c.FirstName, ' ', c.MiddleName, ' ', c.LastName)      AS CustomerName,
    ISNULL(o.TotalAmount, 0)                                     AS TotalAmount,
    o.TotalUnits / o.Installments                                AS UnitsPerInstallment, -- both INT
    DATEDIFF(month, o.OrderDate, o.DeliveryDate)                 AS MonthsToDeliver,
    CASE WHEN o.Status = 'a' THEN 'Active' ELSE 'Inactive' END   AS StatusDesc
FROM dbo.Orders   o WITH (NOLOCK)
JOIN dbo.Customer c WITH (NOLOCK) ON c.CustomerCode = o.CustomerCode
WHERE LEN(o.ExternalRef) > 0
ORDER BY o.OrderId;
GO
