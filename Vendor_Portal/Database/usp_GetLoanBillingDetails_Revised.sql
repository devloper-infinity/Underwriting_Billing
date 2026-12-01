/* SQL Server 2016. Deploy to InfinityBilling_UW.  Reuses the production
   detail-cost procedure so loan rows and the existing summary share rules. */
CREATE PROCEDURE dbo.usp_GetLoanBillingDetails_Revised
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

    DECLARE @Start DATE = CONVERT(DATE, LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX('~',@BillingPeriod)-1))), 106);
    DECLARE @FromDate DATE = DATEADD(MONTH,1,@Start), @ToDate DATE = EOMONTH(DATEADD(MONTH,1,@Start));
    DECLARE @Deal NVARCHAR(1000), @Slot NVARCHAR(100);
    DECLARE deals CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT BillingPeriod, CONVERT(NVARCHAR(100),BillingCount)
        FROM dbo.InfinityBilling_OrderDetail
        WHERE ProjectID=@ProjectID AND CAST(BillingAddedDate AS DATE) BETWEEN @FromDate AND @ToDate;
    OPEN deals;
    FETCH NEXT FROM deals INTO @Deal,@Slot;
    WHILE @@FETCH_STATUS=0
    BEGIN
        EXEC dbo.usp_GetProjectCost3_HighestFirst_UW_NewHosting @ProjectID,@Deal,N'',@Slot;
        FETCH NEXT FROM deals INTO @Deal,@Slot;
    END;
    CLOSE deals; DEALLOCATE deals;
END;
GO
