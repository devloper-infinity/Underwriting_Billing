USE [InfinityBilling_UW];
GO

/* Project 695 uses the same dynamic summary result shape as project 217. */
DECLARE @Definition NVARCHAR(MAX) = OBJECT_DEFINITION
(
    OBJECT_ID(N'dbo.usp_GetProjectCost3_HighestFirst_UW_Dynamic_ForSummary_Preview_ForMerge')
);

IF @Definition IS NULL
    THROW 50000, 'Merged costing procedure was not found.', 1;

SET @Definition = REPLACE
(
    @Definition,
    N'else if @ProjectID = 217',
    N'else if @ProjectID = 217 OR @ProjectID = 695'
);

IF CHARINDEX(N'@ProjectID = 217 OR @ProjectID = 695', @Definition) = 0
    THROW 50001, 'Project 695 costing summary branch was not updated.', 1;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition,
                        LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO
