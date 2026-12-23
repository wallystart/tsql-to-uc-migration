-- Scalar UDF. DATEDIFF(MINUTE) counts minute boundaries, not full minutes.
-- 10:00:59 to 10:01:00 gives 1.
CREATE FUNCTION dbo.fnTripMinutes (@Start DATETIME2(0), @End DATETIME2(0))
RETURNS INT
AS
BEGIN
    RETURN DATEDIFF(MINUTE, @Start, @End);
END
GO
