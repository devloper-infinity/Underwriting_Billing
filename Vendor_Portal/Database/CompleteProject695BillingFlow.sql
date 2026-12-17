USE [InfinityBilling_UW];
GO

/* ---------- Summary/costing ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetAllMergedBilling'));
DECLARE @BodyStart INT = CHARINDEX(N'begin', LOWER(@Definition), CHARINDEX(N'@BillingPeriod', @Definition));

IF @Definition IS NULL OR @BodyStart = 0
    THROW 50000, 'usp_GetAllMergedBilling body was not found.', 1;

IF CHARINDEX(N'Project 695 direct monthly summary', @Definition) = 0
BEGIN
    SET @Definition = STUFF
    (
        @Definition,
        @BodyStart + LEN(N'begin'),
        0,
        N'
    /* Project 695 direct monthly summary */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695Separator INT = CHARINDEX(N''~'', @BillingPeriod);
        DECLARE @P695PeriodText NVARCHAR(1000);
        DECLARE @P695From DATE;
        DECLARE @P695To DATE;
        DECLARE @P695LoanCount INT;
        DECLARE @P695Rate DECIMAL(18,2);
        DECLARE @P695LoanDocsRate DECIMAL(18,2);

        IF @P695Separator = 0
            THROW 50695, ''Project 695 requires a monthly billing period.'', 1;

        SET @P695PeriodText = LTRIM(RTRIM(LEFT(@BillingPeriod, @P695Separator - 1)));
        IF ISDATE(@P695PeriodText) = 0
            THROW 50696, ''Project 695 billing period is invalid.'', 1;

        SET @P695From = CONVERT(DATE, @P695PeriodText, 106);
        SET @P695To = EOMONTH(@P695From);

        SELECT @P695LoanCount = COUNT(DISTINCT billing.ItemID)
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
        WHERE billing.ProjectID = @ProjectID
          AND billing.PeriodFrom = @P695From
          AND billing.PeriodTo = @P695To
          AND billing.IsBilled = 1;

        SELECT @P695Rate = CONVERT(DECIMAL(18,2), IBV_Remark)
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId = @ProjectID
          AND IBV_ClientProcess = N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId = 1
          AND ISNUMERIC(IBV_Remark) = 1;

        SELECT @P695LoanDocsRate = CONVERT(DECIMAL(18,2), IBV_Remark)
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId = @ProjectID
          AND IBV_ClientProcess = N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId = 107
          AND IBV_IsApplicable = N''Yes''
          AND ISNUMERIC(IBV_Remark) = 1;

        SELECT @ProjectID AS ProjectId,
               N''Limited Scope Mortgage Asset Review'' AS Criteria,
               ISNULL(@P695LoanCount, 0) AS LoanCount,
               ISNULL(@P695Rate, 0) AS Cost,
               CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695Rate, 0)) AS Total
        UNION ALL
        SELECT @ProjectID,
               N''Loan Docs Inventory'',
               ISNULL(@P695LoanCount, 0),
               ISNULL(@P695LoanDocsRate, 0),
               CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695LoanDocsRate, 0));
        RETURN;
    END;
'
    );
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO

/* ---------- Header loan count ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetActualLoanBilledCount'));
DECLARE @BodyStart INT = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF CHARINDEX(N'Project 695 servicing count', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 695 servicing count */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695Sep INT = CHARINDEX(N''~'', @BillingPeriod);
        DECLARE @P695Text NVARCHAR(1000) = LTRIM(RTRIM(LEFT(@BillingPeriod, @P695Sep - 1)));
        DECLARE @P695From DATE = CONVERT(DATE, @P695Text, 106);
        SELECT COUNT(DISTINCT ItemID) AS Counts
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling
        WHERE ProjectID = @ProjectID
          AND PeriodFrom = @P695From
          AND PeriodTo = EOMONTH(@P695From)
          AND IsBilled = 1;
        RETURN;
    END;
');
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO

/* ---------- Loan Details tab ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetLoanBillingDetails_Revised'));
DECLARE @BodyStart INT = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF CHARINDEX(N'Project 695 servicing loan details', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 695 servicing loan details */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695Sep INT = CHARINDEX(N''~'', @BillingPeriod);
        DECLARE @P695Text NVARCHAR(1000) = LTRIM(RTRIM(LEFT(@BillingPeriod, @P695Sep - 1)));
        DECLARE @P695From DATE = CONVERT(DATE, @P695Text, 106);

        SELECT billing.ItemID AS TrackingSheetID,
               item.DealNumber AS [Deal #],
               loanValue.FieldValue AS [Loan #1],
               orderValue.FieldValue AS [Order Date],
               dispatchValue.FieldValue AS [Dispatch Date],
               loanDocsValue.FieldValue AS [Loan Docs Inventory]
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
        INNER JOIN InfinityERP.dbo.OLTracking_Item item
            ON item.ProjectID = billing.ProjectID
           AND item.ItemID = billing.ItemID
           AND item.IsDeleted = 0
        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue loanValue
            ON loanValue.ItemID = billing.ItemID AND loanValue.FieldConfigId = 390
        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue orderValue
            ON orderValue.ItemID = billing.ItemID AND orderValue.FieldConfigId = 394
        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
            ON dispatchValue.ItemID = billing.ItemID AND dispatchValue.FieldConfigId = 399
        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue loanDocsValue
            ON loanDocsValue.ItemID = billing.ItemID AND loanDocsValue.FieldConfigId = 3906
        WHERE billing.ProjectID = @ProjectID
          AND billing.PeriodFrom = @P695From
          AND billing.PeriodTo = EOMONTH(@P695From)
          AND billing.IsBilled = 1
        ORDER BY billing.ItemID;
        RETURN;
    END;
');
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO

/* ---------- Verify Orders ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_VerifyBDMOrders'));
DECLARE @BodyStart INT = CHARINDEX(N'begin', LOWER(@Definition), CHARINDEX(N'as', LOWER(@Definition)));

IF CHARINDEX(N'Project 695 monthly verification', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'begin'), 0, N'
    /* Project 695 monthly verification */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695Sep INT = CHARINDEX(N''~'', @BillingPeriod);
        DECLARE @P695Text NVARCHAR(1000) = LTRIM(RTRIM(LEFT(@BillingPeriod, @P695Sep - 1)));
        DECLARE @P695From DATE = CONVERT(DATE, @P695Text, 106);

        UPDATE detail
        SET detail.IsVerify = 1,
            detail.IsVerifyBy = @AddedBy,
            detail.IsVerifyDate = REPLACE(CONVERT(NVARCHAR(12), GETDATE(), 106), N'' '', N''-'')
        FROM dbo.InfinityBilling_OrderDetail detail
        WHERE detail.ProjectID = @ProjectID
          AND EXISTS
          (
              SELECT 1
              FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
              WHERE billing.ProjectID = @ProjectID
                AND CONVERT(VARCHAR(50), billing.ItemID) = detail.Temp181
                AND billing.PeriodFrom = @P695From
                AND billing.PeriodTo = EOMONTH(@P695From)
                AND billing.IsBilled = 1
          );

        IF EXISTS
        (
            SELECT 1 FROM dbo.InfinityBilling_ProjectStatus
            WHERE ProjectID = @ProjectID AND PS_BillingPeriod = @BillingPeriod
        )
            UPDATE dbo.InfinityBilling_ProjectStatus
            SET PS_Status = N''Order''''s verified'', PS_UpdatedBy = @AddedBy,
                PS_UpdatedDate = GETDATE()
            WHERE ProjectID = @ProjectID AND PS_BillingPeriod = @BillingPeriod;
        ELSE
            INSERT dbo.InfinityBilling_ProjectStatus
                (ProjectID, PS_BillingPeriod, PS_Status, PS_AddedBy, PS_AddedDate)
            VALUES
                (@ProjectID, @BillingPeriod, N''Order''''s verified'', @AddedBy, GETDATE());

        RETURN 1;
    END;
');
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO
