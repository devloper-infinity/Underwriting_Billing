USE [InfinityBilling_UW];
GO

/*
    Project 217 (project name 667) remains deal-wise after the ERP cutoff.
    Its BillingPeriod contains the Deal # and must not be converted to a
    calendar month.  Historical rows continue to use OrderDetail.
*/
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetYettobebilled_Revised_New_1'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetYettobebilled_Revised_New_1 was not found.', 1;

DECLARE @FirstProject217Mention INT = CHARINDEX(N'PROJECT 217', @Definition);
DECLARE @SectionStart INT = CHARINDEX(N'PROJECT 217', @Definition, @FirstProject217Mention + 1);
DECLARE @SectionEnd INT = CHARINDEX(N'UNION ALL', @Definition, @SectionStart);

IF @SectionStart = 0 OR @SectionEnd = 0
    THROW 50001, 'Project 217 section was not located.', 1;

DECLARE @Section NVARCHAR(MAX) =
    SUBSTRING(@Definition, @SectionStart, @SectionEnd - @SectionStart);

SET @Section = REPLACE
(
    @Section,
    N'COUNT(O.TrackingSheetID)',
    N'MAX(DealCount.LoanCount)'
);

DECLARE @JoinStart INT = CHARINDEX(N'INNER JOIN InfinityBilling_OrderDetail O', @Section);
DECLARE @JoinEnd INT = CHARINDEX(N'LEFT JOIN InfinityERP.dbo.Project P', @Section, @JoinStart);

IF @JoinStart = 0 OR @JoinEnd = 0
    THROW 50002, 'Project 217 legacy source join was not located.', 1;

SET @Section = STUFF
(
    @Section,
    @JoinStart,
    @JoinEnd - @JoinStart,
    N'CROSS APPLY
    (
        SELECT
            CASE
                WHEN CAST(B.BillingSendDate AS DATE) >= CONVERT(DATE, ''20261101'', 112)
                THEN
                (
                    SELECT COUNT(DISTINCT U.ItemID)
                    FROM InfinityERP.dbo.OLTracking_UnderwritingBilling U
                    INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue DealValue
                        ON DealValue.ItemID = U.ItemID
                    INNER JOIN InfinityERP.dbo.WBT_ProjectTrackingFieldConfig DealConfig
                        ON DealConfig.FieldConfigId = DealValue.FieldConfigId
                       AND DealConfig.ProjectID = U.ProjectID
                       AND DealConfig.IsDeleted = 0
                       AND LOWER(REPLACE(REPLACE(REPLACE(DealConfig.FieldName,
                                 N'' '', N''''), N''-'', N''''), N''_'', N'''')) = N''deal#''
                    WHERE U.ProjectID = B.ProjectID
                      AND U.IsBilled = 1
                      AND DealValue.FieldValue = B.BillingPeriod
                )
                ELSE
                (
                    SELECT COUNT(O.TrackingSheetID)
                    FROM InfinityBilling_OrderDetail O
                    WHERE O.ProjectID = B.ProjectID
                      AND O.BillingPeriod = B.BillingPeriod
                )
            END AS LoanCount
    ) DealCount

    '
);

SET @Definition = STUFF
(
    @Definition,
    @SectionStart,
    @SectionEnd - @SectionStart,
    @Section
);

SET @Definition = REPLACE
(
    @Definition,
    N'WHERE B.ProjectID = 217',
    N'WHERE B.ProjectID = 217
      AND DealCount.LoanCount > 0'
);

IF CHARINDEX(N'MAX(DealCount.LoanCount)', @Definition) = 0
   OR CHARINDEX(N'OLTracking_UnderwritingBilling U', @Definition) = 0
    THROW 50003, 'Project 217 deal-wise section was not updated.', 1;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
IF @CreatePosition = 0
    THROW 50004, 'CREATE PROCEDURE header was not found.', 1;

SET @Definition = STUFF
(
    @Definition,
    @CreatePosition,
    LEN(N'CREATE PROCEDURE'),
    N'ALTER PROCEDURE'
);

EXEC sys.sp_executesql @Definition;
GO
