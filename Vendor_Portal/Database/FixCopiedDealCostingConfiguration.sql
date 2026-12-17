USE [InfinityBilling_UW];
GO

/*
    A copied deal was displayed as configured by usp_GetAllConfiguredParameters,
    but invoice costing only reads exact IBV_ClientProcess rows.  Materialize
    the inherited configuration when the deal/process is created so both paths
    use the same configuration.
*/
ALTER PROCEDURE [dbo].[usp_InsertUWProcess_Revised]
    @ProcessName NVARCHAR(500),
    @ProjectId INT,
    @AddedBy INT,
    @FromDealNo NVARCHAR(100) = NULL,
    @ToDealNo NVARCHAR(100) = NULL
AS
BEGIN
    DECLARE @Identity INT;

    IF NOT EXISTS
    (
        SELECT 1
        FROM dbo.InfinityBilling_UWProcess
        WHERE ProjectId = @ProjectId
          AND ProcessName = @ProcessName
    )
    BEGIN
        INSERT dbo.InfinityBilling_UWProcess(ProcessName, ProjectId, AddedBy)
        VALUES(@ProcessName, @ProjectId, @AddedBy);

        SET @Identity = SCOPE_IDENTITY();

        IF NULLIF(LTRIM(RTRIM(@FromDealNo)), N'') IS NOT NULL
           AND NULLIF(LTRIM(RTRIM(@ToDealNo)), N'') IS NOT NULL
        BEGIN
            IF NOT EXISTS (SELECT 1 FROM dbo.DealCopy WHERE ToDealNo = @ToDealNo)
                INSERT dbo.DealCopy(ToDealNo, FromDealNo, AddedBy, AddedDate)
                VALUES(@ToDealNo, @FromDealNo, @AddedBy, GETDATE());

            IF NOT EXISTS
            (
                SELECT 1
                FROM dbo.InfinityBilling_ParametersValuesCostingUW
                WHERE IBV_ERPProjectId = @ProjectId
                  AND IBV_ClientProcess = @ToDealNo
            )
            BEGIN
                INSERT dbo.InfinityBilling_ParametersValuesCostingUW
                (
                    IBV_Domain, IBV_ERPProjectId, IBV_ParameterId,
                    IBV_IsApplicable, IBV_VendorBilling, IBV_BillingType,
                    IBV_ChargeType, IBV_CommentFromBDM, IBV_CostingColumn,
                    IBV_Remark, IBP_AddedBy, IBP_AddedDate,
                    IBV_ApproveInd, IBV_ApproveAddedBy, IBV_ApproveAddedDate,
                    IBV_isBundle, IBV_Margin, IBV_ClientProcess
                )
                SELECT
                    source.IBV_Domain, source.IBV_ERPProjectId,
                    source.IBV_ParameterId, source.IBV_IsApplicable,
                    source.IBV_VendorBilling, source.IBV_BillingType,
                    source.IBV_ChargeType, source.IBV_CommentFromBDM,
                    source.IBV_CostingColumn, source.IBV_Remark,
                    @AddedBy, GETDATE(), source.IBV_ApproveInd,
                    source.IBV_ApproveAddedBy, source.IBV_ApproveAddedDate,
                    source.IBV_isBundle, source.IBV_Margin, @ToDealNo
                FROM dbo.InfinityBilling_ParametersValuesCostingUW source
                WHERE source.IBV_ERPProjectId = @ProjectId
                  AND source.IBV_ClientProcess = @FromDealNo;
            END;
        END;

        RETURN @Identity;
    END;

    RETURN 2;
END;
GO

-- Backfill the already-created copied deal reported in this issue.
IF NOT EXISTS
(
    SELECT 1
    FROM dbo.InfinityBilling_ParametersValuesCostingUW
    WHERE IBV_ERPProjectId = 217
      AND IBV_ClientProcess = N'667-396'
)
BEGIN
    INSERT dbo.InfinityBilling_ParametersValuesCostingUW
    (
        IBV_Domain, IBV_ERPProjectId, IBV_ParameterId,
        IBV_IsApplicable, IBV_VendorBilling, IBV_BillingType,
        IBV_ChargeType, IBV_CommentFromBDM, IBV_CostingColumn,
        IBV_Remark, IBP_AddedBy, IBP_AddedDate,
        IBV_ApproveInd, IBV_ApproveAddedBy, IBV_ApproveAddedDate,
        IBV_isBundle, IBV_Margin, IBV_ClientProcess
    )
    SELECT
        source.IBV_Domain, source.IBV_ERPProjectId,
        source.IBV_ParameterId, source.IBV_IsApplicable,
        source.IBV_VendorBilling, source.IBV_BillingType,
        source.IBV_ChargeType, source.IBV_CommentFromBDM,
        source.IBV_CostingColumn, source.IBV_Remark,
        8128, GETDATE(), source.IBV_ApproveInd,
        source.IBV_ApproveAddedBy, source.IBV_ApproveAddedDate,
        source.IBV_isBundle, source.IBV_Margin, N'667-396'
    FROM dbo.InfinityBilling_ParametersValuesCostingUW source
    WHERE source.IBV_ERPProjectId = 217
      AND source.IBV_ClientProcess = N'667-390';
END;
GO
