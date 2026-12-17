/*
    Deploy to InfinityBilling_UW after SyncNewERPTrackerBilling.sql.

    Replaces only the normal-project source-loading block in
    dbo.usp_GetAllMergedBilling. All special billing and costing logic remains
    unchanged.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ProcedureName SYSNAME = N'dbo.usp_GetAllMergedBilling';
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(@ProcedureName, N'P'));

IF @Definition IS NULL
    THROW 50001, 'dbo.usp_GetAllMergedBilling was not found.', 1;

-- Idempotent upgrade path for a procedure already patched by this script.
IF @Definition LIKE N'%Do not reload or%'
BEGIN
    -- Upgrade the earlier offset patch: new ERP periods are used as passed.
    SET @Definition = REPLACE
    (
        @Definition,
        N'   DECLARE @DataPeriodFrom DATE = DATEADD(MONTH, 1, @RequestedPeriodFrom);
',
        N''
    );
    SET @Definition = REPLACE
    (
        @Definition,
        N'@DataPeriodFrom',
        N'@RequestedPeriodFrom'
    );

    GOTO ApplyAlter;
END;

DECLARE @SourceStart INT = CHARINDEX(N'if @ProjectID <>464', @Definition);
DECLARE @SpecialBranch INT = CHARINDEX(N'declare @ActualProjectId', @Definition, @SourceStart);
DECLARE @SourceEnd INT = CHARINDEX(N'else', @Definition, @SourceStart);

IF @SourceStart = 0 OR @SpecialBranch = 0 OR @SourceEnd = 0 OR @SourceEnd > @SpecialBranch
    THROW 50002, 'The normal-project source block could not be identified; no change was made.', 1;

DECLARE @Replacement NVARCHAR(MAX) = N'if @ProjectID <> 464
 begin
   DECLARE @RequestedPeriodText nvarchar(1000) =
       LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX(''~'', @BillingPeriod) - 1)));
   DECLARE @RequestedPeriodFrom DATE;

   IF ISDATE(@RequestedPeriodText) = 0
       THROW 50010, ''A valid monthly billing period is required.'', 1;

   SET @RequestedPeriodFrom = CONVERT(DATE, @RequestedPeriodText, 106);

   IF @RequestedPeriodFrom >= CONVERT(DATE, ''20261101'', 112)
   BEGIN
       -- New ERP tracker uses the billing period passed by the page as-is.
       SET @FromDate1 = REPLACE(CONVERT(nvarchar(11), @RequestedPeriodFrom, 106), '' '', ''-'');
       SET @ToDate2 = REPLACE(CONVERT(nvarchar(11), EOMONTH(@RequestedPeriodFrom), 106), '' '', ''-'');

       -- GetMergedBillingFor561_Revised synchronizes the mapped new-tracker
       -- rows immediately before this procedure is called. Do not reload or
       -- delete those rows here.
   END
   ELSE
   BEGIN
       -- Original WBT behavior is retained unchanged for historical billing.
       SET @Date = REPLACE(CONVERT(nvarchar(12), DATEADD(month, 1, @RequestedPeriodFrom), 106), '' '', ''-'');
       SET @FromDate1 = @Date;
       SET @ToDate2 = REPLACE(CONVERT(nvarchar(12), EOMONTH(CONVERT(date, @Date, 106)), 106), '' '', ''-'');

       IF EXISTS
       (
           SELECT 1
           FROM InfinityBilling_OrderDetail W
           WHERE W.ProjectID = @ProjectID
             AND CONVERT(date, W.BillingAddedDate, 106)
                    BETWEEN CONVERT(date, @FromDate1, 106) AND CONVERT(date, @ToDate2, 106)
             AND W.IsSendtoClient IS NULL
       )
       BEGIN
           DELETE FROM InfinityBilling_OrderDetail
           WHERE ProjectID = @ProjectID
             AND CONVERT(date, BillingAddedDate, 106)
                    BETWEEN CONVERT(date, @FromDate1, 106) AND CONVERT(date, @ToDate2, 106)
             AND IsSendtoClient IS NULL;
       END;

       SELECT @Columns = STUFF
       ((
           SELECT '','' + QUOTENAME(C.name)
           FROM sys.columns C
           WHERE C.object_id = OBJECT_ID(''dbo.InfinityBilling_OrderDetail'')
             AND C.is_identity = 0
             AND EXISTS
             (
                 SELECT 1
                 FROM Underwriting.sys.columns WC
                 INNER JOIN Underwriting.sys.tables WT ON WT.object_id = WC.object_id
                 INNER JOIN Underwriting.sys.schemas WS ON WS.schema_id = WT.schema_id
                 WHERE WT.name = ''WBT_TrackingSheet''
                   AND WS.name = ''dbo''
                   AND WC.name = C.name
             )
           ORDER BY C.column_id
           FOR XML PATH(''''), TYPE
       ).value(''.'', ''nvarchar(max)''), 1, 1, '''');

       SET @SQL = N''INSERT dbo.InfinityBilling_OrderDetail('' + @Columns + N'')
                     SELECT '' + @Columns + N''
                     FROM Underwriting.dbo.WBT_TrackingSheet
                     WHERE ProjectID=@PProjectID
                       AND CONVERT(date, BillingAddedDate, 106)
                           BETWEEN @PFromDate AND @PToDate;'';

       EXEC sys.sp_executesql
           @SQL,
           N''@PProjectID int,@PFromDate date,@PToDate date'',
           @PProjectID=@ProjectID,
           @PFromDate=@FromDate1,
           @PToDate=@ToDate2;
   END;
 end
 ';

SET @Definition = STUFF(@Definition, @SourceStart, @SourceEnd - @SourceStart, @Replacement);

ApplyAlter:
-- Replace the complete cursor query on every deployment. This removes any
-- older duplicated filters and keeps new-period selection independent of
-- BillingAddedDate, which now stores the actual date billing was added/sent.
DECLARE @CursorStart INT = CHARINDEX(
    N'DECLARE C_BILL CURSOR', UPPER(@Definition));
DECLARE @CursorEnd INT = CHARINDEX(
    N'OPEN C_BILL', UPPER(@Definition), @CursorStart);

IF @CursorStart = 0 OR @CursorEnd = 0
    THROW 50004, 'The merged-billing costing cursor could not be identified.', 1;

DECLARE @CursorQuery NVARCHAR(MAX) = N'declare c_bill cursor for
        select distinct
            case when @ProjectID = 199 then detail.Temp1 else detail.BillingPeriod end,
            detail.BillingCount
        from InfinityBilling_OrderDetail detail
        where detail.ProjectId=@ProjectID
          and
          (
              (
                  @RequestedPeriodFrom is null
                  and cast(detail.BillingAddedDate as date) between
                      cast(@FromDate1 as date) and cast(@ToDate2 as date)
              )
              or
              (
                  @RequestedPeriodFrom >= convert(date, ''20261101'', 112)
                  and nullif(ltrim(rtrim(detail.Temp181)), '''') is not null
                  and exists
                  (
                      select 1
                      from InfinityERP.dbo.Project sourceProject
                      where sourceProject.ProjectID = @ProjectID
                        and
                        (
                            (
                                sourceProject.SubdomainID = 15
                                and exists
                                (
                                    select 1
                                    from InfinityERP.dbo.OLTracking_MonthlyBilling billing
                                    where billing.ProjectID = @ProjectID
                                      and convert(varchar(50), billing.ItemID) = detail.Temp181
                                      and billing.BillingYear = year(@RequestedPeriodFrom)
                                      and billing.BillingMonth = month(@RequestedPeriodFrom)
                                      and billing.IsVerified = 1
                                )
                            )
                            or
                            (
                                sourceProject.SubdomainID = 19
                                and exists
                                (
                                    select 1
                                    from InfinityERP.dbo.OLTracking_UnderwritingBilling billing
                                    where billing.ProjectID = @ProjectID
                                      and convert(varchar(50), billing.ItemID) = detail.Temp181
                                      and billing.PeriodFrom = @RequestedPeriodFrom
                                      and billing.PeriodTo = eomonth(@RequestedPeriodFrom)
                                      and billing.IsBilled = 1
                                )
                            )
                        )
                  )
              )
              or
              (
                  @RequestedPeriodFrom < convert(date, ''20261101'', 112)
                  and cast(detail.BillingAddedDate as date) between
                      cast(@FromDate1 as date) and cast(@ToDate2 as date)
                  and nullif(ltrim(rtrim(detail.Temp181)), '''') is null
              )
          )
        ';

SET @Definition = STUFF(
    @Definition, @CursorStart, @CursorEnd - @CursorStart, @CursorQuery);

-- Normalize an earlier project-199 deployment that temporarily added a third
-- cursor value. The summary procedure expects the original two-column shape.
SET @Definition = REPLACE
(
    @Definition,
    N'fetch next from c_bill into @DealNo, @Slot, @Month',
    N'fetch next from c_bill into @DealNo, @Slot'
);
SET @Definition = REPLACE
(
    @Definition,
    N'@ProjectID, @DealNo,@Month,@Slot',
    N'@ProjectID, @DealNo,'''',@Slot'
);

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
IF @CreatePosition > 0
    SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
ELSE
BEGIN
    SET @CreatePosition = CHARINDEX(N'CREATE PROC', UPPER(@Definition));
    IF @CreatePosition > 0
        SET @Definition = STUFF(@Definition, @CreatePosition, LEN(N'CREATE PROC'), N'ALTER PROC');
    ELSE
        THROW 50003, 'Unexpected stored-procedure definition; no change was made.', 1;
END;

BEGIN TRANSACTION;
EXEC sys.sp_executesql @Definition;
COMMIT TRANSACTION;
GO
