USE [InfinityBilling_UW];
GO

/*
    Compatibility fix for usp_GetYettobebilled_Revised_New_1.

    BillingPeriod is intentionally not unique by itself.  A project may send
    the same period in several slots (for example 0, 2 and 3), so temporary
    uniqueness is ProjectID + BillingPeriod + Slot.  Slot is normalized to INT
    because the underlying columns are text/MAX in some database versions and
    therefore cannot be used directly as an index key.
*/
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetYettobebilled_Revised_New_1'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetYettobebilled_Revised_New_1 was not found.', 1;

SET @Definition = REPLACE
(
    @Definition,
    N'ISNULL(IM.Slot, 1) AS Slot',
    N'CASE
            WHEN ISNUMERIC(CONVERT(NVARCHAR(50), IM.Slot)) = 1
                THEN CONVERT(INT, IM.Slot)
            ELSE 0
        END AS Slot'
);

SET @Definition = REPLACE
(
    @Definition,
    N'ISNULL(O.BillingCount, 1) AS Slot',
    N'CONVERT(INT, ISNULL(O.BillingCount, 0)) AS Slot'
);

DECLARE @PendingIntoPosition INT = CHARINDEX(N'INTO #PendingBilling', @Definition);
DECLARE @PendingSlotPosition INT = CHARINDEX(N'PB.Slot', @Definition);

IF @PendingIntoPosition = 0 OR @PendingSlotPosition = 0
    THROW 50001, 'The pending-billing Slot projection was not found.', 1;

IF @PendingSlotPosition < @PendingIntoPosition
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

DECLARE @SentIntoPosition INT = CHARINDEX(N'INTO #SentBillingPeriod', @Definition);
DECLARE @SentPeriodPosition INT = CHARINDEX
(
    N'CAST(O.BillingPeriod AS NVARCHAR(50)) AS BillingPeriod',
    @Definition
);

IF @SentIntoPosition = 0 OR @SentPeriodPosition = 0
    THROW 50003, 'The sent-billing-period projection was not found.', 1;

IF @SentPeriodPosition < @SentIntoPosition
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
        CONVERT(INT, ISNULL(O.BillingCount, 0)) AS Slot'
    );
END;

-- Slot zero is the first billing occurrence in ProjectBillingDetails.  The
-- legacy tracking sheet stores that occurrence as NULL for most projects.
-- Keep explicitly numbered later slots unchanged.
SET @Definition = REPLACE(@Definition, N'ISNULL(PB.Slot, 1)', N'ISNULL(PB.Slot, 0)');
SET @Definition = REPLACE(@Definition, N'ISNULL(B.Slot, 1)', N'ISNULL(B.Slot, 0)');
SET @Definition = REPLACE(@Definition, N'ISNULL(IM.Slot, 1)', N'ISNULL(IM.Slot, 0)');
SET @Definition = REPLACE(@Definition, N'ISNULL(current561.Slot, 1)', N'ISNULL(current561.Slot, 0)');
SET @Definition = REPLACE(@Definition, N'ISNULL(O.BillingCount, 1)', N'ISNULL(O.BillingCount, 0)');
SET @Definition = REPLACE
(
    @Definition,
    N'CONVERT(INT, ISNULL(O.BillingCount, 0))',
    N'CASE WHEN ISNULL(O.BillingCount, 1) = 1
             THEN 0 ELSE CONVERT(INT, O.BillingCount) END'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ISNULL(O.BillingCount, 0)',
    N'CASE WHEN ISNULL(O.BillingCount, 1) = 1
             THEN 0 ELSE CONVERT(INT, O.BillingCount) END'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ELSE 1
          END AS Slot',
    N'ELSE 0
          END AS Slot'
);
SET @Definition = REPLACE
(
    @Definition,
    N'ELSE 1
        END AS Slot',
    N'ELSE 0
        END AS Slot'
);

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
IF @CreatePosition = 0
    THROW 50002, 'CREATE PROCEDURE header was not found.', 1;

SET @Definition = STUFF
(
    @Definition,
    @CreatePosition,
    LEN(N'CREATE PROCEDURE'),
    N'ALTER PROCEDURE'
);

EXEC sys.sp_executesql @Definition;
GO
