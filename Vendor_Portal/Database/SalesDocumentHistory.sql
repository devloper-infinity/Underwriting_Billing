IF OBJECT_ID(N'dbo.InfinityBilling_SalesDocumentHistory', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.InfinityBilling_SalesDocumentHistory
    (
        SalesDocumentHistoryId BIGINT IDENTITY(1,1) NOT NULL
            CONSTRAINT PK_InfinityBilling_SalesDocumentHistory PRIMARY KEY,
        ProjectApprovalId BIGINT NOT NULL,
        DocumentType NVARCHAR(50) NOT NULL,
        FilePath NVARCHAR(4000) NOT NULL,
        OriginalFileName NVARCHAR(500) NOT NULL,
        DateAdded DATETIME2(0) NOT NULL
            CONSTRAINT DF_InfinityBilling_SalesDocumentHistory_DateAdded DEFAULT (SYSDATETIME()),
        AddedBy BIGINT NOT NULL,
        CONSTRAINT CK_InfinityBilling_SalesDocumentHistory_DocumentType
            CHECK (DocumentType IN (N'Scope Document', N'NDA', N'MSA'))
    );

    CREATE INDEX IX_InfinityBilling_SalesDocumentHistory_ProjectDate
        ON dbo.InfinityBilling_SalesDocumentHistory(ProjectApprovalId, DateAdded DESC);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Billing_InsertSalesDocumentHistory
    @ProjectApprovalId BIGINT,
    @DocumentType NVARCHAR(50),
    @FilePath NVARCHAR(4000),
    @OriginalFileName NVARCHAR(500),
    @AddedBy BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT dbo.InfinityBilling_SalesDocumentHistory
        (ProjectApprovalId, DocumentType, FilePath, OriginalFileName, AddedBy)
    VALUES
        (@ProjectApprovalId, @DocumentType, @FilePath, @OriginalFileName, @AddedBy);
END;
GO

CREATE OR ALTER PROCEDURE dbo.usp_Billing_GetSalesDocumentHistory
    @ProjectApprovalId BIGINT
AS
BEGIN
    SET NOCOUNT ON;

    SELECT DocumentType, FilePath, OriginalFileName, DateAdded, AddedBy
    FROM dbo.InfinityBilling_SalesDocumentHistory
    WHERE ProjectApprovalId = @ProjectApprovalId
    ORDER BY DateAdded DESC, SalesDocumentHistoryId DESC;
END;
GO
