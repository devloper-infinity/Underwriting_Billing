/*
    Deploy to InfinityBilling_UW.

    Project 602/2104 can bill the same deal more than once in a month.  The
    Yet-to-be-Billed aggregation counts only pending deal periods, whereas the
    merged summary and invoice count every stored billing occurrence.  For
    historical Project 602 months, display the same complete monthly count.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ProcedureName SYSNAME = N'dbo.usp_GetYettobebilled_Revised_New_1';
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(@ProcedureName, N'P'));

IF @Definition IS NULL
    THROW 50300, 'The Yet-to-be-Billed procedure was not found.', 1;

IF @Definition NOT LIKE N'%Project602HistoricalMonthlyCount%'
BEGIN
    DECLARE @NormalSection INT = CHARINDEX(N'NORMAL BILLING', UPPER(@Definition));
    DECLARE @LoanCountStart INT = CHARINDEX(N'N.LoanCount,', @Definition, @NormalSection);

    IF @NormalSection = 0 OR @LoanCountStart = 0
        THROW 50301, 'The normal billing LoanCount output could not be identified.', 1;

    DECLARE @Replacement NVARCHAR(MAX) = N'CASE
            -- Project602HistoricalMonthlyCount
            WHEN N.ProjectID = 602
             AND ISDATE(LEFT(N.BillingPeriod, 11)) = 1
             AND CONVERT(date, LEFT(N.BillingPeriod, 11), 106)
                    < CONVERT(date, ''20261101'', 112)
            THEN
            (
                SELECT COUNT(*)
                FROM dbo.InfinityBilling_OrderDetail historical
                WHERE historical.ProjectID = N.ProjectID
                  AND historical.Temp181 IS NULL
                  AND ISDATE(historical.BillingAddedDate) = 1
                  AND CONVERT(date, historical.BillingAddedDate, 106)
                        BETWEEN DATEADD
                        (
                            MONTH, 1,
                            CONVERT(date, LEFT(N.BillingPeriod, 11), 106)
                        )
                        AND EOMONTH
                        (
                            DATEADD
                            (
                                MONTH, 1,
                                CONVERT(date, LEFT(N.BillingPeriod, 11), 106)
                            )
                        )
            )
            ELSE N.LoanCount
        END AS LoanCount,';

    SET @Definition = STUFF
    (
        @Definition,
        @LoanCountStart,
        LEN(N'N.LoanCount,'),
        @Replacement
    );
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
IF @CreatePosition > 0
    SET @Definition = STUFF(@Definition, @CreatePosition,
                            LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
ELSE
BEGIN
    SET @CreatePosition = CHARINDEX(N'CREATE PROC', UPPER(@Definition));
    IF @CreatePosition > 0
        SET @Definition = STUFF(@Definition, @CreatePosition,
                                LEN(N'CREATE PROC'), N'ALTER PROC');
    ELSE
        THROW 50302, 'Unexpected Yet-to-be-Billed procedure definition.', 1;
END;

BEGIN TRANSACTION;
EXEC sys.sp_executesql @Definition;
COMMIT TRANSACTION;
GO
