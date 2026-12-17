/* Deploy to InfinityBilling_UW. */
IF OBJECT_ID(N'dbo.usp_GetActualLoanBilledCount', N'P') IS NULL
    EXEC(N'CREATE PROCEDURE dbo.usp_GetActualLoanBilledCount AS BEGIN SET NOCOUNT ON; END');
GO

ALTER PROCEDURE dbo.usp_GetActualLoanBilledCount
    @ProjectID INT,
    @BillingPeriod NVARCHAR(MAX)
AS
BEGIN
    SET NOCOUNT ON;

    IF @ProjectID = 464
    BEGIN
        SELECT NoOfHours AS Counts
        FROM dbo.InfinityBilling_OtherBilling
        WHERE ProjectId = @ProjectID
          AND BillingPeriod = @BillingPeriod;
        RETURN;
    END;

    DECLARE @Separator INT = CHARINDEX(N'~', @BillingPeriod);
    DECLARE @PeriodText NVARCHAR(1000);
    DECLARE @Start DATE;
    DECLARE @FromDate DATE;
    DECLARE @ToDate DATE;

    IF @Separator = 0
        THROW 50030, 'A monthly billing period is required.', 1;

    SET @PeriodText = LTRIM(RTRIM(LEFT(@BillingPeriod, @Separator - 1)));
    IF ISDATE(@PeriodText) = 0
        THROW 50031, 'A valid monthly billing period is required.', 1;

    SET @Start = CONVERT(DATE, @PeriodText, 106);

    IF @Start >= CONVERT(DATE, '20261101', 112)
    BEGIN
        SET @FromDate = @Start;
        SET @ToDate = EOMONTH(@Start);

        SELECT COUNT(DISTINCT billing.ItemID) AS Counts
        FROM InfinityERP.dbo.OLTracking_MonthlyBilling billing
        INNER JOIN InfinityERP.dbo.WBT_ProjectTrackingFieldConfig dispatchConfig
            ON dispatchConfig.ProjectID = billing.ProjectID
           AND dispatchConfig.IsDeleted = 0
           AND LOWER(REPLACE(REPLACE(REPLACE(dispatchConfig.FieldName,
                     N' ', N''), N'-', N''), N'_', N'')) = N'dispatchdate'
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
            ON dispatchValue.ItemID = billing.ItemID
           AND dispatchValue.FieldConfigId = dispatchConfig.FieldConfigId
           AND ISDATE(dispatchValue.FieldValue) = 1
        WHERE billing.ProjectID = @ProjectID
          AND billing.BillingYear = YEAR(@FromDate)
          AND billing.BillingMonth = MONTH(@FromDate)
          AND CONVERT(DATE, dispatchValue.FieldValue) BETWEEN @FromDate AND @ToDate
          AND billing.IsVerified = 1;
    END
    ELSE
    BEGIN
        -- Original WBT billing behavior for historical periods.
        SET @FromDate = DATEADD(MONTH, 1, @Start);
        SET @ToDate = EOMONTH(@FromDate);
        SELECT COUNT(*) AS Counts
        FROM dbo.InfinityBilling_OrderDetail
        WHERE ProjectID = @ProjectID
          AND CONVERT(DATE, BillingAddedDate, 106) BETWEEN @FromDate AND @ToDate
          AND Temp181 IS NULL;
    END;
END;
GO
