USE [InfinityBilling_UW];
GO

/* Complete the new ERP billing-field setup for project 695 / project 2128. */
DECLARE @Fields TABLE
(
    DomainFieldID INT NOT NULL,
    TempOrdinal INT NOT NULL,
    SequenceNo INT NOT NULL
);

INSERT @Fields(DomainFieldID, TempOrdinal, SequenceNo)
VALUES
    (1,   1, 1),   -- Deal No
    (2,   2, 2),   -- Loan #1
    (4,   6, 6),   -- Order Date
    (366, 41, 78), -- Dispatch Date
    (710, 44, 81), -- Pay History Review
    (912, 45, 82), -- Collection Comments Review
    (960, 46, 83), -- Updated Title
    (793, 47, 84); -- Description of Services

INSERT InfinityERP.dbo.WBT_ProjectWiseFieldMaster
(
    FieldName, ProjectId, DomainId, isVisible, isEditable,
    IsSubProcess, AddedBy, AddedDate, isDelete
)
SELECT
    fields.DomainFieldID, 695, 9, 1, 0,
    N'No', 277, GETDATE(), 0
FROM @Fields fields
WHERE NOT EXISTS
(
    SELECT 1
    FROM InfinityERP.dbo.WBT_ProjectWiseFieldMaster existing
    WHERE existing.ProjectId = 695
      AND existing.FieldName = fields.DomainFieldID
      AND ISNULL(existing.isDelete, 0) = 0
);

INSERT InfinityERP.dbo.WBT_ColumnMapping
(
    ProjectID, ProjectFieldID, CoumnID, ForBilling, isDelete,
    AddedBy, AddedDate, isCreate, SequenceNo, isUnique, ForImport
)
SELECT
    695, projectField.ProjectFieldId, columnMap.ColumnId, 1, 0,
    277, GETDATE(), 1, fields.SequenceNo, 0, 1
FROM @Fields fields
INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster projectField
    ON projectField.ProjectId = 695
   AND projectField.FieldName = fields.DomainFieldID
   AND ISNULL(projectField.isDelete, 0) = 0
INNER JOIN InfinityERP.dbo.WBT_ColumnMaster columnMap
    ON columnMap.ColumnName = N'Temp' + CONVERT(NVARCHAR(10), fields.TempOrdinal)
WHERE NOT EXISTS
(
    SELECT 1
    FROM InfinityERP.dbo.WBT_ColumnMapping existing
    WHERE existing.ProjectID = 695
      AND existing.ProjectFieldID = projectField.ProjectFieldId
      AND ISNULL(existing.isDelete, 0) = 0
);
GO

/* Route project 695 deal rows to its single configured costing process. */
DECLARE @Definition NVARCHAR(MAX) =
    OBJECT_DEFINITION(OBJECT_ID(N'dbo.usp_GetAllMergedBilling'));

IF @Definition IS NULL
    THROW 50000, 'dbo.usp_GetAllMergedBilling was not found.', 1;

SET @Definition = REPLACE
(
    @Definition,
    N'        open c_bill',
    N'        DECLARE @ResolvedCostingProcess NVARCHAR(1000) =
            CASE WHEN @ProjectID = 695
                 THEN N''Limited Scope Mortgage Asset Review''
                 ELSE N'''' END;

        open c_bill'
);

SET @Definition = REPLACE
(
    @Definition,
    N'exec usp_GetProjectCost3_HighestFirst_UW_Dynamic_ForSummary_Preview_ForMerge @ProjectID, @DealNo,'''',@Slot',
    N'exec usp_GetProjectCost3_HighestFirst_UW_Dynamic_ForSummary_Preview_ForMerge
                     @ProjectID, @DealNo, @ResolvedCostingProcess, @Slot'
);

IF CHARINDEX(N'@ProjectID = 695', @Definition) = 0
    THROW 50001, 'Project 695 costing call was not updated.', 1;

DECLARE @CreatePosition INT = CHARINDEX(N'CREATE PROCEDURE', UPPER(@Definition));
SET @Definition = STUFF(@Definition, @CreatePosition,
                        LEN(N'CREATE PROCEDURE'), N'ALTER PROCEDURE');
EXEC sys.sp_executesql @Definition;
GO
