USE [InfinityBilling_UW];
GO

/*
    The revised listing used only MonthlyBilling, which excludes servicing
    projects such as project 695 / project name 2128. Select the tracker ledger
    by project subdomain without changing historical WBT handling.
*/
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetYettobebilled_Revised_New_1'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetYettobebilled_Revised_New_1 was not found.', 1;

SET @Definition = REPLACE
(
    @Definition,
    N'INNER JOIN InfinityERP.dbo.OLTracking_MonthlyBilling billing
        ON billing.ProjectID = pending.ProjectID
       AND billing.BillingYear = YEAR(pending.BillingMonth)
       AND billing.BillingMonth = MONTH(pending.BillingMonth)
       AND billing.IsVerified = 1',
    N'INNER JOIN
    (
        SELECT ProjectID, ItemID, BillingYear, BillingMonth,
               CAST(15 AS INT) AS SourceSubdomainID
        FROM InfinityERP.dbo.OLTracking_MonthlyBilling
        WHERE IsVerified = 1

        UNION ALL

        SELECT ProjectID, ItemID, YEAR(PeriodFrom), MONTH(PeriodFrom),
               CAST(19 AS INT) AS SourceSubdomainID
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling
        WHERE IsBilled = 1
    ) billing
        ON billing.ProjectID = pending.ProjectID
       AND billing.BillingYear = YEAR(pending.BillingMonth)
       AND billing.BillingMonth = MONTH(pending.BillingMonth)'
);

SET @Definition = REPLACE
(
    @Definition,
    N'AND project.SubdomainID IN (15, 19)',
    N'AND project.SubdomainID = billing.SourceSubdomainID'
);

IF CHARINDEX(N'OLTracking_UnderwritingBilling', @Definition) = 0
   OR CHARINDEX(N'project.SubdomainID = billing.SourceSubdomainID', @Definition) = 0
    THROW 50001, 'The new-tracker listing section was not updated.', 1;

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
