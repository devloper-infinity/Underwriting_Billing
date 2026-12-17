USE [InfinityBilling_UW];
GO

/* Keep project 217 deal-wise in usp_GetAllMergedBilling. */
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetAllMergedBilling'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetAllMergedBilling was not found.', 1;

SET @Definition = REPLACE
(
    @Definition,
    N'DECLARE @RequestedPeriodText nvarchar(1000) =
       LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX(''~'', @BillingPeriod) - 1)));',
    N'DECLARE @RequestedPeriodText nvarchar(1000) =
       CASE WHEN @ProjectID = 217
            THEN N''01-Nov-2026''
            ELSE LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX(''~'', @BillingPeriod) - 1)))
       END;'
);

SET @Definition = REPLACE
(
    @Definition,
    N'          (
              (
                  @RequestedPeriodFrom is null',
    N'          (
              (
                  @ProjectID = 217
                  AND detail.BillingPeriod = @BillingPeriod
                  AND NULLIF(LTRIM(RTRIM(detail.Temp181)), '''') IS NOT NULL
              )
              OR
              (
                  @RequestedPeriodFrom is null'
);

IF CHARINDEX(N'CASE WHEN @ProjectID = 217', @Definition) = 0
   OR CHARINDEX(N'@ProjectID = 217
                  AND detail.BillingPeriod = @BillingPeriod', @Definition) = 0
    THROW 50001, 'Project 217 deal-wise merged-billing section was not updated.', 1;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF
(
    @Definition,
    @CreatePosition,
    LEN(N'CREATE PROCEDURE'),
    N'ALTER PROCEDURE'
);

EXEC sys.sp_executesql @Definition;
GO
