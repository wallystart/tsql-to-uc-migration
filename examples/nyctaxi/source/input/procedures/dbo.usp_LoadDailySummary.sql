-- Procedure that writes. Risks: temp table, UPDATE ... FROM, INSERT ... NOT EXISTS,
-- @@ROWCOUNT, transaction, TRY/CATCH, GETDATE().
CREATE PROCEDURE dbo.usp_LoadDailySummary
    @Day          DATE,
    @RowsInserted INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRAN;

        SELECT dbo.fnZipBorough(PickupZip)          AS Borough,
               COUNT(*)                             AS Trips,
               SUM(CAST(FareAmount AS DECIMAL(12,2))) AS TotalFare
        INTO #day
        FROM dbo.Trips
        WHERE CAST(TpepPickupDatetime AS DATE) = @Day
        GROUP BY dbo.fnZipBorough(PickupZip);

        UPDATE s
           SET s.Trips     = d.Trips,
               s.TotalFare = d.TotalFare,
               s.UpdatedAt = GETDATE()
          FROM dbo.DailyBoroughSummary s
          JOIN #day d ON d.Borough = s.Borough
         WHERE s.TripDate = @Day;

        INSERT INTO dbo.DailyBoroughSummary (TripDate, Borough, Trips, TotalFare, UpdatedAt)
        SELECT @Day, d.Borough, d.Trips, d.TotalFare, GETDATE()
          FROM #day d
         WHERE NOT EXISTS (SELECT 1 FROM dbo.DailyBoroughSummary x
                            WHERE x.TripDate = @Day AND x.Borough = d.Borough);

        SET @RowsInserted = @@ROWCOUNT;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END
GO
