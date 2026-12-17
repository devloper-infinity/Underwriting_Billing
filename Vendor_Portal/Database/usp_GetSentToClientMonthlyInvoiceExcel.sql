/*
    Read-only source for the Sent To Client Excel download.
    ProjectName 561 is ProjectID 70.  The archived rows already represent the
    invoiced month, so this procedure must never rebuild InfinityBilling_OrderDetail.
*/
IF OBJECT_ID(N'dbo.usp_GetSentToClientMonthlyInvoiceExcel', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_GetSentToClientMonthlyInvoiceExcel;
GO

CREATE PROCEDURE dbo.usp_GetSentToClientMonthlyInvoiceExcel
    @ProjectID      INT,
    @BillingPeriod  NVARCHAR(1000)
AS
BEGIN
    SET NOCOUNT ON;

    IF @ProjectID = 70
    BEGIN
        ;WITH LoanData AS
        (
            SELECT
                W.TrackingSheetID, W.Temp2 AS [PRP ID], W.Temp3 AS [Seller Loan ID],
                W.Temp1 AS [Infinity Deal#], W.Temp165 AS [Client Name],
                W.Temp8 AS [Purchase Entity], W.Temp45 AS [Received Date],
                W.Temp37 AS [Dispatch Date], W.Temp40 AS [Original Balance],
                W.Temp189 AS [Channel], ISNULL(CM.CleanLoan, 'No') AS [Clean Loan? (Yes/No)],
                CASE WHEN ISNULL(CM.CleanLoan, 'No') = 'Yes' THEN 'No'
                     WHEN W.Temp38 = 'Yes' THEN 'Yes'
                     ELSE 'No' END AS [TRID Charges Applicable? (Yes/No)],
                CASE WHEN LEN(ISNULL(W.Temp116, '')) > 1 AND ISNULL(CM.CleanLoan, 'No') = 'No'
                     THEN 'Yes' ELSE 'No' END AS [Loan Docs Inventory Charges Applicable (Yes/No)],
                W.Temp116 AS [Loan Docs Inventory (in Mins)],
                CASE WHEN ISNUMERIC(REPLACE(REPLACE(REPLACE(W.Temp40, ' ', ''), ',', ''), '$', '')) = 1
                          AND CAST(REPLACE(REPLACE(REPLACE(W.Temp40, ' ', ''), ',', ''), '$', '') AS DECIMAL(18,2)) >= 1250000
                     THEN 'Yes' ELSE 'No' END AS [Uninsured Loan? (Yes/No)],
                ROW_NUMBER() OVER
                (
                    PARTITION BY W.Temp2, W.Temp3, W.Temp1, W.Temp165, W.Temp8,
                                 W.Temp45, W.Temp37, W.Temp40, W.Temp189,
                                 ISNULL(CM.CleanLoan, 'No'), W.Temp38, W.Temp116
                    ORDER BY W.TrackingSheetID
                ) AS ChargeRow
            FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling W
            LEFT JOIN dbo.InfinityBilling_ChannelMaster CM ON CM.Channel = W.Temp189
            WHERE W.ProjectID = @ProjectID
              AND W.BillingPeriod = @BillingPeriod
        ), Costed AS
        (
            SELECT L.*,
                CAST(CASE WHEN L.ChargeRow <> 1 THEN 0
                          WHEN L.[Clean Loan? (Yes/No)] = 'Yes'
                          THEN COALESCE(CLDeal.CleanLoanRate, CLProject.CleanLoanRate, 0)
                          ELSE CASE WHEN ISNUMERIC(PerLoan.IBV_Remark) = 1 THEN CONVERT(DECIMAL(18,2), PerLoan.IBV_Remark) ELSE 0 END END AS DECIMAL(18,2)) AS PerLoanCharge,
                CAST(CASE WHEN L.ChargeRow <> 1 THEN 0
                          WHEN L.[Uninsured Loan? (Yes/No)] = 'No'
                          THEN CASE WHEN ISNUMERIC(Ins.IBV_Remark) = 1 THEN CONVERT(DECIMAL(18,2), Ins.IBV_Remark) ELSE 0 END ELSE 0 END AS DECIMAL(18,2)) AS InsuranceCharge,
                CAST(CASE WHEN L.ChargeRow <> 1 THEN 0
                          WHEN L.[Clean Loan? (Yes/No)] = 'No' AND L.[TRID Charges Applicable? (Yes/No)] = 'Yes'
                          THEN CASE WHEN ISNUMERIC(Trid.IBV_Remark) = 1 THEN CONVERT(DECIMAL(18,2), Trid.IBV_Remark) ELSE 0 END ELSE 0 END AS DECIMAL(18,2)) AS TridCharge,
                CAST(CASE WHEN L.ChargeRow <> 1 THEN 0
                          WHEN L.[Clean Loan? (Yes/No)] = 'No'
                               AND L.[Loan Docs Inventory Charges Applicable (Yes/No)] = 'Yes'
                          THEN (CASE WHEN ISNUMERIC(L.[Loan Docs Inventory (in Mins)]) = 1 THEN CONVERT(DECIMAL(18,2), L.[Loan Docs Inventory (in Mins)]) ELSE 0 END / 60)
                               * CASE WHEN ISNUMERIC(LoanDocs.IBV_Remark) = 1 THEN CONVERT(DECIMAL(18,2), LoanDocs.IBV_Remark) ELSE 0 END
                          ELSE 0 END AS DECIMAL(18,2)) AS DocumentCharge
            FROM LoanData L
            LEFT JOIN dbo.InfinityBilling_CleanLoanCostingMaster CLDeal
              ON CLDeal.ProjectID = @ProjectID AND CLDeal.DealNo = L.[Infinity Deal#]
            LEFT JOIN dbo.InfinityBilling_CleanLoanCostingMaster CLProject
              ON CLProject.ProjectID = @ProjectID AND CLProject.DealNo IS NULL
            LEFT JOIN dbo.InfinityBilling_ParametersValuesCostingUW PerLoan
              ON PerLoan.IBV_ClientProcess = L.[Infinity Deal#] AND PerLoan.IBV_ParameterID = 1
            LEFT JOIN dbo.InfinityBilling_ParametersValuesCostingUW Ins
              ON Ins.IBV_ClientProcess = L.[Infinity Deal#] AND Ins.IBV_ParameterID = 40
            LEFT JOIN dbo.InfinityBilling_ParametersValuesCostingUW Trid
              ON Trid.IBV_ClientProcess = L.[Infinity Deal#] AND Trid.IBV_ParameterID = 41
            LEFT JOIN dbo.InfinityBilling_ParametersValuesCostingUW LoanDocs
              ON LoanDocs.IBV_ClientProcess = L.[Infinity Deal#] AND LoanDocs.IBV_ParameterID = 107
        )
        SELECT TrackingSheetID, [PRP ID], [Seller Loan ID], [Infinity Deal#], [Client Name],
               [Purchase Entity], '' AS [Paying Entity], [Received Date], [Dispatch Date],
               [Original Balance], [Channel], [Clean Loan? (Yes/No)],
               [TRID Charges Applicable? (Yes/No)],
               [Loan Docs Inventory Charges Applicable (Yes/No)],
               [Loan Docs Inventory (in Mins)], PerLoanCharge AS [Per Loan Charges],
               InsuranceCharge AS [Repurchase Insurance coverage],
               TridCharge AS [TRID loan Charges], DocumentCharge AS [Loan Document Inventory Charges],
               CAST(PerLoanCharge + InsuranceCharge + TridCharge + DocumentCharge AS DECIMAL(18,2)) AS Total,
               [Uninsured Loan? (Yes/No)]
        INTO #MonthlyResult
        FROM Costed;

        /* The archive does not retain the old CleanLoan flag that controlled
           TRID/document charges. Reconcile those optional components to the
           amount that was actually invoiced, without changing base/insurance. */
        DECLARE @InvoiceAmount DECIMAL(18,2);
        DECLARE @BaseAmount DECIMAL(18,2);
        DECLARE @TridAmount DECIMAL(18,2);
        DECLARE @DocumentAmount DECIMAL(18,2);
        DECLARE @IncludeTrid BIT = 0;
        DECLARE @IncludeDocument BIT = 0;

        SELECT TOP (1) @InvoiceAmount =
               CASE WHEN ISNUMERIC(NULLIF(Invoice_Amount, N'')) = 1
                    THEN CONVERT(DECIMAL(18,2), Invoice_Amount)
                    WHEN ISNUMERIC(TotalAmount) = 1
                    THEN CONVERT(DECIMAL(18,2), TotalAmount) ELSE 0 END
        FROM dbo.InfinityBilling_InvoiceMaster
        WHERE ProjectID = @ProjectID AND BillingPeriod = @BillingPeriod
          AND ISNULL(DFlag, 0) = 0
        ORDER BY InvoiceID DESC;

        SELECT @BaseAmount = SUM([Per Loan Charges] + [Repurchase Insurance coverage]),
               @TridAmount = SUM([TRID loan Charges]),
               @DocumentAmount = SUM([Loan Document Inventory Charges])
        FROM #MonthlyResult;

        IF ABS((@BaseAmount + @TridAmount) - @InvoiceAmount) < ABS(@BaseAmount - @InvoiceAmount)
            SET @IncludeTrid = 1;
        IF ABS((@BaseAmount + @DocumentAmount) - @InvoiceAmount) <
           ABS((@BaseAmount + CASE WHEN @IncludeTrid = 1 THEN @TridAmount ELSE 0 END) - @InvoiceAmount)
        BEGIN
            SET @IncludeTrid = 0;
            SET @IncludeDocument = 1;
        END;
        IF ABS((@BaseAmount + @TridAmount + @DocumentAmount) - @InvoiceAmount) <
           ABS((@BaseAmount + CASE WHEN @IncludeTrid = 1 THEN @TridAmount ELSE 0 END
                            + CASE WHEN @IncludeDocument = 1 THEN @DocumentAmount ELSE 0 END) - @InvoiceAmount)
        BEGIN
            SET @IncludeTrid = 1;
            SET @IncludeDocument = 1;
        END;

        UPDATE #MonthlyResult
        SET [TRID loan Charges] = CASE WHEN @IncludeTrid = 1 THEN [TRID loan Charges] ELSE 0 END,
            [Loan Document Inventory Charges] = CASE WHEN @IncludeDocument = 1 THEN [Loan Document Inventory Charges] ELSE 0 END;
        UPDATE #MonthlyResult
        SET Total = [Per Loan Charges] + [Repurchase Insurance coverage]
                  + [TRID loan Charges] + [Loan Document Inventory Charges];

        DECLARE @OtherBillingPeriod NVARCHAR(100);
        DECLARE @PeriodText NVARCHAR(1000) =
            LTRIM(RTRIM(LEFT(@BillingPeriod, CHARINDEX('~', @BillingPeriod) - 1)));
        IF ISDATE(@PeriodText) = 0
            THROW 50001, 'A valid monthly billing period is required.', 1;
        DECLARE @PeriodStart DATE = CONVERT(DATE, @PeriodText, 106);
        SET @OtherBillingPeriod = DATENAME(MONTH, @PeriodStart) + N'~'
                                + CONVERT(NVARCHAR(4), YEAR(@PeriodStart));

        ALTER TABLE #MonthlyResult ADD OtherBillingSort BIT NOT NULL DEFAULT (0);

        INSERT INTO #MonthlyResult
            (TrackingSheetID, [PRP ID], [Seller Loan ID], [Infinity Deal#], [Client Name],
             [Purchase Entity], [Paying Entity], [Received Date], [Dispatch Date],
             [Original Balance], [Channel], [Clean Loan? (Yes/No)],
             [TRID Charges Applicable? (Yes/No)],
             [Loan Docs Inventory Charges Applicable (Yes/No)],
             [Loan Docs Inventory (in Mins)], [Per Loan Charges],
             [Repurchase Insurance coverage], [TRID loan Charges],
             [Loan Document Inventory Charges], Total,
             [Uninsured Loan? (Yes/No)], OtherBillingSort)
        SELECT 0, DisplayName, ChargeType, N'', N'',
               N'', N'', N'', N'', N'', N'', N'', N'', N'', N'',
               0, 0, 0, 0,
               CASE WHEN ISNUMERIC(Amount) = 1 THEN CONVERT(DECIMAL(18,2), Amount) ELSE 0 END, N'', 1
        FROM dbo.InfinityBilling_OtherBillingAmount
        WHERE BillingPeriod = @OtherBillingPeriod
          AND (ProjectId = CONVERT(NVARCHAR(20), @ProjectID) OR ProjectId IS NULL)
          AND NULLIF(LTRIM(RTRIM(ChargeType)), '') IS NOT NULL;

        SELECT TrackingSheetID, [PRP ID], [Seller Loan ID], [Infinity Deal#], [Client Name],
               [Purchase Entity], [Paying Entity], [Received Date], [Dispatch Date],
               [Original Balance], [Channel], [Clean Loan? (Yes/No)],
               [TRID Charges Applicable? (Yes/No)],
               [Loan Docs Inventory Charges Applicable (Yes/No)],
               [Loan Docs Inventory (in Mins)], [Per Loan Charges],
               [Repurchase Insurance coverage], [TRID loan Charges],
               [Loan Document Inventory Charges], Total,
               [Uninsured Loan? (Yes/No)]
        FROM #MonthlyResult
        ORDER BY OtherBillingSort, TrackingSheetID;
        SELECT ISNULL
        (
            (
                SELECT TOP (1)
                    CASE WHEN ISNUMERIC(NULLIF(Invoice_Amount, N'')) = 1
                         THEN CONVERT(DECIMAL(18,2), Invoice_Amount)
                         WHEN ISNUMERIC(TotalAmount) = 1
                         THEN CONVERT(DECIMAL(18,2), TotalAmount) ELSE 0 END
                FROM dbo.InfinityBilling_InvoiceMaster
                WHERE ProjectID = @ProjectID
                  AND BillingPeriod = @BillingPeriod
                  AND ISNULL(DFlag, 0) = 0
                ORDER BY InvoiceID DESC
            ), 0
        ) AS TotalCost;
        RETURN;
    END;

    /* Other projects: return only fields configured for billing, followed by
       the old Excel contract columns Price, Criteria and TotalCharges. */
    DECLARE @Columns NVARCHAR(MAX);
    DECLARE @Sql NVARCHAR(MAX);
    DECLARE @MappedProjectID INT = CASE WHEN @ProjectID = 171 THEN 83 ELSE @ProjectID END;
    DECLARE @DealColumn SYSNAME;
    DECLARE @ProcessColumn SYSNAME;
    DECLARE @DescriptionColumn SYSNAME;

    SELECT @Columns = STUFF((
        SELECT N',' + QUOTENAME(M.ColumnName) + N' AS ' + QUOTENAME(M.FieldName)
        FROM
        (
            SELECT C.ColumnName, Config.FieldName, CM.ProjectFieldID,
                   ROW_NUMBER() OVER (PARTITION BY C.ColumnName ORDER BY CM.ProjectFieldID) AS RN
            FROM InfinityERP.dbo.WBT_ColumnMapping CM
            INNER JOIN InfinityERP.dbo.WBT_ColumnMaster C
                ON C.ColumnId = CM.CoumnID
            INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster PWF
                ON PWF.ProjectFieldId = CM.ProjectFieldID
            INNER JOIN InfinityERP.dbo.WBT_DomianWiseFieldMaster DomainField
                ON DomainField.DomainFieldID = PWF.FieldName
            INNER JOIN InfinityERP.dbo.WBT_ProjectTrackingFieldConfig Config
                ON Config.ProjectID = PWF.ProjectId
               AND Config.IsDeleted = 0
               AND Config.IsForBilling = 1
               AND Config.IsBillingField = 0
               AND LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(Config.FieldName,
                         N' ', N''), N'#', N'no'), N'.', N''), N'-', N''), N'_', N'')) =
                   LOWER(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(DomainField.FieldName,
                         N' ', N''), N'#', N'no'), N'.', N''), N'-', N''), N'_', N''))
            WHERE PWF.ProjectId = @MappedProjectID
              AND ISNULL(CM.isDelete, 0) = 0
              AND C.ColumnName <> N'ProjectID'
        ) M
        WHERE M.FieldName IS NOT NULL AND M.RN = 1
        ORDER BY M.ProjectFieldID
        FOR XML PATH(''), TYPE).value('.', 'NVARCHAR(MAX)'), 1, 1, N'');

    IF NULLIF(@Columns, N'') IS NULL
        THROW 50002, 'No configured loan-level fields were found for this project.', 1;

    SELECT TOP (1) @DealColumn = C.ColumnName
    FROM InfinityERP.dbo.WBT_ColumnMapping CM
    INNER JOIN InfinityERP.dbo.WBT_ColumnMaster C ON C.ColumnId = CM.CoumnID
    INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster PWF ON PWF.ProjectFieldId = CM.ProjectFieldID
    INNER JOIN InfinityERP.dbo.WBT_DomianWiseFieldMaster D ON D.DomainFieldID = PWF.FieldName
    WHERE PWF.ProjectId = @MappedProjectID AND ISNULL(CM.isDelete,0)=0
      AND LOWER(REPLACE(REPLACE(D.FieldName,N' ',N''),N'#',N'no')) = N'dealno';

    SELECT TOP (1) @ProcessColumn = C.ColumnName
    FROM InfinityERP.dbo.WBT_ColumnMapping CM
    INNER JOIN InfinityERP.dbo.WBT_ColumnMaster C ON C.ColumnId = CM.CoumnID
    INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster PWF ON PWF.ProjectFieldId = CM.ProjectFieldID
    INNER JOIN InfinityERP.dbo.WBT_DomianWiseFieldMaster D ON D.DomainFieldID = PWF.FieldName
    WHERE PWF.ProjectId = @MappedProjectID AND ISNULL(CM.isDelete,0)=0
      AND LOWER(REPLACE(D.FieldName,N' ',N'')) = N'process';

    SELECT TOP (1) @DescriptionColumn = C.ColumnName
    FROM InfinityERP.dbo.WBT_ColumnMapping CM
    INNER JOIN InfinityERP.dbo.WBT_ColumnMaster C ON C.ColumnId = CM.CoumnID
    INNER JOIN InfinityERP.dbo.WBT_ProjectWiseFieldMaster PWF ON PWF.ProjectFieldId = CM.ProjectFieldID
    INNER JOIN InfinityERP.dbo.WBT_DomianWiseFieldMaster D ON D.DomainFieldID = PWF.FieldName
    WHERE PWF.ProjectId = @MappedProjectID AND ISNULL(CM.isDelete,0)=0
      AND LOWER(REPLACE(D.FieldName,N' ',N'')) = N'descriptionofservices';

    DECLARE @DealExpression NVARCHAR(300) = CASE WHEN @DealColumn IS NULL THEN N'N'''''
        ELSE N'Detail.' + QUOTENAME(@DealColumn) END;
    DECLARE @ProcessExpression NVARCHAR(300) = CASE WHEN @ProcessColumn IS NULL THEN N'N'''''
        ELSE N'Detail.' + QUOTENAME(@ProcessColumn) END;
    DECLARE @DescriptionExpression NVARCHAR(300) = CASE WHEN @DescriptionColumn IS NULL THEN N'N'''''
        ELSE N'Detail.' + QUOTENAME(@DescriptionColumn) END;

    SET @Sql = N'SELECT Detail.TrackingSheetID,' + @Columns + N',
        CAST(CASE WHEN ISNUMERIC(REPLACE(REPLACE(Cost.IBV_Remark,N''$'',N''''),N'','',N''''))=1
                  THEN CONVERT(DECIMAL(18,2),REPLACE(REPLACE(Cost.IBV_Remark,N''$'',N''''),N'','',N'''')) ELSE 0 END AS DECIMAL(18,2)) AS Price,
        ISNULL(CASE WHEN Cost.IBV_ParameterId=1 THEN N''Other''
                    ELSE REPLACE(REPLACE(REPLACE(Cost.IBV_CostingColumn,N''&amp;'',N''&''),N''&lt;'',N''<''),N''&gt;'',N''>'') END,N''Other'') AS Criteria,
        CAST(CASE WHEN ISNUMERIC(REPLACE(REPLACE(Cost.IBV_Remark,N''$'',N''''),N'','',N''''))=1
                  THEN CONVERT(DECIMAL(18,2),REPLACE(REPLACE(Cost.IBV_Remark,N''$'',N''''),N'','',N'''')) ELSE 0 END AS DECIMAL(18,2)) AS TotalCharges
      FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling Detail
      OUTER APPLY
      (
          SELECT TOP (1) Rate.IBV_Remark,Rate.IBV_CostingColumn,Rate.IBV_ParameterId
          FROM dbo.InfinityBilling_ParametersValuesCostingUW Rate
          WHERE Rate.IBV_ERPProjectId=@PProjectID
            AND Rate.IBV_IsApplicable=N''Yes''
            AND Rate.IBV_CostingColumn IS NOT NULL
            AND (Rate.IBV_ClientProcess=' + @DealExpression + N'
                 OR Rate.IBV_ClientProcess=' + @ProcessExpression + N')
            AND
            (
                REPLACE(REPLACE(REPLACE(Rate.IBV_CostingColumn,N''&amp;'',N''&''),N''&lt;'',N''<''),N''&gt;'',N''>'')=' + @DescriptionExpression + N'
                OR Rate.IBV_ParameterId=1
            )
          ORDER BY CASE WHEN REPLACE(REPLACE(REPLACE(Rate.IBV_CostingColumn,N''&amp;'',N''&''),N''&lt;'',N''<''),N''&gt;'',N''>'')=' + @DescriptionExpression + N' THEN 0 ELSE 1 END,
                   CASE WHEN Rate.IBV_ClientProcess=' + @DealExpression + N' THEN 0 ELSE 1 END,
                   Rate.IBV_ParameterId
      ) Cost
      WHERE Detail.ProjectID=@PProjectID AND Detail.BillingPeriod=@PBillingPeriod;

      SELECT ISNULL
      (
          (
              SELECT TOP (1)
                  CASE WHEN ISNUMERIC(NULLIF(Invoice_Amount,N''''))=1 THEN CONVERT(DECIMAL(18,2),Invoice_Amount)
                       WHEN ISNUMERIC(TotalAmount)=1 THEN CONVERT(DECIMAL(18,2),TotalAmount) ELSE 0 END
              FROM dbo.InfinityBilling_InvoiceMaster
              WHERE ProjectID=@PProjectID AND BillingPeriod=@PBillingPeriod AND ISNULL(DFlag,0)=0
              ORDER BY InvoiceID DESC
          ),0
      ) AS TotalCost;';

    EXEC sys.sp_executesql @Sql,
         N'@PProjectID INT, @PBillingPeriod NVARCHAR(1000)',
         @PProjectID = @ProjectID, @PBillingPeriod = @BillingPeriod;
END;
GO
