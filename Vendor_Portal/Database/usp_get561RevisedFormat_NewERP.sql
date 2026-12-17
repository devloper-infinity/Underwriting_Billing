/*
    SQL Server 2016. Deploy to InfinityBilling_UW.
    Patches only project 70 / project name 561. Historical 561 billing keeps
    the original WBT reload; November 2026 onward uses mapped new ERP rows.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_get561RevisedFormat', N'P'));

IF @Definition IS NULL
    THROW 50100, 'dbo.usp_get561RevisedFormat was not found.', 1;

IF @Definition NOT LIKE N'%NewERP561%'
BEGIN
    DECLARE @LegacyStart INT = CHARINDEX(
        N'if exists(select * from InfinityBilling_OrderDetail', @Definition);
    DECLARE @CteStart INT = CHARINDEX(N';with cte as', @Definition, @LegacyStart);

    IF @LegacyStart = 0 OR @CteStart = 0
        THROW 50101, 'The project 561 WBT loading block could not be identified.', 1;

    -- Close the historical-only branch immediately before the existing CTE.
    SET @Definition = STUFF
    (
        @Definition,
        @CteStart,
        0,
        N'END -- NewERP561 historical branch

'
    );

    -- For the new period, synchronize ERP rows. Otherwise execute the
    -- original WBT delete/reload block unchanged.
    SET @Definition = STUFF
    (
        @Definition,
        @LegacyStart,
        0,
        N'IF @FromDate >= CONVERT(DATE, ''20261101'', 112)
BEGIN
    EXEC dbo.usp_SyncNewERPTrackerBilling 70, @BillingPeriod;
END
ELSE
BEGIN
'
    );

    -- The existing 561 formatter reads InfinityBilling_OrderDetail. Isolate
    -- the source so retained WBT rows cannot mix with new ERP rows.
    DECLARE @CteAfterPatch INT = CHARINDEX(N';with cte as', @Definition);
    DECLARE @CteWhere INT = CHARINDEX(N'where W.ProjectId=70', @Definition, @CteAfterPatch);
    DECLARE @DatePredicate INT = CHARINDEX(N'@FromDate and @ToDate', @Definition, @CteWhere);

    IF @CteWhere = 0 OR @DatePredicate = 0
        THROW 50102, 'The project 561 detail filter could not be identified.', 1;

    SET @DatePredicate = @DatePredicate + LEN(N'@FromDate and @ToDate');
    SET @Definition = STUFF
    (
        @Definition,
        @DatePredicate,
        0,
        N'
and
(
    (@FromDate < CONVERT(DATE, ''20261101'', 112)
        and NULLIF(LTRIM(RTRIM(W.Temp181)), '''') is null)
    or
    (@FromDate >= CONVERT(DATE, ''20261101'', 112)
        and NULLIF(LTRIM(RTRIM(W.Temp181)), '''') is not null)
)'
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
        THROW 50103, 'Unexpected project 561 procedure definition.', 1;
END;

BEGIN TRANSACTION;
EXEC sys.sp_executesql @Definition;
COMMIT TRANSACTION;
GO
