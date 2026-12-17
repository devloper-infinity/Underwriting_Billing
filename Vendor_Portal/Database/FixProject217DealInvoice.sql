USE [InfinityBilling_UW];
GO

/* Project 217 / 667 deal invoices must use the same validated costing rows
   displayed by SentToAccounts_Revised. */
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetMergeInvoiceDetails_Revised'));
DECLARE @BodyStart INT =
    CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF @Definition IS NULL OR @BodyStart = 0
    THROW 50217, 'dbo.usp_GetMergeInvoiceDetails_Revised body was not found.', 1;

/* Retain the local ERP correction required for this procedure to recompile. */
SET @Definition = REPLACE
(
    @Definition,
    N'[192.168.11.11,8989].InfinityERP.dbo.',
    N'InfinityERP.dbo.'
);
SET @BodyStart =
    CHARINDEX(N'BEGIN', UPPER(@Definition), CHARINDEX(N'AS', UPPER(@Definition)));

IF CHARINDEX(N'Project 217 deal invoice costing', @Definition) = 0
BEGIN
    SET @Definition = STUFF(@Definition, @BodyStart + LEN(N'BEGIN'), 0, N'
    /* Project 217 deal invoice costing */
    IF @ProjectID = 217
    BEGIN
        SELECT @BillingPeriod AS DealNo,
               @ProjectID AS ProjectId,
               N''12 Months Review'' AS Criteria,
               COUNT(*) AS LoanCount,
               rate.Price,
               CONVERT(DECIMAL(18,2),COUNT(*)*rate.Price) AS TotalCharges,
               CONVERT(DECIMAL(18,2),0) AS TotalHours
        FROM dbo.InfinityBilling_OrderDetail detail
        CROSS APPLY
        (
            SELECT CASE WHEN ISNUMERIC(IBV_Remark)=1
                        THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END AS Price
            FROM dbo.InfinityBilling_ParametersValuesCostingUW
            WHERE IBV_ERPProjectId=@ProjectID AND IBV_ClientProcess=@BillingPeriod
              AND IBV_ParameterId=28 AND IBV_IsApplicable=N''Yes''
        ) rate
        WHERE detail.ProjectID=@ProjectID AND detail.BillingPeriod=@BillingPeriod
          AND LOWER(LTRIM(RTRIM(ISNULL(detail.Temp45,N''''))))=N''12 months''
        GROUP BY rate.Price
        HAVING COUNT(*)>0
        UNION ALL
        SELECT @BillingPeriod,@ProjectID,N''Collection Comments Inventory'',COUNT(*),rate.Price,
               CONVERT(DECIMAL(18,2),COUNT(*)*rate.Price),CONVERT(DECIMAL(18,2),0)
        FROM dbo.InfinityBilling_OrderDetail detail
        CROSS APPLY
        (
            SELECT CASE WHEN ISNUMERIC(IBV_Remark)=1
                        THEN CONVERT(DECIMAL(18,2),IBV_Remark) ELSE 0 END AS Price
            FROM dbo.InfinityBilling_ParametersValuesCostingUW
            WHERE IBV_ERPProjectId=@ProjectID AND IBV_ClientProcess=@BillingPeriod
              AND IBV_ParameterId=107 AND IBV_IsApplicable=N''Yes''
        ) rate
        WHERE detail.ProjectID=@ProjectID AND detail.BillingPeriod=@BillingPeriod
          AND (LOWER(LTRIM(RTRIM(ISNULL(detail.Temp103,N''''))))=N''yes''
               OR (ISNUMERIC(NULLIF(LTRIM(RTRIM(detail.Temp103)),N''''))=1
                   AND CONVERT(DECIMAL(18,2),detail.Temp103)>0))
        GROUP BY rate.Price
        HAVING COUNT(*)>0;
        RETURN;
    END;
');
END;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition,
                        LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO
