-- View. Risks: the filter uses a lowercase literal with a case-insensitive collation,
-- ISNULL on an aggregate, a scalar UDF in GROUP BY.
CREATE VIEW dbo.vw_BoroughFlows
AS
SELECT
    dbo.fnZipBorough(PickupZip)                                              AS PickupBorough,
    dbo.fnZipBorough(DropoffZip)                                             AS DropoffBorough,
    UPPER(LEFT(dbo.fnZipBorough(PickupZip), 3)) + '>' +
        UPPER(LEFT(dbo.fnZipBorough(DropoffZip), 3))                         AS RouteCode,
    COUNT(*)                                                                 AS Trips,
    ISNULL(SUM(FareAmount), 0)                                               AS TotalFare
FROM dbo.Trips
WHERE dbo.fnZipBorough(PickupZip) <> 'outside nyc'
GROUP BY dbo.fnZipBorough(PickupZip), dbo.fnZipBorough(DropoffZip);
GO
