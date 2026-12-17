/*
    Deploy to InfinityBilling_UW.

    Correct already-sent Project 2021 (ProjectID 441) November 2026 rows.
    Loan #1 is ERP tracking field 583 and maps to billing Temp2.  These rows
    were archived before that mapped value was populated.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

BEGIN TRANSACTION;

;WITH LoanNumbers AS
(
    SELECT billing.ItemID, MAX(value.FieldValue) AS LoanNumber
    FROM InfinityERP.dbo.OLTracking_MonthlyBilling billing
    INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue value
        ON value.ItemID = billing.ItemID
       AND value.FieldConfigId = 583
    WHERE billing.ProjectID = 441
      AND billing.BillingYear = 2026
      AND billing.BillingMonth = 11
      AND billing.IsVerified = 1
      AND NULLIF(LTRIM(RTRIM(value.FieldValue)), N'') IS NOT NULL
    GROUP BY billing.ItemID
)
UPDATE detail
SET detail.Temp2 = source.LoanNumber
FROM dbo.InfinityBilling_OrderDetail detail
INNER JOIN LoanNumbers source
    ON CONVERT(VARCHAR(50), source.ItemID) = detail.Temp181
WHERE detail.ProjectID = 441;

;WITH LoanNumbers AS
(
    SELECT billing.ItemID, MAX(value.FieldValue) AS LoanNumber
    FROM InfinityERP.dbo.OLTracking_MonthlyBilling billing
    INNER JOIN InfinityERP.dbo.OLTracking_ImportItemValue value
        ON value.ItemID = billing.ItemID
       AND value.FieldConfigId = 583
    WHERE billing.ProjectID = 441
      AND billing.BillingYear = 2026
      AND billing.BillingMonth = 11
      AND billing.IsVerified = 1
      AND NULLIF(LTRIM(RTRIM(value.FieldValue)), N'') IS NOT NULL
    GROUP BY billing.ItemID
)
UPDATE archived
SET archived.Temp2 = source.LoanNumber
FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling archived
INNER JOIN LoanNumbers source
    ON CONVERT(VARCHAR(50), source.ItemID) = archived.Temp181
WHERE archived.ProjectID = 441
  AND archived.BillingPeriod = N'01-Nov-2026 ~ 30-Nov-2026';

COMMIT TRANSACTION;
GO
