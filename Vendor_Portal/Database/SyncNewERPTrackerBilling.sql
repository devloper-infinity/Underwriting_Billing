/*
    Deploy to InfinityBilling_UW.

    Compatibility adapter for the new ERP tracker.  It deliberately returns
    without changing anything for billing periods earlier than 01-Nov-2026.
    From that date onward, verified OL tracker items are copied into the
    existing InfinityBilling_OrderDetail layout so all established costing,
    verification, invoice and client-send procedures continue unchanged.
*/
IF OBJECT_ID(N'dbo.usp_SyncNewERPTrackerBilling', N'P') IS NULL
    EXEC(N'CREATE PROCEDURE dbo.usp_SyncNewERPTrackerBilling AS BEGIN SET NOCOUNT ON; END');
GO

ALTER PROCEDURE dbo.usp_SyncNewERPTrackerBilling
    @ProjectID      INT,
    @BillingPeriod  NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    -- Never let an empty page parameter reach the source-selection logic.
    -- In SQL Server, comparisons against NULL evaluate to UNKNOWN, so the
    -- older separator/date checks alone did not safely reject NULL input.
    IF @ProjectID IS NULL OR @ProjectID <= 0
        THROW 50000, 'A valid project is required for tracker synchronization.', 1;

    IF NULLIF(LTRIM(RTRIM(@BillingPeriod)), N'') IS NULL
        THROW 50001, 'Billing period cannot be blank.', 1;

    DECLARE @RequestedPeriodFrom DATE;
    DECLARE @RequestedPeriodTo DATE;
    DECLARE @PeriodFrom DATE;
    DECLARE @PeriodTo DATE;
    DECLARE @Separator INT = CHARINDEX(N'~', @BillingPeriod);
    DECLARE @PeriodFromText NVARCHAR(1000);
    DECLARE @PeriodToText NVARCHAR(1000);

    IF @Separator IS NULL OR @Separator = 0
    BEGIN
        -- Project 217 / project name 667 remains deal-wise. Resolve the ERP
        -- billing month from the billed rows belonging to the requested Deal #.
        IF @ProjectID <> 217
            RETURN;

        SELECT
            @RequestedPeriodFrom = MIN(billing.PeriodFrom),
            @RequestedPeriodTo = MAX(billing.PeriodTo)
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dealValue
            ON dealValue.ItemID = billing.ItemID
        INNER JOIN InfinityERP.dbo.WBT_ProjectTrackingFieldConfig dealConfig
            ON dealConfig.FieldConfigId = dealValue.FieldConfigId
           AND dealConfig.ProjectID = billing.ProjectID
           AND dealConfig.IsDeleted = 0
           AND LOWER(REPLACE(REPLACE(REPLACE(dealConfig.FieldName,
                     N' ', N''), N'-', N''), N'_', N'')) = N'deal#'
        WHERE billing.ProjectID = @ProjectID
          AND billing.IsBilled = 1
          AND dealValue.FieldValue = @BillingPeriod;

        IF @RequestedPeriodFrom IS NULL OR @RequestedPeriodTo IS NULL
            RETURN;
    END
    ELSE
    BEGIN
        SET @PeriodFromText = LTRIM(RTRIM(LEFT(@BillingPeriod, @Separator - 1)));
        SET @PeriodToText = LTRIM(RTRIM(SUBSTRING(@BillingPeriod, @Separator + 1, 1000)));

        IF ISDATE(@PeriodFromText) = 0 OR ISDATE(@PeriodToText) = 0
            THROW 50002, 'The billing period must contain valid From and To dates.', 1;

        SET @RequestedPeriodFrom = CONVERT(DATE, @PeriodFromText, 106);
        SET @RequestedPeriodTo = CONVERT(DATE, @PeriodToText, 106);
    END;

    IF @RequestedPeriodTo < @RequestedPeriodFrom
        THROW 50003, 'The billing-period To date cannot be before the From date.', 1;

    -- New ERP tracker rows use the period passed by the billing page as-is.
    SET @PeriodFrom = @RequestedPeriodFrom;
    SET @PeriodTo = @RequestedPeriodTo;

    IF @PeriodFrom < CONVERT(DATE, '20261101', 112)
        RETURN;

    DECLARE @SubdomainID INT;
    SELECT @SubdomainID = CASE WHEN @ProjectID = 217 THEN 19 ELSE SubdomainID END
    FROM InfinityERP.dbo.Project
    WHERE ProjectID = @ProjectID
      AND (@ProjectID = 217 OR SubdomainID IN (15, 19)) -- Underwriting Credit and Servicing only
      AND ISNULL(IsDelete, 0) = 0;

    IF @SubdomainID IS NULL
        RETURN;

    CREATE TABLE #FieldMap
    (
        FieldConfigId INT NOT NULL,
        ColumnName SYSNAME NOT NULL,
        TempOrdinal INT NOT NULL
    );

    ;WITH MappingCandidates AS
    (
        SELECT
            config.FieldConfigId,
            columnMap.ColumnName,
            CASE WHEN ISNUMERIC(REPLACE(columnMap.ColumnName, N'Temp', N'')) = 1
                 THEN CONVERT(INT, REPLACE(columnMap.ColumnName, N'Temp', N'')) END AS TempOrdinal,
            ROW_NUMBER() OVER
            (
                PARTITION BY config.FieldConfigId
                ORDER BY mapping.SequenceNo, mapping.ProjectFieldID
            ) AS RN
        FROM InfinityERP.dbo.WBT_ProjectTrackingFieldConfig config
        INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster projectField
            ON projectField.ProjectId = config.ProjectID
        INNER JOIN InfinityERP.dbo.WBT_DomianWiseFieldMaster domainField
            ON domainField.DomainFieldID = projectField.FieldName
        INNER JOIN InfinityERP.dbo.WBT_ColumnMapping mapping
            ON mapping.ProjectID = config.ProjectID
           AND mapping.ProjectFieldID = projectField.ProjectFieldId
           AND ISNULL(mapping.isDelete, 0) = 0
        INNER JOIN InfinityERP.dbo.WBT_ColumnMaster columnMap
            ON columnMap.ColumnId = mapping.CoumnID
           AND columnMap.ColumnName LIKE N'Temp%'
        WHERE config.ProjectID = @ProjectID
          AND config.IsDeleted = 0
          AND config.IsBillingField = 0
          AND config.IsForBilling = 1
          AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(config.FieldName,
                    N' ', N''), N'#', N'no'), N'.', N''), N'-', N''), N'_', N'')) =
              LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(domainField.FieldName,
                    N' ', N''), N'#', N'no'), N'.', N''), N'-', N''), N'_', N''))
    )
    INSERT #FieldMap(FieldConfigId, ColumnName, TempOrdinal)
    SELECT FieldConfigId, ColumnName, TempOrdinal
    FROM MappingCandidates
    WHERE RN = 1
      AND
      (
          TempOrdinal BETWEEN 1 AND 180
          OR (@ProjectID = 70 AND TempOrdinal = 189)
      );

    IF NOT EXISTS (SELECT 1 FROM #FieldMap)
        THROW 50004, 'No new ERP billing fields are configured for this project.', 1;

    DECLARE @DispatchFieldConfigId INT;
    SELECT TOP (1) @DispatchFieldConfigId = FieldConfigId
    FROM InfinityERP.dbo.WBT_ProjectTrackingFieldConfig
    WHERE ProjectID = @ProjectID
      AND IsDeleted = 0
      AND LOWER(REPLACE(REPLACE(REPLACE(FieldName, N' ', N''), N'-', N''), N'_', N'')) = N'dispatchdate'
    ORDER BY FieldConfigId;

    IF @DispatchFieldConfigId IS NULL
        THROW 50005, 'Dispatch Date is not configured for this project in the new ERP tracker.', 1;

    /* Credit projects still write their billed state to MonthlyBilling.
       Servicing projects use the newer UnderwritingBilling ledger. */
    CREATE TABLE #BilledItems
    (
        ProjectID INT NOT NULL,
        ItemID INT NOT NULL,
        BillingAddedBy INT NULL,
        BillingAddedDate DATETIME NULL,
        PRIMARY KEY(ProjectID, ItemID)
    );

    IF @SubdomainID = 15
    BEGIN
        INSERT #BilledItems(ProjectID, ItemID, BillingAddedBy, BillingAddedDate)
        SELECT billing.ProjectID, billing.ItemID,
               MAX(billing.VerifiedBy), MAX(billing.AddedDate)
        FROM InfinityERP.dbo.OLTracking_MonthlyBilling billing
        WHERE billing.ProjectID = @ProjectID
          AND billing.BillingYear = YEAR(@PeriodFrom)
          AND billing.BillingMonth = MONTH(@PeriodFrom)
          AND billing.IsVerified = 1
        GROUP BY billing.ProjectID, billing.ItemID;
    END
    ELSE
    BEGIN
        INSERT #BilledItems(ProjectID, ItemID, BillingAddedBy, BillingAddedDate)
        SELECT billing.ProjectID, billing.ItemID,
               MAX(billing.BillingAddedBy), MAX(billing.BillingAddedDate)
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling billing
        WHERE billing.ProjectID = @ProjectID
          AND billing.PeriodFrom = @PeriodFrom
          AND billing.PeriodTo = @PeriodTo
          AND billing.IsBilled = 1
        GROUP BY billing.ProjectID, billing.ItemID;
    END;

    -- Project 561 loads 1,181+ loan rows and the revised page calls the
    -- adapter from more than one endpoint. Avoid rebuilding the same complete
    -- project-70 month repeatedly; no other project's behavior is changed.
    IF @ProjectID = 70
    BEGIN
        DECLARE @SourceItemCount INT;
        DECLARE @ExistingItemCount INT;
        DECLARE @MismatchedAddedDateCount INT;

        SELECT @SourceItemCount = COUNT(DISTINCT billing.ItemID)
        FROM #BilledItems billing
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
            ON dispatchValue.ItemID = billing.ItemID
           AND dispatchValue.FieldConfigId = @DispatchFieldConfigId
           AND ISDATE(dispatchValue.FieldValue) = 1
        WHERE billing.ProjectID = 70
          AND CONVERT(DATE, dispatchValue.FieldValue) BETWEEN @PeriodFrom AND @PeriodTo
          ;

        SELECT
            @ExistingItemCount = COUNT(DISTINCT existing.Temp181),
            @MismatchedAddedDateCount = SUM
            (
                CASE WHEN CONVERT(DATE, existing.BillingAddedDate, 106)
                               <> CONVERT(DATE, billing.BillingAddedDate)
                     THEN 1 ELSE 0 END
            )
        FROM dbo.InfinityBilling_OrderDetail existing
        INNER JOIN #BilledItems billing
            ON billing.ProjectID = 70
           AND CONVERT(VARCHAR(50), billing.ItemID) = existing.Temp181
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
            ON dispatchValue.ItemID = billing.ItemID
           AND dispatchValue.FieldConfigId = @DispatchFieldConfigId
           AND ISDATE(dispatchValue.FieldValue) = 1
           AND CONVERT(DATE, dispatchValue.FieldValue) BETWEEN @PeriodFrom AND @PeriodTo
        WHERE existing.ProjectID = 70
          AND NULLIF(LTRIM(RTRIM(existing.Temp181)), N'') IS NOT NULL
          AND ISNULL(existing.IsSendtoClient, 0) = 0;

        IF @SourceItemCount > 0
           AND @ExistingItemCount = @SourceItemCount
           AND ISNULL(@MismatchedAddedDateCount, 0) = 0
            RETURN;
    END;

    -- New tracker fields that did not exist in the legacy billing layout are
    -- intentionally omitted. They must never shift the established Temp columns.

    DECLARE @InsertColumns NVARCHAR(MAX) = N'';
    DECLARE @ValueColumns NVARCHAR(MAX) = N'';

    SELECT @InsertColumns = @InsertColumns + N',' + QUOTENAME(ColumnName),
           @ValueColumns = @ValueColumns + N',MAX(CASE WHEN value.FieldConfigId=' +
               CONVERT(NVARCHAR(20), FieldConfigId) + N' THEN value.FieldValue END)'
    FROM #FieldMap
    ORDER BY TempOrdinal;

    DECLARE @Sql NVARCHAR(MAX) = N'
        INSERT dbo.InfinityBilling_OrderDetail
        (
            ProjectId, IsVerify, BillingPeriod,
            BillingAddedBy, BillingAddedDate, BillingCount, Temp181' + @InsertColumns + N'
        )
        SELECT
            item.ProjectID,
            CAST(1 AS bit),
            CASE WHEN item.ProjectID = 199
                 THEN @BillingPeriod
                 ELSE item.DealNumber END,
            CONVERT(nvarchar(100), billing.BillingAddedBy),
            REPLACE(CONVERT(nvarchar(11), CONVERT(date, billing.BillingAddedDate), 106), '' '', ''-''),
            1,
            CONVERT(varchar(50), item.ItemID)' + @ValueColumns + N'
        FROM #BilledItems billing
        INNER JOIN InfinityERP.dbo.OLTracking_Item item
            ON item.ItemID = billing.ItemID
           AND item.ProjectID = billing.ProjectID
           AND item.IsDeleted = 0
        LEFT JOIN InfinityERP.dbo.OLTracking_ImportItemValue value
            ON value.ItemID = item.ItemID
        INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
            ON dispatchValue.ItemID = item.ItemID
           AND dispatchValue.FieldConfigId = @DispatchFieldConfigId
           AND ISDATE(dispatchValue.FieldValue) = 1
        WHERE billing.ProjectID = @ProjectID
          AND CONVERT(date, dispatchValue.FieldValue) BETWEEN @PeriodFrom AND @PeriodTo
          AND
          (
              billing.ProjectID = 199
              OR NULLIF(LTRIM(RTRIM(item.DealNumber)), N'''') IS NOT NULL
          )
          AND NOT EXISTS
          (
              SELECT 1
              FROM dbo.InfinityBilling_OrderDetail existing
              WHERE existing.ProjectId = billing.ProjectID
                AND existing.Temp181 = CONVERT(varchar(50), billing.ItemID)
          )
        GROUP BY item.ItemID, item.ProjectID, item.DealNumber, billing.BillingAddedBy,
                 CONVERT(date, billing.BillingAddedDate);';

    BEGIN TRANSACTION;

    -- Rebuild only unsent rows created by this adapter. Historical WBT rows
    -- and rows already sent to the client are never deleted.
    DELETE existing
    FROM dbo.InfinityBilling_OrderDetail existing
    WHERE existing.ProjectId = @ProjectID
      AND existing.Temp181 IS NOT NULL
      AND ISNULL(existing.IsSendtoClient, 0) = 0
      AND existing.Temp181 IN
      (
          SELECT CONVERT(VARCHAR(50), billing.ItemID)
          FROM #BilledItems billing
          INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
              ON dispatchValue.ItemID = billing.ItemID
             AND dispatchValue.FieldConfigId = @DispatchFieldConfigId
             AND ISDATE(dispatchValue.FieldValue) = 1
          WHERE billing.ProjectID = @ProjectID
            AND CONVERT(date, dispatchValue.FieldValue) BETWEEN @PeriodFrom AND @PeriodTo
      );

    EXEC sys.sp_executesql
        @Sql,
        N'@ProjectID int,@BillingPeriod nvarchar(1000),@PeriodFrom date,@PeriodTo date,@DispatchFieldConfigId int',
        @ProjectID, @BillingPeriod, @PeriodFrom, @PeriodTo, @DispatchFieldConfigId;
    COMMIT TRANSACTION;
END;
GO
