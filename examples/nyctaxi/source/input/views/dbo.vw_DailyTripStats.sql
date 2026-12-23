-- View. Risks: DATENAME and DATEPART(weekday) depend on session settings,
-- AVG of INT gives INT, integer division for the percentage.
CREATE VIEW dbo.vw_DailyTripStats
AS
SELECT
    CAST(TpepPickupDatetime AS DATE)                                      AS TripDate,
    DATENAME(weekday, TpepPickupDatetime)                                 AS WeekdayName,
    DATEPART(weekday, TpepPickupDatetime)                                 AS WeekdayNumber,
    COUNT(*)                                                              AS Trips,
    SUM(CAST(FareAmount AS DECIMAL(12,2)))                                AS TotalFare,
    AVG(dbo.fnTripMinutes(TpepPickupDatetime, TpepDropoffDatetime))       AS AvgMinutes,
    SUM(CASE WHEN TripDistance = 0 THEN 1 ELSE 0 END) * 100 / COUNT(*)    AS PctZeroDistance
FROM dbo.Trips
GROUP BY
    CAST(TpepPickupDatetime AS DATE),
    DATENAME(weekday, TpepPickupDatetime),
    DATEPART(weekday, TpepPickupDatetime);
GO
