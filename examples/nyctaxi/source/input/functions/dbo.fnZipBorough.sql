-- Scalar UDF with variables and IF ... ELSE IF. The range for Brooklyn is inside the range for Queens.
-- The sequence of the tests is part of the logic.
CREATE FUNCTION dbo.fnZipBorough (@Zip INT)
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @Borough VARCHAR(20);

    IF @Zip IS NULL
        SET @Borough = 'Unknown'
    ELSE IF @Zip BETWEEN 10001 AND 10282
        SET @Borough = 'Manhattan'
    ELSE IF @Zip BETWEEN 10301 AND 10314
        SET @Borough = 'Staten Island'
    ELSE IF @Zip BETWEEN 10451 AND 10475
        SET @Borough = 'Bronx'
    ELSE IF @Zip BETWEEN 11201 AND 11256
        SET @Borough = 'Brooklyn'
    ELSE IF @Zip BETWEEN 11004 AND 11697
        SET @Borough = 'Queens'
    ELSE
        SET @Borough = 'Outside NYC';

    RETURN @Borough;
END
GO
