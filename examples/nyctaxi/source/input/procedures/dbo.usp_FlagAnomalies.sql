-- Procedure that writes. Risks: RAISERROR validation, WHILE loop over dates,
-- DELETE and INSERT for each day, @@ROWCOUNT sum, final result set, default parameter.
CREATE PROCEDURE dbo.usp_FlagAnomalies
    @FromDay        DATE,
    @ToDay          DATE,
    @MaxFarePerMile FLOAT = 50
AS
BEGIN
    SET NOCOUNT ON;

    IF @FromDay > @ToDay
    BEGIN
        RAISERROR('FromDay must be before or equal to ToDay', 16, 1);
        RETURN;
    END

    DECLARE @Day DATE = @FromDay;
    DECLARE @Total INT = 0;

    WHILE @Day <= @ToDay
    BEGIN
        DELETE FROM dbo.TripAnomaly WHERE TripDate = @Day;

        INSERT INTO dbo.TripAnomaly (TripDate, TpepPickupDatetime, PickupZip, Reason)
        SELECT @Day,
               t.TpepPickupDatetime,
               t.PickupZip,
               CASE WHEN t.TpepDropoffDatetime < t.TpepPickupDatetime THEN 'NEGATIVE_DURATION'
                    ELSE 'HIGH_FARE_PER_MILE' END
        FROM dbo.Trips t
        WHERE CAST(t.TpepPickupDatetime AS DATE) = @Day
          AND (t.TpepDropoffDatetime < t.TpepPickupDatetime
               -- CASE guards the division. SQL Server does not guarantee the evaluation sequence of AND.
               OR CASE WHEN t.TripDistance > 0 THEN t.FareAmount / t.TripDistance END > @MaxFarePerMile);

        SET @Total = @Total + @@ROWCOUNT;
        SET @Day = DATEADD(DAY, 1, @Day);
    END

    SELECT @Total AS AnomaliesFlagged;
END
GO
