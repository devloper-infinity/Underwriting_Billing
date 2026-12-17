/*
    Deploy to InfinityBilling_UW.

    Patches only section 6 of dbo.usp_GetYettobebilled_Revised_New_1.
    The rest of the existing procedure is retained byte-for-byte.

    Before 01-Nov-2026: Underwriting.dbo.WBT_TrackingSheet
    From   01-Nov-2026: InfinityERP.dbo.OLTracking_MonthlyBilling
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ProcedureName SYSNAME = N'dbo.usp_GetYettobebilled_Revised_New_1';
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(@ProcedureName, N'P'));

IF @Definition IS NULL
    THROW 50001, 'dbo.usp_GetYettobebilled_Revised_New_1 was not found.', 1;

-- BillingPeriod is not unique by itself. The same period may be billed in
-- slots 0, 2, 3, etc. Keep the indexed text below SQL Server's 900-byte
-- clustered-key limit and include Slot in all period identities.
SET @Definition = REPLACE
(
    @Definition,
    N'CAST(PB.BillingPeriod AS NVARCHAR(500)) AS BillingPeriod',
    N'CAST(PB.BillingPeriod AS NVARCHAR(400)) AS BillingPeriod'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ON #PendingBilling(ProjectID, BillingPeriod);',
    N'ON #PendingBilling(ProjectID, BillingPeriod, Slot);'
);

-- ProjectBillingDetails.Slot is text in some environments.  Normalize the
-- temporary key to INT so it can be indexed and values such as 0, 2 and 3
-- remain separate occurrences of the same billing period.
DECLARE @PendingIntoPosition INT = CHARINDEX(N'INTO #PendingBilling', @Definition);
DECLARE @PendingSlotPosition INT = CHARINDEX(N'PB.Slot', @Definition);
IF @PendingSlotPosition > 0 AND @PendingSlotPosition < @PendingIntoPosition
   AND CHARINDEX
       (
           N'END AS Slot',
           SUBSTRING(@Definition, CASE WHEN @PendingIntoPosition > 500 THEN @PendingIntoPosition - 500 ELSE 1 END, 500)
       ) = 0
BEGIN
    SET @Definition = STUFF
    (
        @Definition,
        @PendingSlotPosition,
        LEN(N'PB.Slot'),
        N'CASE
            WHEN ISNUMERIC(CONVERT(NVARCHAR(50), PB.Slot)) = 1
                THEN CONVERT(INT, PB.Slot)
            ELSE 0
          END AS Slot'
    );
END;
SET @Definition = REPLACE
(
    @Definition,
    N'CAST(IM.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod',
    N'CAST(IM.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod,
        CASE
            WHEN ISNUMERIC(CONVERT(NVARCHAR(50), IM.Slot)) = 1
                THEN CONVERT(INT, IM.Slot)
            ELSE 0
        END AS Slot'
);
SET @Definition = REPLACE
(
    @Definition,
    N'AND PB.BillingPeriod = IM.BillingPeriod',
    N'AND PB.BillingPeriod = IM.BillingPeriod
          AND ISNULL(PB.Slot, 0) = ISNULL(IM.Slot, 0)'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ON #ExistingInvoice(ProjectID, BillingPeriod);',
    N'ON #ExistingInvoice(ProjectID, BillingPeriod, Slot);'
);
SET @Definition = REPLACE
(
    @Definition,
    N'SELECT DISTINCT        
        CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod',
    N'SELECT DISTINCT
        O.ProjectID,
        CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod,
        CASE WHEN ISNULL(O.BillingCount, 1) = 1
             THEN 0 ELSE CONVERT(INT, O.BillingCount) END AS Slot'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ON #SentBillingPeriod(BillingPeriod);',
    N'ON #SentBillingPeriod(ProjectID, BillingPeriod, Slot);'
);

-- Complete the slot-aware sent key even when whitespace in the installed
-- procedure prevents the exact REPLACE above from matching its SELECT list.
DECLARE @SentIntoPosition INT = CHARINDEX(N'INTO #SentBillingPeriod', @Definition);
DECLARE @SentPeriodPosition INT = CHARINDEX
(
    N'CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod',
    @Definition
);
IF @SentPeriodPosition > 0 AND @SentPeriodPosition < @SentIntoPosition
   AND CHARINDEX
       (
           N'O.ProjectID',
           SUBSTRING(@Definition, CASE WHEN @SentPeriodPosition > 100 THEN @SentPeriodPosition - 100 ELSE 1 END, 100)
       ) = 0
BEGIN
    SET @Definition = STUFF
    (
        @Definition,
        @SentPeriodPosition,
        LEN(N'CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod'),
        N'O.ProjectID,
        CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod,
        CASE WHEN ISNULL(O.BillingCount, 1) = 1
             THEN 0 ELSE CONVERT(INT, O.BillingCount) END AS Slot'
    );
END;
SET @Definition = REPLACE
(
    @Definition,
    N'ON SB.BillingPeriod = PB.BillingPeriod',
    N'ON SB.ProjectID = PB.ProjectID
           AND SB.BillingPeriod = PB.BillingPeriod
           AND SB.Slot = ISNULL(PB.Slot, 0)'
);
SET @Definition = REPLACE
(
    @Definition,
    N'AND EI.BillingPeriod = B.BillingPeriod',
    N'AND EI.BillingPeriod = B.BillingPeriod
       AND EI.Slot = ISNULL(B.Slot, 0)'
);

DECLARE @SectionStart INT = CHARINDEX(N'/*==============================================================', @Definition,
    CHARINDEX(N'6. Tracking Sheet Counts', @Definition) - 100);
DECLARE @NextSectionTitle INT = CHARINDEX(N'7. Normal Billing Base', @Definition, @SectionStart);
DECLARE @SectionEnd INT = CASE WHEN @NextSectionTitle > 0
    THEN CHARINDEX(N'/*==============================================================', @Definition, @NextSectionTitle - 100)
    ELSE 0 END;

IF @SectionStart = 0 OR @SectionEnd = 0
    THROW 50002, 'The Tracking Sheet Counts section could not be identified; no change was made.', 1;

DECLARE @Replacement NVARCHAR(MAX) = N'/*==============================================================
        6. Tracking Sheet Counts

        Historical billing remains on WBT_TrackingSheet.
        Billing effective 01-Nov-2026 is sourced from the new ERP
        monthly-billing ledger. New rows are counted once per
        project/month even when several pending deal rows exist.
    ==============================================================*/
    SELECT
        O.ProjectID,
        CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod,
        CASE WHEN ISNULL(O.BillingCount, 1) = 1
             THEN 0 ELSE CONVERT(INT, O.BillingCount) END AS Slot,
        COUNT(O.TrackingSheetID) AS LoanCount
    INTO #TrackingCount
    FROM Underwriting.dbo.WBT_TrackingSheet O
    WHERE O.ProjectID <> 217
      AND NOT
      (
          O.ProjectID = 70
          AND EXISTS
          (
              SELECT 1
              FROM #PendingBilling current561
              WHERE current561.ProjectID = O.ProjectID
                AND current561.BillingPeriod = O.BillingPeriod
                AND ISNULL(current561.Slot, 0) =
                    CASE WHEN ISNULL(O.BillingCount, 1) = 1
                         THEN 0 ELSE CONVERT(INT, O.BillingCount) END
                AND DATEADD(MONTH, -1, CAST(current561.BillingSendDate AS DATE))
                        >= CONVERT(DATE, ''20261101'', 112)
          )
      )
      AND EXISTS
      (
          SELECT 1
          FROM #PendingBilling PB
          WHERE PB.ProjectID = O.ProjectID
            AND PB.BillingPeriod = O.BillingPeriod
            AND ISNULL(PB.Slot, 0) =
                CASE WHEN ISNULL(O.BillingCount, 1) = 1
                     THEN 0 ELSE CONVERT(INT, O.BillingCount) END
            AND PB.ProjectID <> 217
            AND DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE))
                    < CONVERT(DATE, ''20261101'', 112)
      )
    GROUP BY O.ProjectID, CAST(O.BillingPeriod AS NVARCHAR(50)),
             CASE WHEN ISNULL(O.BillingCount, 1) = 1
                  THEN 0 ELSE CONVERT(INT, O.BillingCount) END;

    ;WITH NewTrackerPending AS
    (
        SELECT
            PB.ProjectID,
            CAST(PB.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod,
            ISNULL(PB.Slot, 0) AS Slot,
            DATEFROMPARTS
            (
                YEAR(DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE))),
                MONTH(DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE))),
                1
            ) AS BillingMonth,
            ROW_NUMBER() OVER
            (
                PARTITION BY
                    PB.ProjectID,
                    ISNULL(PB.Slot, 0),
                    YEAR(DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE))),
                    MONTH(DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE)))
                ORDER BY PB.BillingSendDate, PB.BillingPeriod
            ) AS RN
        FROM #PendingBilling PB
        WHERE PB.ProjectID <> 217
          AND DATEADD(MONTH, -1, CAST(PB.BillingSendDate AS DATE))
                >= CONVERT(DATE, ''20261101'', 112)
          -- Choose the representative deal only from periods that have not
          -- already been sent. Filtering after ROW_NUMBER can discard the
          -- entire project when RN=1 happens to be an already-sent deal.
          AND NOT EXISTS
          (
              SELECT 1
              FROM #SentBillingPeriod sent
              WHERE sent.ProjectID = PB.ProjectID
                AND sent.BillingPeriod = PB.BillingPeriod
                AND sent.Slot = ISNULL(PB.Slot, 0)
          )
    )
    INSERT #TrackingCount(ProjectID, BillingPeriod, Slot, LoanCount)
    SELECT
        pending.ProjectID,
        pending.BillingPeriod,
        pending.Slot,
        COUNT(DISTINCT billing.ItemID)
    FROM NewTrackerPending pending
    INNER JOIN
    (
        SELECT ProjectID, ItemID, BillingYear, BillingMonth,
               CAST(15 AS INT) AS SourceSubdomainID
        FROM InfinityERP.dbo.OLTracking_MonthlyBilling
        WHERE IsVerified = 1

        UNION ALL

        SELECT ProjectID, ItemID, YEAR(PeriodFrom), MONTH(PeriodFrom),
               CAST(19 AS INT) AS SourceSubdomainID
        FROM InfinityERP.dbo.OLTracking_UnderwritingBilling
        WHERE IsBilled = 1
    ) billing
        ON billing.ProjectID = pending.ProjectID
       AND billing.BillingYear = YEAR(pending.BillingMonth)
       AND billing.BillingMonth = MONTH(pending.BillingMonth)
    INNER JOIN InfinityERP.dbo.OLTracking_Item item
        ON item.ProjectID = billing.ProjectID
       AND item.ItemID = billing.ItemID
       AND item.IsDeleted = 0
    INNER JOIN InfinityERP.dbo.WBT_ProjectTrackingFieldConfig dispatchConfig
        ON dispatchConfig.ProjectID = billing.ProjectID
       AND dispatchConfig.IsDeleted = 0
       AND LOWER(REPLACE(REPLACE(REPLACE(dispatchConfig.FieldName,
                 N'' '', N''''), N''-'', N''''), N''_'', N'''')) = N''dispatchdate''
    INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue dispatchValue
        ON dispatchValue.ItemID = billing.ItemID
       AND dispatchValue.FieldConfigId = dispatchConfig.FieldConfigId
       AND ISDATE(dispatchValue.FieldValue) = 1
       AND CONVERT(date, dispatchValue.FieldValue) >= pending.BillingMonth
       AND CONVERT(date, dispatchValue.FieldValue) <= EOMONTH(pending.BillingMonth)
    INNER JOIN InfinityERP.dbo.Project project
        ON project.ProjectID = billing.ProjectID
       AND project.SubdomainID = billing.SourceSubdomainID
       AND ISNULL(project.IsDelete, 0) = 0
    WHERE pending.RN = 1
    GROUP BY pending.ProjectID, pending.BillingPeriod, pending.Slot;

    CREATE UNIQUE CLUSTERED INDEX IX_TempTrackingCount
        ON #TrackingCount(ProjectID, BillingPeriod, Slot);';

SET @Definition = STUFF(
    @Definition,
    @SectionStart,
    @SectionEnd - @SectionStart,
    @Replacement);

SET @Definition = REPLACE
(
    @Definition,
    N'AND TC.BillingPeriod = PB.BillingPeriod',
    N'AND TC.BillingPeriod = PB.BillingPeriod
           AND TC.Slot = ISNULL(PB.Slot, 0)'
);

-- Project 217 / project name 667 is deal-wise.  Keep its historical
-- OrderDetail count, but use the new underwriting ledger and Deal # field for
-- billing sent from 01-Nov-2026 onward.
SET @Definition = REPLACE
(
    @Definition,
    N'COUNT(O.TrackingSheetID)        
            AS LoanCount',
    N'MAX(DealCount.LoanCount)
            AS LoanCount'
);
SET @Definition = REPLACE
(
    @Definition,
    N'INNER JOIN InfinityBilling_OrderDetail O        
        ON O.ProjectID = B.ProjectID        
       AND O.BillingPeriod = B.BillingPeriod',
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
    ) DealCount'
);
SET @Definition = REPLACE
(
    @Definition,
    N'WHERE B.ProjectID = 217',
    N'WHERE B.ProjectID = 217
      AND DealCount.LoanCount > 0'
);

-- ALTER is supported by the SQL Server version used by this application.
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
        THROW 50003, 'Unexpected stored-procedure definition; no change was made.', 1;
END;

BEGIN TRANSACTION;
EXEC sys.sp_executesql @Definition;
COMMIT TRANSACTION;
GO
