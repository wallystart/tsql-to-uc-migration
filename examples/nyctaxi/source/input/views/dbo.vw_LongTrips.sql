-- View. Risks: TOP 100 PERCENT with ORDER BY, CONCAT with NULL and INT values,
-- CONVERT style 112, a filter on the boundary count of DATEDIFF.
CREATE VIEW dbo.vw_LongTrips
AS
SELECT TOP 100 PERCENT
    TpepPickupDatetime,
    TpepDropoffDatetime,
    dbo.fnTripMinutes(TpepPickupDatetime, TpepDropoffDatetime)            AS TripMinutes,
    CONCAT(PickupZip, '-', DropoffZip)                                    AS ZipPair,
    TripDistance,
    FareAmount,
    CASE WHEN CONVERT(VARCHAR(8), TpepPickupDatetime, 112)
              <> CONVERT(VARCHAR(8), TpepDropoffDatetime, 112)
         THEN 1 ELSE 0 END                                                AS CrossesMidnight
FROM dbo.Trips
WHERE dbo.fnTripMinutes(TpepPickupDatetime, TpepDropoffDatetime) >= 60
ORDER BY TripMinutes DESC;
GO
