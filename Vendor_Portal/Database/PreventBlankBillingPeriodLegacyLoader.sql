/*
    Deploy to InfinityBilling_UW.

    The costing procedure calls this legacy loader before calculating a deal.
    A blank parameter previously copied WBT rows whose BillingPeriod was also
    blank into InfinityBilling_OrderDetail.  New ERP rows never require that
    behavior, and no billing row is valid without a billing period.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ProcedureName SYSNAME = N'dbo.IB_usp_InsertTrackingsheetDetailsSendtoAccount_New';
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(@ProcedureName, N'P'));

IF @Definition IS NULL
    THROW 50100, 'The legacy billing loader was not found.', 1;

IF @Definition NOT LIKE N'%PreventBlankBillingPeriod%'
BEGIN
    DECLARE @AsPosition INT = CHARINDEX(N'AS', UPPER(@Definition));
    DECLARE @BeginPosition INT = CHARINDEX(N'BEGIN', UPPER(@Definition), @AsPosition);

    IF @AsPosition = 0 OR @BeginPosition = 0
        THROW 50101, 'The legacy billing loader entry point could not be identified.', 1;

    SET @BeginPosition = @BeginPosition + LEN(N'BEGIN');
    SET @Definition = STUFF
    (
        @Definition,
        @BeginPosition,
        0,
        N'
    -- PreventBlankBillingPeriod
    IF NULLIF(LTRIM(RTRIM(@BillingPeriod)), N'''') IS NULL
        RETURN;
'
    );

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
            THROW 50102, 'Unexpected legacy billing loader definition.', 1;
    END;

    EXEC sys.sp_executesql @Definition;
END;
GO
