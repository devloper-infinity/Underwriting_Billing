/* SQL Server 2016. Deploy to InfinityBilling_UW.  Reuses the production
   detail-cost procedure so loan rows and the existing summary share rules. */
IF OBJECT_ID(N'dbo.usp_GetLoanBillingDetails_Revised', N'P') IS NULL
    EXEC(N'CREATE PROCEDURE dbo.usp_GetLoanBillingDetails_Revised AS BEGIN SET NOCOUNT ON; END');
GO

ALTER PROCEDURE dbo.usp_GetLoanBillingDetails_Revised
    @ProjectID INT,
    @BillingPeriod NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;

    IF @ProjectID = 70 AND CHARINDEX(N'~', @BillingPeriod) > 0
    BEGIN
        EXEC dbo.usp_get561RevisedFormat @ProjectID, @BillingPeriod;
        RETURN;
    END;

    IF CHARINDEX(N'~', @BillingPeriod) = 0
    BEGIN
        EXEC dbo.usp_GetProjectCost3_HighestFirst_UW_NewHosting @ProjectID,@BillingPeriod,N'',NULL;
        RETURN;
    END;

    IF EXISTS (SELECT 1 FROM dbo.Securitization561 WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_OtherBilling WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_InventoryBilling WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_ResearchBilling WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_RebuttalBilling WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_642Billing WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_670Billing WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
       OR EXISTS (SELECT 1 FROM dbo.InfinityBilling_639Billing WHERE ProjectID=@ProjectID AND BillingPeriod=@BillingPeriod)
    BEGIN
        EXEC dbo.usp_GetAllMergedBilling @ProjectID, @BillingPeriod;
        RETURN;
    END;

    DECLARE @PeriodText NVARCHAR(1000) =
        LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX('~',@BillingPeriod)-1)));

    IF ISDATE(@PeriodText) = 0
        THROW 50020, 'A valid monthly billing period is required.', 1;

    DECLARE @Start DATE = CONVERT(DATE, @PeriodText, 106);
    DECLARE @FromDate DATE;
    DECLARE @ToDate DATE;

    IF @Start >= CONVERT(DATE, '20261101', 112)
    BEGIN
        SET @FromDate = @Start;
        SET @ToDate = EOMONTH(@Start);
        EXEC dbo.usp_SyncNewERPTrackerBilling @ProjectID, @BillingPeriod;
    END
    ELSE
    BEGIN
        SET @FromDate = DATEADD(MONTH, 1, @Start);
        SET @ToDate = EOMONTH(@FromDate);
    END;

    DECLARE @Deal NVARCHAR(1000), @Slot NVARCHAR(100), @Process NVARCHAR(1000);
    DECLARE deals CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT
            BillingPeriod,
            CONVERT(NVARCHAR(100),BillingCount),
            CASE WHEN @ProjectID = 199 THEN Temp23 ELSE N'' END
        FROM dbo.InfinityBilling_OrderDetail
        WHERE ProjectID=@ProjectID
          AND
          (
              (
                  @Start >= CONVERT(DATE, '20261101', 112)
                  AND NULLIF(LTRIM(RTRIM(Temp181)), '') IS NOT NULL
                  AND EXISTS
                  (
                      SELECT 1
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
                        AND CONVERT(VARCHAR(50), billing.ItemID) = Temp181
                        AND billing.BillingYear = YEAR(@FromDate)
                        AND billing.BillingMonth = MONTH(@FromDate)
                        AND CONVERT(DATE, dispatchValue.FieldValue) BETWEEN @FromDate AND @ToDate
                        AND billing.IsVerified = 1
                  )
              )
              OR
              (
                  @Start < CONVERT(DATE, '20261101', 112)
                  AND CAST(BillingAddedDate AS DATE) BETWEEN @FromDate AND @ToDate
                  AND NULLIF(LTRIM(RTRIM(Temp181)), '') IS NULL
              )
          );
    OPEN deals;
    FETCH NEXT FROM deals INTO @Deal,@Slot,@Process;
    WHILE @@FETCH_STATUS=0
    BEGIN
        EXEC dbo.usp_GetProjectCost3_HighestFirst_UW_NewHosting @ProjectID,@Deal,@Process,@Slot;
        FETCH NEXT FROM deals INTO @Deal,@Slot,@Process;
    END;
    CLOSE deals; DEALLOCATE deals;
END;
GO
