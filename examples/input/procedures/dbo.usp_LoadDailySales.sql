-- Example source object. It has these risks on purpose:
-- temp table, UPDATE ... FROM, transaction, TRY/CATCH, @@ROWCOUNT,
-- RAISERROR, and a cursor that can become set-based SQL.
CREATE PROCEDURE [dbo].[usp_LoadDailySales]
    @LoadDate   DATE,
    @RowsLoaded INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRAN;

        SELECT OrderId, SUM(Amount) AS Amount
        INTO #daily
        FROM dbo.SalesTransaction
        WHERE CAST(TransactionDate AS DATE) = @LoadDate
        GROUP BY OrderId;

        UPDATE ds
           SET ds.Amount    = d.Amount,
               ds.UpdatedAt = GETDATE()
          FROM dbo.DailySales ds
          JOIN #daily d ON d.OrderId = ds.OrderId
         WHERE ds.LoadDate = @LoadDate;

        INSERT INTO dbo.DailySales (OrderId, LoadDate, Amount, UpdatedAt)
        SELECT d.OrderId, @LoadDate, d.Amount, GETDATE()
          FROM #daily d
         WHERE NOT EXISTS (SELECT 1 FROM dbo.DailySales x
                            WHERE x.OrderId = d.OrderId AND x.LoadDate = @LoadDate);

        SET @RowsLoaded = @@ROWCOUNT;

        -- Make an alert for each order with a negative amount
        DECLARE @oid INT;
        DECLARE c CURSOR FOR SELECT OrderId FROM #daily WHERE Amount < 0;
        OPEN c;
        FETCH NEXT FROM c INTO @oid;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            INSERT INTO dbo.SalesAlert (OrderId, LoadDate, Reason) VALUES (@oid, @LoadDate, 'NEGATIVE');
            FETCH NEXT FROM c INTO @oid;
        END
        CLOSE c; DEALLOCATE c;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        DECLARE @msg NVARCHAR(4000) = ERROR_MESSAGE();
        RAISERROR(@msg, 16, 1);
    END CATCH
END
GO
