USE [InfinityBilling_UW];
GO

/*
  Project 695 / 2128 loan-level costing.
  Loan Docs Inventory is stored as minutes and its configured rate is hourly,
  matching the established dynamic costing formula: rate * minutes / 60.
*/

/* Preserve the raw inventory minutes in the established billing/archive layout.
   This direct update intentionally avoids the legacy ERP mapping trigger. */
UPDATE detail
SET detail.Temp65=docs.FieldValue
FROM dbo.InfinityBilling_OrderDetail detail
INNER JOIN InfinityERP.dbo.OLTracking_Item item
    ON item.ProjectID=detail.ProjectID AND item.DealNumber=detail.Temp1 AND item.IsDeleted=0
INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue loan
    ON loan.ItemID=item.ItemID AND loan.FieldConfigId=390 AND loan.FieldValue=detail.Temp2
INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue docs
    ON docs.ItemID=item.ItemID AND docs.FieldConfigId=3906
WHERE detail.ProjectID=695;
GO

/* ---------- Live summary ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetAllMergedBilling'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetAllMergedBilling was not found.', 1;

IF CHARINDEX(N'@P695LoanDocsMinutes', @Definition) = 0
BEGIN
    SET @Definition = REPLACE
    (
        @Definition,
        N'        DECLARE @P695LoanDocsRate DECIMAL(18,2);',
        N'        DECLARE @P695LoanDocsRate DECIMAL(18,2);
        DECLARE @P695LoanDocsMinutes DECIMAL(18,2);'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'        SELECT @P695LoanDocsRate = CONVERT(DECIMAL(18,2), IBV_Remark)',
        N'        SELECT @P695LoanDocsMinutes = SUM
        (
            CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(value.FieldValue)), N'''')) = 1
                 THEN CONVERT(DECIMAL(18,2), value.FieldValue) ELSE 0 END
        )
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue value
            ON value.ItemID = billing.ItemID AND value.FieldConfigId = 3906
        WHERE billing.ProjectID = @ProjectID
          AND billing.PeriodFrom = @P695From
          AND billing.PeriodTo = @P695To
          AND billing.IsBilled = 1;

        SELECT @P695LoanDocsRate = CONVERT(DECIMAL(18,2), IBV_Remark)'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695LoanDocsRate, 0));',
        N'CONVERT(DECIMAL(18,2), (ISNULL(@P695LoanDocsMinutes, 0) / 60.0) * ISNULL(@P695LoanDocsRate, 0));'
    );

    IF CHARINDEX(N'@P695LoanDocsMinutes', @Definition) = 0
        THROW 50001, 'Project 695 summary formula could not be updated.', 1;

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO

/* ---------- Live Loan Details ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetLoanBillingDetails_Revised'));

IF @Definition IS NULL
    THROW 50002, 'dbo.usp_GetLoanBillingDetails_Revised was not found.', 1;

IF CHARINDEX(N'AS [Loan Docs Inventory Charges]', @Definition) = 0
BEGIN
    SET @Definition = REPLACE
    (
        @Definition,
        N'        DECLARE @P695From DATE = CONVERT(DATE, @P695Text, 106);',
        N'        DECLARE @P695From DATE = CONVERT(DATE, @P695Text, 106);
        DECLARE @P695BaseRate DECIMAL(18,2) = 0;
        DECLARE @P695DocsRate DECIMAL(18,2) = 0;

        SELECT @P695BaseRate = CASE WHEN ISNUMERIC(IBV_Remark) = 1
                                    THEN CONVERT(DECIMAL(18,2), IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId = @ProjectID
          AND IBV_ClientProcess = N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId = 1
          AND IBV_IsApplicable = N''Yes'';

        SELECT @P695DocsRate = CASE WHEN ISNUMERIC(IBV_Remark) = 1
                                    THEN CONVERT(DECIMAL(18,2), IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId = @ProjectID
          AND IBV_ClientProcess = N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId = 107
          AND IBV_IsApplicable = N''Yes'';'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'               loanDocsValue.FieldValue AS [Loan Docs Inventory]',
        N'               loanDocsValue.FieldValue AS [Loan Docs Inventory],
               @P695BaseRate AS Price,
               CONVERT(DECIMAL(18,2),
                   CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(loanDocsValue.FieldValue)), N'''')) = 1
                        THEN @P695DocsRate * CONVERT(DECIMAL(18,2), loanDocsValue.FieldValue) / 60.0
                        ELSE 0 END) AS [Loan Docs Inventory Charges],
               CONVERT(DECIMAL(18,2), @P695BaseRate +
                   CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(loanDocsValue.FieldValue)), N'''')) = 1
                        THEN @P695DocsRate * CONVERT(DECIMAL(18,2), loanDocsValue.FieldValue) / 60.0
                        ELSE 0 END) AS TotalCharges'
    );

    IF CHARINDEX(N'AS [Loan Docs Inventory Charges]', @Definition) = 0
       OR CHARINDEX(N'AS TotalCharges', @Definition) = 0
        THROW 50003, 'Project 695 loan-level charges could not be added.', 1;

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO

/* ---------- Sent-to-client archive ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_UpdateSendToClient_MonthlyBilling'));
DECLARE @BodyStart INT = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF @Definition IS NULL OR @BodyStart = 0
    THROW 50004, 'dbo.usp_UpdateSendToClient_MonthlyBilling body was not found.', 1;

IF CHARINDEX(N'Project 695 inventory archive preparation', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 695 inventory archive preparation */
    IF @ProjectID = 695
    BEGIN
        UPDATE detail
        SET detail.Temp65=docs.FieldValue
        FROM dbo.InfinityBilling_OrderDetail detail
        INNER JOIN InfinityERP.dbo.OLTracking_Item item
            ON item.ProjectID=detail.ProjectID AND item.DealNumber=detail.Temp1 AND item.IsDeleted=0
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue loan
            ON loan.ItemID=item.ItemID AND loan.FieldConfigId=390 AND loan.FieldValue=detail.Temp2
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue docs
            ON docs.ItemID=item.ItemID AND docs.FieldConfigId=3906
        WHERE detail.ProjectID=@ProjectID;
    END;
');

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO

/* ---------- Sent-to-client Excel/download ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetSentToClientMonthlyInvoiceExcel'));
DECLARE @BodyStart INT = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF @Definition IS NULL OR @BodyStart = 0
    THROW 50005, 'dbo.usp_GetSentToClientMonthlyInvoiceExcel body was not found.', 1;

IF CHARINDEX(N'Project 695 archived loan-level costing', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 695 archived loan-level costing */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695BaseRate DECIMAL(18,2) = 0;
        DECLARE @P695DocsRate DECIMAL(18,2) = 0;

        SELECT @P695BaseRate = CASE WHEN ISNUMERIC(IBV_Remark)=1 THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId=@ProjectID AND IBV_ClientProcess=N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId=1 AND IBV_IsApplicable=N''Yes'';

        SELECT @P695DocsRate = CASE WHEN ISNUMERIC(IBV_Remark)=1 THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId=@ProjectID AND IBV_ClientProcess=N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId=107 AND IBV_IsApplicable=N''Yes'';

        SELECT archived.TrackingSheetID,
               archived.Temp1 AS [Deal #], archived.Temp2 AS [Loan #1],
               archived.Temp6 AS [Order Date], archived.Temp41 AS [Dispatch Date],
               archived.Temp65 AS [Loan Docs Inventory], @P695BaseRate AS Price,
               CONVERT(DECIMAL(18,2), CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(archived.Temp65)),N''''))=1
                    THEN @P695DocsRate*CONVERT(DECIMAL(18,2),archived.Temp65)/60.0 ELSE 0 END)
                    AS [Loan Docs Inventory Charges],
               CONVERT(DECIMAL(18,2), @P695BaseRate + CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(archived.Temp65)),N''''))=1
                    THEN @P695DocsRate*CONVERT(DECIMAL(18,2),archived.Temp65)/60.0 ELSE 0 END) AS TotalCharges
        FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling archived
        WHERE archived.ProjectID=@ProjectID AND archived.BillingPeriod=@BillingPeriod
        ORDER BY archived.TrackingSheetID;

        SELECT ISNULL((SELECT TOP (1) CASE WHEN ISNUMERIC(NULLIF(Invoice_Amount,N''''))=1
                         THEN CONVERT(DECIMAL(18,2),Invoice_Amount) ELSE 0 END
                       FROM dbo.InfinityBilling_InvoiceMaster
                       WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod AND ISNULL(DFlag,0)=0
                       ORDER BY InvoiceID DESC),0) AS TotalCost;
        RETURN;
    END;
');

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO

/* ---------- Invoice summary/detail procedure ---------- */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetMergeInvoiceDetails_Revised'));
DECLARE @BodyStart INT = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF @Definition IS NULL OR @BodyStart = 0
    THROW 50006, 'dbo.usp_GetMergeInvoiceDetails_Revised body was not found.', 1;

/* The configured ERP database is on the same SQL instance. The obsolete
   four-part server reference prevents this procedure from recompiling. */
SET @Definition = REPLACE
(
    @Definition,
    N'[192.168.11.11,8989].InfinityERP.dbo.',
    N'InfinityERP.dbo.'
);

SET @BodyStart = CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF CHARINDEX(N'Project 695 invoice costing', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 695 invoice costing */
    IF @ProjectID = 695
    BEGIN
        DECLARE @P695BaseRate DECIMAL(18,2)=0, @P695DocsRate DECIMAL(18,2)=0;
        DECLARE @P695Count INT=0, @P695Minutes DECIMAL(18,2)=0;

        SELECT @P695BaseRate=CASE WHEN ISNUMERIC(IBV_Remark)=1 THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW WHERE IBV_ERPProjectId=@ProjectID
          AND IBV_ClientProcess=N''Limited Scope Mortgage Asset Review'' AND IBV_ParameterId=1 AND IBV_IsApplicable=N''Yes'';
        SELECT @P695DocsRate=CASE WHEN ISNUMERIC(IBV_Remark)=1 THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END
        FROM dbo.InfinityBilling_ParametersValuesCostingUW WHERE IBV_ERPProjectId=@ProjectID
          AND IBV_ClientProcess=N''Limited Scope Mortgage Asset Review'' AND IBV_ParameterId=107 AND IBV_IsApplicable=N''Yes'';

        IF EXISTS
        (
            SELECT 1 FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling
            WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod
        )
        BEGIN
            SELECT @P695Count=COUNT(*),
                   @P695Minutes=SUM(CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(Temp65)),N''''))=1
                                         THEN CONVERT(DECIMAL(18,2),Temp65) ELSE 0 END)
            FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling
            WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod;
        END
        ELSE
        BEGIN
            DECLARE @P695Sep INT=CHARINDEX(N''~'',@BillingPeriod);
            DECLARE @P695Text NVARCHAR(1000)=LTRIM(RTRIM(LEFT(@BillingPeriod,@P695Sep-1)));
            DECLARE @P695From DATE=CONVERT(DATE,@P695Text,106);

            SELECT @P695Count=COUNT(DISTINCT billing.ItemID),
                   @P695Minutes=SUM(CASE WHEN ISNUMERIC(NULLIF(LTRIM(RTRIM(value.FieldValue)),N''''))=1
                                         THEN CONVERT(DECIMAL(18,2),value.FieldValue) ELSE 0 END)
            FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
            LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue value
                ON value.ItemID=billing.ItemID AND value.FieldConfigId=3906
            WHERE billing.ProjectID=@ProjectID AND billing.PeriodFrom=@P695From
              AND billing.PeriodTo=EOMONTH(@P695From) AND billing.IsBilled=1;
        END;

        SELECT @BillingPeriod AS DealNo, @ProjectID AS ProjectId,
               N''Limited Scope Mortgage Asset Review'' AS Criteria,
               @P695Count AS LoanCount, @P695BaseRate AS Price,
               CONVERT(DECIMAL(18,2),@P695Count*@P695BaseRate) AS TotalCharges,
               CONVERT(DECIMAL(18,2),0) AS TotalHours
        UNION ALL
        SELECT @BillingPeriod,@ProjectID,N''Loan Docs Inventory'',@P695Count,@P695DocsRate,
               CONVERT(DECIMAL(18,2),ISNULL(@P695Minutes,0)*@P695DocsRate/60.0),
               CONVERT(DECIMAL(18,2),ISNULL(@P695Minutes,0)/60.0);
        RETURN;
    END;
');

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO
