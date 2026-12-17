USE [InfinityBilling_UW];
GO

/* Add the configured Loan Docs Inventory charge to Project 695/2128. */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetAllMergedBilling'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetAllMergedBilling was not found.', 1;

IF CHARINDEX(N'@P695LoanDocsRate', @Definition) = 0
BEGIN
    SET @Definition = REPLACE
    (
        @Definition,
        N'        DECLARE @P695Rate DECIMAL(18,2);',
        N'        DECLARE @P695Rate DECIMAL(18,2);
        DECLARE @P695LoanDocsRate DECIMAL(18,2);'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'          AND IBV_ParameterId = 1
          AND ISNUMERIC(IBV_Remark) = 1;

        SELECT @ProjectID AS ProjectId,',
        N'          AND IBV_ParameterId = 1
          AND ISNUMERIC(IBV_Remark) = 1;

        SELECT @P695LoanDocsRate = CONVERT(DECIMAL(18,2), IBV_Remark)
        FROM dbo.InfinityBilling_ParametersValuesCostingUW
        WHERE IBV_ERPProjectId = @ProjectID
          AND IBV_ClientProcess = N''Limited Scope Mortgage Asset Review''
          AND IBV_ParameterId = 107
          AND IBV_IsApplicable = N''Yes''
          AND ISNUMERIC(IBV_Remark) = 1;

        SELECT @ProjectID AS ProjectId,'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'               CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695Rate, 0)) AS Total;
        RETURN;',
        N'               CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695Rate, 0)) AS Total
        UNION ALL
        SELECT @ProjectID,
               N''Loan Docs Inventory'',
               ISNULL(@P695LoanCount, 0),
               ISNULL(@P695LoanDocsRate, 0),
               CONVERT(DECIMAL(18,2), ISNULL(@P695LoanCount, 0) * ISNULL(@P695LoanDocsRate, 0));
        RETURN;'
    );

    IF CHARINDEX(N'@P695LoanDocsRate', @Definition) = 0
       OR CHARINDEX(N'N''Loan Docs Inventory''', @Definition) = 0
        THROW 50001, 'Project 695 summary branch could not be updated.', 1;

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO

DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetLoanBillingDetails_Revised'));

IF @Definition IS NULL
    THROW 50002, 'dbo.usp_GetLoanBillingDetails_Revised was not found.', 1;

IF CHARINDEX(N'loanDocsValue.FieldValue AS [Loan Docs Inventory]', @Definition) = 0
BEGIN
    SET @Definition = REPLACE
    (
        @Definition,
        N'               dispatchValue.FieldValue AS [Dispatch Date]',
        N'               dispatchValue.FieldValue AS [Dispatch Date],
               loanDocsValue.FieldValue AS [Loan Docs Inventory]'
    );

    SET @Definition = REPLACE
    (
        @Definition,
        N'        WHERE billing.ProjectID = @ProjectID',
        N'        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue loanDocsValue
            ON loanDocsValue.ItemID = billing.ItemID AND loanDocsValue.FieldConfigId = 3906
        WHERE billing.ProjectID = @ProjectID'
    );

    IF CHARINDEX(N'loanDocsValue.FieldValue AS [Loan Docs Inventory]', @Definition) = 0
       OR CHARINDEX(N'loanDocsValue.FieldConfigId = 3906', @Definition) = 0
        THROW 50003, 'Project 695 loan-details branch could not be updated.', 1;

    DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
    EXEC sys.sp_executesql @Definition;
END;
GO
