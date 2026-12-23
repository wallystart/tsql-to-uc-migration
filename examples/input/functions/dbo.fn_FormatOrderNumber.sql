-- Example source object. Scalar UDF with variables and IF. It can become one expression.
CREATE FUNCTION [dbo].[fn_FormatOrderNumber] (@ChannelCode VARCHAR(3), @OrderId INT)
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @prefix VARCHAR(3);

    IF @ChannelCode IS NULL OR LEN(@ChannelCode) = 0
        SET @prefix = 'GEN'
    ELSE
        SET @prefix = UPPER(@ChannelCode);

    RETURN @prefix + '-' + RIGHT(REPLICATE('0', 8) + CAST(@OrderId AS VARCHAR(8)), 8);
END
GO
