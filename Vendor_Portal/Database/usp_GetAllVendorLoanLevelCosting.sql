USE [InfinityBilling_UW];
GO

IF OBJECT_ID(N'dbo.usp_GetAllVendorLoanLevelCosting', N'P') IS NOT NULL
    DROP PROCEDURE dbo.usp_GetAllVendorLoanLevelCosting;
GO

CREATE PROCEDURE dbo.usp_GetAllVendorLoanLevelCosting
    @ProjectID INT,
    @FromDate  DATE,
    @ToDate    DATE
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @ProjectID IS NULL OR @ProjectID <= 0
        THROW 50001, N'ProjectID is required.', 1;
    IF @FromDate IS NULL OR @ToDate IS NULL
        THROW 50002, N'FromDate and ToDate are required.', 1;
    IF @FromDate > @ToDate
        THROW 50003, N'FromDate must not be after ToDate.', 1;

    DECLARE @ProjectName NVARCHAR(200) =
    (
        SELECT TOP (1) ProjectName
        FROM InfinityERP.dbo.Project
        WHERE ProjectID = @ProjectID
    );

    IF @ProjectName IS NULL
        THROW 50004, N'ProjectID was not found in InfinityERP.', 1;

    DECLARE @SciennaRate DECIMAL(18,4) =
    (
        SELECT TOP (1) TRY_CONVERT(DECIMAL(18,4), Rate)
        FROM [Infinity-UWVendorBilling].dbo.VenodrRateConfigurationMaster
        WHERE Vendor = N'Scienna'
        ORDER BY TRY_CONVERT(DATE, FormDate) DESC, RConfigurationID DESC
    );
    DECLARE @ComplianceRate DECIMAL(18,4) =
    (
        SELECT TOP (1) TRY_CONVERT(DECIMAL(18,4), Rate)
        FROM [Infinity-UWVendorBilling].dbo.VenodrRateConfigurationMaster
        WHERE Vendor = N'Compliance'
        ORDER BY TRY_CONVERT(DATE, FormDate) DESC, RConfigurationID DESC
    );
    DECLARE @LoanLogicsRate DECIMAL(18,4) =
    (
        SELECT TOP (1) TRY_CONVERT(DECIMAL(18,4), Rate)
        FROM [Infinity-UWVendorBilling].dbo.VenodrRateConfigurationMaster
        WHERE Vendor IN (N'LoanLogics', N'Loan Logics')
        ORDER BY TRY_CONVERT(DATE, FormDate) DESC, RConfigurationID DESC
    );
    DECLARE @LauraMacRate DECIMAL(18,4) =
    (
        SELECT TOP (1) TRY_CONVERT(DECIMAL(18,4), Rate)
        FROM [Infinity-UWVendorBilling].dbo.VenodrRateConfigurationMaster
        WHERE Vendor = N'LauraMac'
        ORDER BY TRY_CONVERT(DATE, FormDate) DESC, RConfigurationID DESC
    );

    CREATE TABLE #Loans
    (
        LoanRowID    INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        DealNo       NVARCHAR(200) NOT NULL,
        LoanNo       NVARCHAR(200) NOT NULL,
        OrderDate    DATE NULL,
        DispatchDate DATE NULL,
        DealOrdinal  INT NOT NULL
    );

    ;WITH LoanSource AS
    (
        SELECT DISTINCT
            DealNo = LTRIM(RTRIM(ISNULL(W.Temp1, N''))),
            LoanNo = LTRIM(RTRIM(ISNULL(W.Temp3, N''))),
            OrderDate = COALESCE
            (
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp45)), N''), 106),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp45)), N''), 101),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp45)), N''), 103),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp45)), N''))
            ),
            DispatchDate = COALESCE
            (
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp37)), N''), 106),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp37)), N''), 101),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp37)), N''), 103),
                TRY_CONVERT(DATE, NULLIF(LTRIM(RTRIM(W.Temp37)), N''))
            )
        FROM dbo.InfinityBilling_OrderDetail_MonthlyBilling W
        WHERE W.ProjectID = @ProjectID
    ), NumberedLoans AS
    (
        SELECT DealNo, LoanNo, OrderDate, DispatchDate,
               ROW_NUMBER() OVER
               (
                   PARTITION BY DealNo
                   ORDER BY DispatchDate, OrderDate, LoanNo
               ) DealOrdinal
        FROM LoanSource
        WHERE COALESCE(DispatchDate, OrderDate) BETWEEN @FromDate AND @ToDate
          AND (DealNo <> N'' OR LoanNo <> N'')
    )
    INSERT #Loans(DealNo, LoanNo, OrderDate, DispatchDate, DealOrdinal)
    SELECT DealNo, LoanNo, OrderDate, DispatchDate, DealOrdinal
    FROM NumberedLoans;

    CREATE TABLE #VendorFacts
    (
        LoanRowID INT NOT NULL,
        Vendor    NVARCHAR(50) NOT NULL,
        Volume    DECIMAL(18,4) NOT NULL,
        Rate      DECIMAL(18,4) NOT NULL,
        Amount    DECIMAL(18,2) NOT NULL
    );

    /* Scienna provides deal-level counts rather than loan numbers.  Expand one
       unit to each matching loan, capped at the reported LoansReviewed count. */
    INSERT #VendorFacts(LoanRowID, Vendor, Volume, Rate, Amount)
    SELECT L.LoanRowID, N'Scienna', CONVERT(DECIMAL(18,4), 1),
           X.Rate, CONVERT(DECIMAL(18,2), X.Rate)
    FROM #Loans L
    INNER JOIN
    (
        SELECT DealNo = LTRIM(RTRIM(ISNULL(S.Project, N''))),
               LoansReviewed = SUM(ISNULL(TRY_CONVERT(INT, S.LoansReviewed), 0)),
               Rate = COALESCE
               (
                   MAX(TRY_CONVERT(DECIMAL(18,4), S.PerLoanUsageFees)),
                   @SciennaRate,
                   CONVERT(DECIMAL(18,4), 0)
               )
        FROM [Infinity-UWVendorBilling].dbo.Scienna S
        WHERE LTRIM(RTRIM(ISNULL(S.Client, N''))) = @ProjectName
          AND TRY_CONVERT
              (
                  DATE,
                  CONCAT(S.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                      CASE S.Month
                          WHEN N'January' THEN 1 WHEN N'February' THEN 2
                          WHEN N'March' THEN 3 WHEN N'April' THEN 4
                          WHEN N'May' THEN 5 WHEN N'June' THEN 6
                          WHEN N'July' THEN 7 WHEN N'August' THEN 8
                          WHEN N'September' THEN 9 WHEN N'October' THEN 10
                          WHEN N'November' THEN 11 WHEN N'December' THEN 12
                      END), 2), N'01'), 112
              ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                    AND EOMONTH(@ToDate)
        GROUP BY LTRIM(RTRIM(ISNULL(S.Project, N'')))
    ) X ON X.DealNo = L.DealNo AND L.DealOrdinal <= X.LoansReviewed;

    INSERT #VendorFacts(LoanRowID, Vendor, Volume, Rate, Amount)
    SELECT L.LoanRowID, N'Compliance', CONVERT(DECIMAL(18,4), COUNT_BIG(*)),
           ISNULL(@ComplianceRate, 0),
           CONVERT(DECIMAL(18,2), COUNT_BIG(*) * ISNULL(@ComplianceRate, 0))
    FROM #Loans L
    INNER JOIN [Infinity-UWVendorBilling].dbo.ComplianceEase C
      ON LTRIM(RTRIM(ISNULL(C.LoanNo, N''))) = L.LoanNo
     AND (NULLIF(LTRIM(RTRIM(C.DealNumber)), N'') IS NULL
          OR LTRIM(RTRIM(C.DealNumber)) = L.DealNo)
    WHERE C.ProjectId = @ProjectID
      AND TRY_CONVERT(INT, C.CABillable) = 1
      AND TRY_CONVERT
          (
              DATE,
              CONCAT(C.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                  CASE C.Month
                      WHEN N'January' THEN 1 WHEN N'February' THEN 2
                      WHEN N'March' THEN 3 WHEN N'April' THEN 4
                      WHEN N'May' THEN 5 WHEN N'June' THEN 6
                      WHEN N'July' THEN 7 WHEN N'August' THEN 8
                      WHEN N'September' THEN 9 WHEN N'October' THEN 10
                      WHEN N'November' THEN 11 WHEN N'December' THEN 12
                  END), 2), N'01'), 112
          ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                AND EOMONTH(@ToDate)
    GROUP BY L.LoanRowID;

    INSERT #VendorFacts(LoanRowID, Vendor, Volume, Rate, Amount)
    SELECT L.LoanRowID, N'LoanLogics', CONVERT(DECIMAL(18,4), COUNT_BIG(*)),
           ISNULL(@LoanLogicsRate, 0),
           CONVERT(DECIMAL(18,2), COUNT_BIG(*) * ISNULL(@LoanLogicsRate, 0))
    FROM #Loans L
    INNER JOIN [Canopy-UWVendorBilling].dbo.LoanLogics X
      ON LTRIM(RTRIM(ISNULL(X.LoanNumber, N''))) = L.LoanNo
    WHERE LEFT(X.SysRemark, CHARINDEX(N'-', X.SysRemark + N'-') - 1) = @ProjectName
      AND TRY_CONVERT
          (
              DATE,
              CONCAT(X.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                  CASE X.Month
                      WHEN N'January' THEN 1 WHEN N'February' THEN 2
                      WHEN N'March' THEN 3 WHEN N'April' THEN 4
                      WHEN N'May' THEN 5 WHEN N'June' THEN 6
                      WHEN N'July' THEN 7 WHEN N'August' THEN 8
                      WHEN N'September' THEN 9 WHEN N'October' THEN 10
                      WHEN N'November' THEN 11 WHEN N'December' THEN 12
                  END), 2), N'01'), 112
          ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                AND EOMONTH(@ToDate)
    GROUP BY L.LoanRowID;

    INSERT #VendorFacts(LoanRowID, Vendor, Volume, Rate, Amount)
    SELECT L.LoanRowID, N'LauraMac', CONVERT(DECIMAL(18,4), COUNT_BIG(*)),
           ISNULL(@LauraMacRate, 0),
           CONVERT(DECIMAL(18,2), COUNT_BIG(*) * ISNULL(@LauraMacRate, 0))
    FROM #Loans L
    INNER JOIN [Canopy-UWVendorBilling].dbo.LauraMac X
      ON LTRIM(RTRIM(ISNULL(X.LoanNo, N''))) = L.LoanNo
    WHERE LEFT(X.SysRemark, CHARINDEX(N'-', X.SysRemark + N'-') - 1) = @ProjectName
      AND TRY_CONVERT
          (
              DATE,
              CONCAT(X.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                  CASE X.Month
                      WHEN N'January' THEN 1 WHEN N'February' THEN 2
                      WHEN N'March' THEN 3 WHEN N'April' THEN 4
                      WHEN N'May' THEN 5 WHEN N'June' THEN 6
                      WHEN N'July' THEN 7 WHEN N'August' THEN 8
                      WHEN N'September' THEN 9 WHEN N'October' THEN 10
                      WHEN N'November' THEN 11 WHEN N'December' THEN 12
                  END), 2), N'01'), 112
          ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                AND EOMONTH(@ToDate)
    GROUP BY L.LoanRowID;

    INSERT #VendorFacts(LoanRowID, Vendor, Volume, Rate, Amount)
    SELECT L.LoanRowID, I.InvoiceType, CONVERT(DECIMAL(18,4), COUNT_BIG(*)),
           CONVERT(DECIMAL(18,4),
               CASE WHEN COUNT_BIG(*) = 0 THEN 0
                    ELSE SUM(ISNULL(TRY_CONVERT(DECIMAL(18,2), X.InvoiceAmount), 0)) / COUNT_BIG(*) END),
           CONVERT(DECIMAL(18,2), SUM(ISNULL(TRY_CONVERT(DECIMAL(18,2), X.InvoiceAmount), 0)))
    FROM #Loans L
    INNER JOIN [Infinity-UWVendorBilling].dbo.Infinity_Remote_UWBilling1099 X
      ON LTRIM(RTRIM(ISNULL(X.[Loan#], N''))) = L.LoanNo
     AND (NULLIF(LTRIM(RTRIM(X.DealNo)), N'') IS NULL
          OR LTRIM(RTRIM(X.DealNo)) = L.DealNo)
    INNER JOIN [Infinity-UWVendorBilling].dbo.Infinity_InvoiceDetails I
      ON I.InvoiceID = X.InvoiceID
     AND I.InvoiceType IN (N'True Resources', N'Smart Hire')
    WHERE LTRIM(RTRIM(ISNULL(X.ProjectNo, N''))) = @ProjectName
      AND TRY_CONVERT
          (
              DATE,
              CONCAT(I.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                  CASE I.Month
                      WHEN N'January' THEN 1 WHEN N'February' THEN 2
                      WHEN N'March' THEN 3 WHEN N'April' THEN 4
                      WHEN N'May' THEN 5 WHEN N'June' THEN 6
                      WHEN N'July' THEN 7 WHEN N'August' THEN 8
                      WHEN N'September' THEN 9 WHEN N'October' THEN 10
                      WHEN N'November' THEN 11 WHEN N'December' THEN 12
                  END), 2), N'01'), 112
          ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                AND EOMONTH(@ToDate)
    GROUP BY L.LoanRowID, I.InvoiceType;

    CREATE TABLE #Unallocated
    (
        Vendor NVARCHAR(50) NOT NULL,
        Volume DECIMAL(18,4) NOT NULL,
        Rate   DECIMAL(18,4) NOT NULL,
        Amount DECIMAL(18,2) NOT NULL
    );

    /* These invoices contain totals but no loan identifier. */
    INSERT #Unallocated(Vendor, Volume, Rate, Amount)
    SELECT Vendor = CASE REPLACE(LTRIM(RTRIM(I.Delay)), N' ', N'')
                        WHEN N'LynnHott' THEN N'LynnHott'
                        WHEN N'CoreyDaise' THEN N'CoreyDaise'
                        WHEN N'LucyBeltran' THEN N'LucyBeltran'
                        WHEN N'RobinOstrom' THEN N'RobinOstrom'
                    END,
           Volume = CONVERT(DECIMAL(18,4), SUM(ISNULL(TRY_CONVERT(DECIMAL(18,4),
                    REPLACE(I.IsApproved1Remark, N',', N'')), 0))),
           Rate = CONVERT(DECIMAL(18,4),
                    CASE WHEN SUM(ISNULL(TRY_CONVERT(DECIMAL(18,4),
                                   REPLACE(I.IsApproved1Remark, N',', N'')), 0)) = 0 THEN 0
                         ELSE SUM(ISNULL(TRY_CONVERT(DECIMAL(18,2),
                                   REPLACE(REPLACE(I.Balance, N'$', N''), N',', N'')), 0)) /
                              SUM(ISNULL(TRY_CONVERT(DECIMAL(18,4),
                                   REPLACE(I.IsApproved1Remark, N',', N'')), 0)) END),
           Amount = CONVERT(DECIMAL(18,2), SUM(ISNULL(TRY_CONVERT(DECIMAL(18,2),
                    REPLACE(REPLACE(I.Balance, N'$', N''), N',', N'')), 0)))
    FROM [Infinity-UWVendorBilling].dbo.Infinity_InvoiceDetails I
    WHERE I.InvoiceType = N'Remote UW'
      AND I.ProjectId = @ProjectID
      AND REPLACE(LTRIM(RTRIM(I.Delay)), N' ', N'') IN
          (N'LynnHott', N'CoreyDaise', N'LucyBeltran', N'RobinOstrom')
      AND TRY_CONVERT
          (
              DATE,
              CONCAT(I.Year, RIGHT(N'0' + CONVERT(NVARCHAR(2),
                  CASE I.Month
                      WHEN N'January' THEN 1 WHEN N'February' THEN 2
                      WHEN N'March' THEN 3 WHEN N'April' THEN 4
                      WHEN N'May' THEN 5 WHEN N'June' THEN 6
                      WHEN N'July' THEN 7 WHEN N'August' THEN 8
                      WHEN N'September' THEN 9 WHEN N'October' THEN 10
                      WHEN N'November' THEN 11 WHEN N'December' THEN 12
                  END), 2), N'01'), 112
          ) BETWEEN DATEFROMPARTS(YEAR(@FromDate), MONTH(@FromDate), 1)
                AND EOMONTH(@ToDate)
    GROUP BY CASE REPLACE(LTRIM(RTRIM(I.Delay)), N' ', N'')
                 WHEN N'LynnHott' THEN N'LynnHott'
                 WHEN N'CoreyDaise' THEN N'CoreyDaise'
                 WHEN N'LucyBeltran' THEN N'LucyBeltran'
                 WHEN N'RobinOstrom' THEN N'RobinOstrom'
             END;

    ;WITH ResultRows AS
    (
        SELECT SortOrder = 0, L.LoanRowID, L.DealNo, L.LoanNo,
               L.OrderDate, L.DispatchDate, F.Vendor, F.Volume, F.Rate, F.Amount
        FROM #Loans L
        LEFT JOIN #VendorFacts F ON F.LoanRowID = L.LoanRowID

        UNION ALL

        SELECT SortOrder = 1, LoanRowID = 0, DealNo = N'UNALLOCATED',
               LoanNo = N'', OrderDate = CONVERT(DATE, NULL),
               DispatchDate = CONVERT(DATE, NULL), U.Vendor, U.Volume, U.Rate, U.Amount
        FROM #Unallocated U
    )
    SELECT
        R.DealNo AS [Deal #],
        R.LoanNo AS [Loan #],
        R.OrderDate AS [Order Date],
        R.DispatchDate AS [Dispatch Date],

        SUM(CASE WHEN R.Vendor = N'Scienna' THEN R.Volume ELSE 0 END) AS [Scienna Volume],
        MAX(CASE WHEN R.Vendor = N'Scienna' THEN R.Rate ELSE 0 END) AS [Scienna Rate],
        SUM(CASE WHEN R.Vendor = N'Scienna' THEN R.Amount ELSE 0 END) AS [Scienna Amount],

        SUM(CASE WHEN R.Vendor = N'Compliance' THEN R.Volume ELSE 0 END) AS [Compliance Volume],
        MAX(CASE WHEN R.Vendor = N'Compliance' THEN R.Rate ELSE 0 END) AS [Compliance Rate],
        SUM(CASE WHEN R.Vendor = N'Compliance' THEN R.Amount ELSE 0 END) AS [Compliance Amount],

        SUM(CASE WHEN R.Vendor = N'LoanLogics' THEN R.Volume ELSE 0 END) AS [LoanLogics Volume],
        MAX(CASE WHEN R.Vendor = N'LoanLogics' THEN R.Rate ELSE 0 END) AS [LoanLogics Rate],
        SUM(CASE WHEN R.Vendor = N'LoanLogics' THEN R.Amount ELSE 0 END) AS [LoanLogics Amount],

        SUM(CASE WHEN R.Vendor = N'LauraMac' THEN R.Volume ELSE 0 END) AS [LauraMac Volume],
        MAX(CASE WHEN R.Vendor = N'LauraMac' THEN R.Rate ELSE 0 END) AS [LauraMac Rate],
        SUM(CASE WHEN R.Vendor = N'LauraMac' THEN R.Amount ELSE 0 END) AS [LauraMac Amount],

        SUM(CASE WHEN R.Vendor = N'True Resources' THEN R.Volume ELSE 0 END) AS [True Resources Volume],
        MAX(CASE WHEN R.Vendor = N'True Resources' THEN R.Rate ELSE 0 END) AS [True Resources Rate],
        SUM(CASE WHEN R.Vendor = N'True Resources' THEN R.Amount ELSE 0 END) AS [True Resources Amount],

        SUM(CASE WHEN R.Vendor = N'Smart Hire' THEN R.Volume ELSE 0 END) AS [Smart Hire Volume],
        MAX(CASE WHEN R.Vendor = N'Smart Hire' THEN R.Rate ELSE 0 END) AS [Smart Hire Rate],
        SUM(CASE WHEN R.Vendor = N'Smart Hire' THEN R.Amount ELSE 0 END) AS [Smart Hire Amount],

        SUM(CASE WHEN R.Vendor = N'LynnHott' THEN R.Volume ELSE 0 END) AS [LynnHott Volume],
        MAX(CASE WHEN R.Vendor = N'LynnHott' THEN R.Rate ELSE 0 END) AS [LynnHott Rate],
        SUM(CASE WHEN R.Vendor = N'LynnHott' THEN R.Amount ELSE 0 END) AS [LynnHott Amount],

        SUM(CASE WHEN R.Vendor = N'CoreyDaise' THEN R.Volume ELSE 0 END) AS [CoreyDaise Volume],
        MAX(CASE WHEN R.Vendor = N'CoreyDaise' THEN R.Rate ELSE 0 END) AS [CoreyDaise Rate],
        SUM(CASE WHEN R.Vendor = N'CoreyDaise' THEN R.Amount ELSE 0 END) AS [CoreyDaise Amount],

        SUM(CASE WHEN R.Vendor = N'LucyBeltran' THEN R.Volume ELSE 0 END) AS [LucyBeltran Volume],
        MAX(CASE WHEN R.Vendor = N'LucyBeltran' THEN R.Rate ELSE 0 END) AS [LucyBeltran Rate],
        SUM(CASE WHEN R.Vendor = N'LucyBeltran' THEN R.Amount ELSE 0 END) AS [LucyBeltran Amount],

        SUM(CASE WHEN R.Vendor = N'RobinOstrom' THEN R.Volume ELSE 0 END) AS [RobinOstrom Volume],
        MAX(CASE WHEN R.Vendor = N'RobinOstrom' THEN R.Rate ELSE 0 END) AS [RobinOstrom Rate],
        SUM(CASE WHEN R.Vendor = N'RobinOstrom' THEN R.Amount ELSE 0 END) AS [RobinOstrom Amount]
    FROM ResultRows R
    GROUP BY R.SortOrder, R.LoanRowID, R.DealNo, R.LoanNo, R.OrderDate, R.DispatchDate
    ORDER BY R.SortOrder, R.DispatchDate, R.OrderDate, R.DealNo, R.LoanNo;
END;
GO

/* Example:
EXEC dbo.usp_GetAllVendorLoanLevelCosting
    @ProjectID = 70,
    @FromDate = '2026-10-01',
    @ToDate = '2026-10-31';
*/
