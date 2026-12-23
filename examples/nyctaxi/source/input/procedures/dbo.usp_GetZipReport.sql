-- Read-only procedure. Risks: dynamic SQL with sp_executesql, a whitelist for ORDER BY,
-- TOP with ORDER BY, a result set as output. The kit converts it to a table function.
CREATE PROCEDURE dbo.usp_GetZipReport
    @Zip     INT,
    @OrderBy VARCHAR(20) = 'trips'
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @OrderColumn NVARCHAR(20) =
        CASE LOWER(@OrderBy) WHEN 'fare' THEN N'TotalFare' ELSE N'Trips' END;

    DECLARE @Sql NVARCHAR(MAX) = N'
        SELECT TOP 10
               DropoffZip,
               dbo.fnZipBorough(DropoffZip) AS DropoffBorough,
               COUNT(*)                     AS Trips,
               SUM(FareAmount)              AS TotalFare
        FROM dbo.Trips
        WHERE PickupZip = @pZip
        GROUP BY DropoffZip
        ORDER BY ' + QUOTENAME(@OrderColumn) + N' DESC, DropoffZip;';

    EXEC sp_executesql @Sql, N'@pZip INT', @pZip = @Zip;
END
GO
