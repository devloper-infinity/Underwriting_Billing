/*
    Deploy to InfinityBilling_UW.

    Keeps historical billing on WBT_TrackingSheet.  Some legacy Original
    Balance values are not numeric.  The old unconditional CAST is inside a
    swallowed TRY/CATCH and can leave the caller transaction uncommittable,
    after which #tblResult1 creation and use fail with errors 3930/208.
*/
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @ProcedureName SYSNAME =
    N'dbo.usp_GetProjectCost3_HighestFirst_UW_Dynamic_ForSummary_Preview_Exception_Merge';
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION(OBJECT_ID(@ProcedureName, N'P'));

IF @Definition IS NULL
    THROW 50200, 'The legacy exception costing procedure was not found.', 1;

DECLARE @SafePredicate NVARCHAR(MAX) =
    N'where ISNUMERIC(REPLACE(REPLACE([Original Balance], CHAR(44), N''''), CHAR(36), N''''))=1
      and CONVERT(decimal(18,2),REPLACE(REPLACE([Original Balance], CHAR(44), N''''), CHAR(36), N''''))>1250000';

DECLARE @PredicateStart INT = CHARINDEX(
    N'where cast(Replace(Replace([Original Balance]', @Definition);
DECLARE @PredicateEnd INT = CHARINDEX(N'>1250000', @Definition, @PredicateStart);

IF @PredicateStart > 0 AND @PredicateEnd > @PredicateStart
    SET @Definition = STUFF
    (
        @Definition,
        @PredicateStart,
        @PredicateEnd + LEN(N'>1250000') - @PredicateStart,
        @SafePredicate
    );
ELSE IF CHARINDEX(N'ISNUMERIC(REPLACE(REPLACE([Original Balance]', @Definition) = 0
    THROW 50201, 'The unsafe Original Balance predicate could not be identified.', 1;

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
        THROW 50202, 'Unexpected legacy exception costing definition.', 1;
END;

BEGIN TRANSACTION;
EXEC sys.sp_executesql @Definition;
COMMIT TRANSACTION;
GO
