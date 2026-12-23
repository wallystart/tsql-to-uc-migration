-- Inline table-valued function. It calls a scalar UDF and divides FLOAT values.
CREATE FUNCTION dbo.fnTripsByDay (@Day DATE)
RETURNS TABLE
AS
RETURN
(
    SELECT
        t.TpepPickupDatetime,
        t.TpepDropoffDatetime,
        t.TripDistance,
        t.FareAmount,
        t.PickupZip,
        t.DropoffZip,
        dbo.fnTripMinutes(t.TpepPickupDatetime, t.TpepDropoffDatetime) AS TripMinutes,
        CASE WHEN t.TripDistance > 0 THEN ROUND(t.FareAmount / t.TripDistance, 2) END AS FarePerMile
    FROM dbo.Trips AS t
    WHERE CAST(t.TpepPickupDatetime AS DATE) = @Day
);
GO
