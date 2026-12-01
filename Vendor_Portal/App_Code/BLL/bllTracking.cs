using System;
using System.Collections;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Web;
using Vendor_Portal.App_Code.DAL;

namespace Vendor_Portal.App_Code.BLL
{
    public class bllTracking
    {
        DALTracking dalTracking = new DALTracking();
        public bllTracking()
        {
            //
            // TODO: Add constructor logic here
            //
        }
        #region Tracking Sheet


        public DataSet GetAllProjectSendToAccounts(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetAllProjectSendToAccounts(ProjectID, BillingPeriod);
        }
        public DataSet GetTotalProjectAmount(int ProjectID, string BillingPeriod)
        { return dalTracking.GetTotalProjectAmount(ProjectID, BillingPeriod); }

        public DataSet GetTotalProjectAmountForReport(int ProjectID, string BillingPeriod, string ProcessName)
        { return dalTracking.GetTotalProjectAmountForReport(ProjectID, BillingPeriod, ProcessName); }

        public DataTable GetAllProjectByUserRights()
        {
            return dalTracking.GetAllProjectByUserRights();
        }

        public DataTable GetAllProjectSendToAccountsDetails(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetAllProjectSendToAccountsDetails(ProjectID, BillingPeriod);
        }
        public DataTable GetAllProjectSendToAccountsDetailsBasedonDomain(int ProjectID, string BillingPeriod, int DomainId)
        {
            return dalTracking.GetAllProjectSendToAccountsDetailsBasedonDomain(ProjectID, BillingPeriod, DomainId);
        }
        public DataTable GetAllProjectBillingPeriod()
        {
            return dalTracking.GetAllProjectBillingPeriod();
        }
        public int InsertAllProjectSendToAccountsDetails(int ProjectID, string BillingPeriod, int AddedBy)
        {
            return dalTracking.InsertAllProjectSendToAccountsDetails(ProjectID, BillingPeriod, AddedBy);
        }

        //public int UpdateAllProjectSendToAccountsDetails(int ProjectID, string BillingPeriod)
        //{
        //    return dalTracking.InsertAllProjectSendToAccountsDetails(ProjectID, BillingPeriod);
        //}
        public string getActualColumnName(string HeaderName, int ProjectID)
        {
            return dalTracking.getActualColumnName(HeaderName, ProjectID);
        }
        public DataTable GetIsUniqueColumnForHeader(int ProjectID)
        {
            return dalTracking.GetIsUniqueColumnForHeader(ProjectID);
        }
        public int SetIsverifyTrueForBillingOrder(int ProjectID, string TempOrderNumberColumn, string OrderNumber, string OrderDate, string TempOrderDateColumn, string BillingPeriod, int AddedBy, string TempProcessColumn, string ActualProcess)
        {
            return dalTracking.SetIsverifyTrueForBillingOrder(ProjectID, TempOrderNumberColumn, OrderNumber, OrderDate, TempOrderDateColumn, BillingPeriod, AddedBy, TempProcessColumn, ActualProcess);
        }
        public DataTable GetAllProjectApprovedforClient(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetAllProjectApprovedforClient(ProjectID, BillingPeriod);
        }
        public int InsertAllProjectSendToAccountsDetailsBackToProduction(int ProjectID, string BillingPeriod, int AddedBy)
        {
            return dalTracking.InsertAllProjectSendToAccountsDetailsBackToProduction(ProjectID, BillingPeriod, AddedBy);
        }
        public int UpdateSendToclient(Hashtable ht)
        {
            return dalTracking.UpdateSendToclient(ht);
        }

        public int UpdateSendToclient_MonthlyBilling(Hashtable ht)
        {
            return dalTracking.UpdateSendToclient_MonthlyBilling(ht);
        }

        public DataTable GetAllProjectforClientApproved(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetAllProjectforClientApproved(ProjectID, BillingPeriod);
        }

        public DataTable GetInvoiceDetails(int InvoiceID)
        {
            return dalTracking.GetInvoiceDetails(InvoiceID);
        }

        public int UpdateInvoiceDetails(Hashtable ht)
        {
            return dalTracking.UpdateInvoiceDetails(ht);
        }
        public DataTable GetInvoiceRemarkDetails(int InvoiceID)
        {
            return dalTracking.GetInvoiceRemarkDetails(InvoiceID);
        }

        public int Insertbillingparam(Hashtable Htparam)
        {
            return dalTracking.Insertbillingparam(Htparam);
        }
        public DataTable bindGridBillingRates()
        {
            return dalTracking.bindGridBillingRates();
        }

        public int DeleteProjectcost(int Projectvalue)
        {
            return dalTracking.DeleteProjectcost(Projectvalue);
        }
        public DataTable GetbyProject_Cost_IdReq(int Project_Cost_Id)
        {
            return dalTracking.GetbyProject_Cost_IdReq(Project_Cost_Id);
        }

        public int UpdateProjectCost(Hashtable Htparam)
        {
            return dalTracking.UpdateProjectCost(Htparam);
        }
        public int Insertbillingcostdeatils(Hashtable Htparam)
        {
            return dalTracking.Insertbillingcostdeatils(Htparam);
        }
        public DataTable Viewprocostdetails(string ProjectCost_Id)
        {
            return dalTracking.Viewprocostdetails(ProjectCost_Id);
        }

        public DataTable GetProjectId_by_Cost_Id(int Project_Cost_Id)
        {
            return dalTracking.GetProjectId_by_Cost_Id(Project_Cost_Id);
        }
        public DataTable GetProjectName(int Project_Id)
        {
            return dalTracking.GetProjectName(Project_Id);
        }
        public DataTable GetColumndata(string ProjectId)
        {
            return dalTracking.GetColumndata(ProjectId);
        }
        public DataTable GetCostDetails_ById(int Cost_Id)
        {
            return dalTracking.GetCostDetails_ById(Cost_Id);
        }
        public DataTable GetProductTypeByProjectID(string ProjectId)
        {
            return dalTracking.GetProductTypeByProjectID(ProjectId);
        }
        public DataTable GetStatusByProjectID(string ProjectId)
        {
            return dalTracking.GetStatusByProjectID(ProjectId);
        }
        public int Updatebillingcostdetails(Hashtable Htparam)
        {
            return dalTracking.Updatebillingcostdetails(Htparam);
        }
        public int UpdateInvoiceRemark(Hashtable Htparam)
        {
            return dalTracking.UpdateInvoiceRemark(Htparam);
        }

        public DataTable GetClientDetails(int ClientId)
        {
            return dalTracking.GetClientDetails(ClientId);
        }

        public int UpdateClientDetails(Hashtable ht)
        {
            return dalTracking.UpdateClientDetails(ht);
        }

        public int InsertClientDetails(Hashtable ht)
        {
            return dalTracking.InsertClientDetails(ht);
        }
        public DataTable GetAllClientDetails()
        {
            return dalTracking.GetAllClientDetails();
        }
        public DataTable GetAllClientListProjectWise(int InvoiceId)
        {
            return dalTracking.GetAllClientListProjectWise(InvoiceId);
        }
        public int DeleteClientDetails(int ClientID, int userId)
        {
            return dalTracking.DeleteClientDetails(ClientID, userId);
        }
        public DataTable GetProjectClientConfiguration(int ProjectId, int InvoiceId)
        {
            return dalTracking.GetProjectClientConfiguration(ProjectId, InvoiceId);
        }
        public int UpdateInvoicePath(int InvId, string strAttachmentPath)
        {
            return dalTracking.UpdateInvoicePath(InvId, strAttachmentPath);
        }
        public int UpdateInvoiceClient(int InvId, int strClientId)
        {
            return dalTracking.UpdateInvoiceClient(InvId, strClientId);
        }

        public DataTable GetCrystalReport(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetCrystalReport(ProjectID, BillingPeriod);
        }
        public DataTable GetAllOfficialIdsUser()
        {
            return dalTracking.GetAllOfficialIdsUser();
        }
        #region Reviewers
        public DataTable GetAllReviewers()
        {
            return dalTracking.GetAllReviewers();
        }
        public DataTable GetReviewersByID(int ReviewerId)
        {
            return dalTracking.GetReviewersByID(ReviewerId);
        }
        public int InsertReviewerDetails(Hashtable ht)
        {
            return dalTracking.InsertReviewerDetails(ht);
        }

        public int UpdateReviewerDetails(Hashtable ht)
        {
            return dalTracking.UpdateReviewerDetails(ht);
        }
        #endregion

        #region Email COnfiguration
        public DataTable GetAllEmailConfiguration()
        {
            return dalTracking.GetAllEmailConfiguration();
        }
        public DataTable GetEmailConfigurationByID(int ClientId)
        {
            return dalTracking.GetEmailConfigurationByID(ClientId);
        }
        public int InsertEmailConfiguration(Hashtable ht)
        {
            return dalTracking.InsertEmailConfiguration(ht);
        }

        public int UpdateEmailConfiguration(Hashtable ht)
        {
            return dalTracking.UpdateEmailConfiguration(ht);
        }
        #endregion
        public DataTable GetAllClientDetailsProjectWise(int ProjectId)
        {
            return dalTracking.GetAllClientDetailsProjectWise(ProjectId);
        }

        #region Product
        public DataTable GetAllProductProjectWise()
        {
            return dalTracking.GetAllProductProjectWise();
        }
        public DataTable GetAllProductProjectWiseByID(int Product_Id)
        {
            return dalTracking.GetAllProductProjectWiseByID(Product_Id);
        }
        public int InsertProduct(Hashtable ht)
        {
            return dalTracking.InsertProduct(ht);
        }

        public int UpdateProduct(Hashtable ht)
        {
            return dalTracking.UpdateProduct(ht);
        }
        #endregion
        public DataTable EmailDetailsByInvoiceID(int InvoiceID)
        {
            return dalTracking.EmailDetailsByInvoiceID(InvoiceID);
        }
        public DataTable GetBillingDetailsforReport()
        {
            return dalTracking.GetBillingDetailsforReport();
        }
        public DataTable GetBillingDetailsforReportTest(int DomainId, string BillingPeriod)
        {
            return dalTracking.GetBillingDetailsforReportTest(DomainId, BillingPeriod);
        }
        public DataTable GetBillingDetailsforReportPeriodWise(string Month, int Year)
        {
            return dalTracking.GetBillingDetailsforReportPeriodWise(Month, Year);
        }
        #endregion

        public DataTable ViewprocostdetailsHistory(string Project_Id)
        {
            return dalTracking.ViewprocostdetailsHistory(Project_Id);
        }
        public DataTable BindProductTypeprojectWise(string Project_Id)
        {
            return dalTracking.BindProductTypeprojectWise(Project_Id);
        }

        #region FinalStatus
        public DataTable GetAllFinalStatusProjectWise()
        {
            return dalTracking.GetAllFinalStatusProjectWise();
        }
        public DataTable GetAllFinalStatusProjectWiseByID(int Product_Id)
        {
            return dalTracking.GetAllFinalStatusProjectWiseByID(Product_Id);
        }
        public int InsertFinalStatus(Hashtable ht)
        {
            return dalTracking.InsertFinalStatus(ht);
        }

        public int UpdateFinalStatus(Hashtable ht)
        {
            return dalTracking.UpdateFinalStatus(ht);
        }
        public DataTable BindFinalStatusprojectWise(string Project_Id)
        {
            return dalTracking.BindFinalStatusprojectWise(Project_Id);
        }
        public DataTable getalldomains(int EmployeeId)
        {
            return dalTracking.getalldomains(EmployeeId);
        }
        public DataTable GetAllProjectByDomainWise(int DomainId, int EmployeeId)
        {
            return dalTracking.GetAllProjectByDomainWise(DomainId, EmployeeId);
        }
        public DataTable BindProjectApprovalDetails(int Project_Id)
        {
            return dalTracking.BindProjectApprovalDetails(Project_Id);
        }
        public int InsertbillingcostApproval(Hashtable Htparam)
        {
            return dalTracking.InsertbillingcostApproval(Htparam);
        }
        public DataTable BindVerifyProject()
        {
            return dalTracking.BindVerifyProject();
        }
        public DataTable BindProjectForPriceDetails()
        {
            return dalTracking.BindProjectForPriceDetails();
        }
        public DataTable BindVerifyProjectById(int Project_Id)
        {
            return dalTracking.BindVerifyProjectById(Project_Id);
        }
        public DataTable BindVerifyProjectForModifiedRates()
        {
            return dalTracking.BindVerifyProjectForModifiedRates();
        }

        #endregion
        public DataTable getallMarketingEmployee()
        {
            return dalTracking.getallMarketingEmployee();
        }
        public int UpdateProjectApprovalRequest(Hashtable InsertprojectApproval)
        {
            return dalTracking.UpdateProjectApprovalRequest(InsertprojectApproval);
        }
        public int InsertProjectApprovalRequest(Hashtable InsertprojectApproval)
        {
            return dalTracking.InsertProjectApprovalRequest(InsertprojectApproval);
        }
        public DataTable ViewAllProjectApp()
        {
            return dalTracking.ViewAllProjectApp();
        }
        public DataTable GetProjectApprovalInformation(int PIA_Id)
        {
            return dalTracking.GetProjectApprovalInformation(PIA_Id);
        }
        public DataTable GetSalesDocumentHistory(int ProjectApprovalId)
        {
            return dalTracking.GetSalesDocumentHistory(ProjectApprovalId);
        }
        public void InsertSalesDocumentHistory(int ProjectApprovalId, string DocumentType, string FilePath, string OriginalFileName, int AddedBy)
        {
            dalTracking.InsertSalesDocumentHistory(ProjectApprovalId, DocumentType, FilePath, OriginalFileName, AddedBy);
        }
        public DataTable GetbyProjectApproval_IdReq(int ProjectApproval_Id)
        {
            return dalTracking.GetbyProjectApproval_IdReq(ProjectApproval_Id);
        }
        public int InsertSalesInformation(Hashtable InsertprojectApproval)
        {
            return dalTracking.InsertSalesInformation(InsertprojectApproval);
        }
        public int InsertBillParameter(Hashtable htParam)
        {
            return dalTracking.InsertBillParameter(htParam);
        }

        public int InsertBillParameterUW(Hashtable htParam)
        {
            return dalTracking.InsertBillParameterUW(htParam);
        }


        public int UpdateSalesInformation(Hashtable InsertprojectApproval)
        {
            return dalTracking.UpdateSalesInformation(InsertprojectApproval);
        }
        public DataTable GetBiilingValuesDomainwise(int ProjectApproval_Id)
        {
            return dalTracking.GetBiilingValuesDomainwise(ProjectApproval_Id);
        }
        public DataTable ViewAllProjectGroup()
        {
            return dalTracking.ViewAllProjectGroup();
        }
        public DataTable ViewAllGroupProjects(string Groupname)
        {
            return dalTracking.ViewAllGroupProjects(Groupname);
        }
        public DataTable GetBillingDetailsCount(string BillingPeriod)
        {
            return dalTracking.GetBillingDetailsCount(BillingPeriod);
        }
        public int ApproveBillParameter(Hashtable htParam)
        {
            return dalTracking.ApproveBillParameter(htParam);
        }
        public DataSet BindTestOrders(int DomainId, string BillingPeriod)
        {
            return dalTracking.BindTestOrders(DomainId, BillingPeriod);
        }
        public DataTable BindSummaryReport(string GroupName, string BillingPeriod)
        {
            return dalTracking.BindSummaryReport(GroupName, BillingPeriod);
        }

        public int InsertGroupAttachmentPath(string GroupName, string BillingPeriod, string strAttachmentPath)
        {
            return dalTracking.InsertGroupAttachmentPath(GroupName, BillingPeriod, strAttachmentPath);
        }
        public DataTable GetSummaryReportAttachments(string GroupName, string BillingPeriod)
        {
            return dalTracking.GetSummaryReportAttachments(GroupName, BillingPeriod);
        }
        public DataTable GetSummaryReportInvoice(string GroupName, string BillingPeriod)
        {
            return dalTracking.GetSummaryReportInvoice(GroupName, BillingPeriod);
        }

        public DataTable GetClientDetails(string GroupName, string BillingPeriod)
        {
            return dalTracking.GetClientDetails(GroupName, BillingPeriod);
        }
        public DataTable GetUWProcess(int ProjectId)
        {
            return dalTracking.GetUWProcess(ProjectId);
        }
        public DataTable GetAllProjectSendToAccountsDetailsBasedonDomain(int ProjectID, string BillingPeriod, int DomainId, bool Refresh)
        {
            return dalTracking.GetAllProjectSendToAccountsDetailsBasedonDomain(ProjectID, BillingPeriod, DomainId, Refresh);
        }
        public DataSet GetTotalProjectAmount_UW(int ProjectID, string BillingPeriod, string ProcessName, string Slot)
        {
            return dalTracking.GetTotalProjectAmount_UW(ProjectID, BillingPeriod, ProcessName, Slot);
        }
        public int VerifyBDMOrders(int ProjectID, string BillingPeriod, string ProcessName, string Slot)
        {
            return dalTracking.VerifyBDMOrders(ProjectID, BillingPeriod, ProcessName, Slot);
        }
        public int GetBillingPeriodVerifiedStatus(int ProjectID, string BillingPeriod, string Slot)
        {
            return dalTracking.GetBillingPeriodVerifiedStatus(ProjectID, BillingPeriod, Slot);
        }
        public DataTable GetSentToClientList()
        {
            return dalTracking.GetSentToClientList();
        }
        public int CheckSlotPassing(int ProjectId, string BillingPeriod, string ProcessName)
        {
            return dalTracking.CheckSlotPassing(ProjectId, BillingPeriod, ProcessName);
        }
        public int InsertGroupAttachmentPath_PDf(string GroupName, string BillingPeriod, string strAttachmentPath)
        {
            return dalTracking.InsertGroupAttachmentPath_PDf(GroupName, BillingPeriod, strAttachmentPath);
        }
        public DataTable GetDataForInvoiceExcel(int ProjectID, string BillingPeriod, string ProcessName, string Slot)
        {
            return dalTracking.GetDataForInvoiceExcel(ProjectID, BillingPeriod, ProcessName, Slot);
        }
        public DataSet GetDataForInvoiceExcel_DS(int ProjectID, string BillingPeriod, string ProcessName, string Slot)
        {
            return dalTracking.GetDataForInvoiceExcel_DS(ProjectID, BillingPeriod, ProcessName, Slot);
        }
        public DataSet GetMonthlyDataForInvoiceExcel_DS(int ProjectID, string BillingPeriod, string ProcessName, string Slot)
        {
            return dalTracking.GetMonthlyDataForInvoiceExcel_DS(ProjectID, BillingPeriod, ProcessName, Slot);
        }
        public int InsertUWProcess(Hashtable htParam)
        {
            return dalTracking.InsertUWProcess(htParam);
        }
        public DataTable getAllBillingParameters(Hashtable htParam)
        {
            return dalTracking.getAllBillingParameters(htParam);
        }
        public DataTable getProjectDetailsByprocessID(int ProcessID)
        {
            return dalTracking.getProjectDetailsByprocessID(ProcessID);
        }
        public DataTable GetAllDirectBilledInvoices()
        {
            return dalTracking.GetAllDirectBilledInvoices();
        }
        public int InsertDirectBilling(Hashtable htParam)
        {
            return dalTracking.InsertDirectBilling(htParam);
        }
        public DataTable GetAllProjectBilingReport(string FromDate, string ToDate)
        {
            return dalTracking.GetAllProjectBilingReport(FromDate, ToDate);
        }
        public DataTable getDeviationReport(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReport(FromDate, ToDate);
        }
        public DataTable getDeviationReport_Detailed(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReport_Detailed(FromDate, ToDate);
        }
        public DataTable getDeviationReportNonDD(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReportNonDD(FromDate, ToDate);
        }
        public DataTable getDeviationReport_DetailedNonDD(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReport_DetailedNonDD(FromDate, ToDate);
        }

        public DataTable getDeviationReport_Canopy(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReport_Canopy(FromDate, ToDate);
        }

        public DataTable getDeviationReport_DetailedCanopy(string FromDate, string ToDate)
        {
            return dalTracking.getDeviationReport_DetailedCanopy(FromDate, ToDate);
        }

        public DataTable GetBillingDifference(string Month, string Year)
        {
            return dalTracking.GetBillingDifference(Month, Year);
        }
        public DataTable GetAllVendorCosting(string Month, string Year)
        {
            return dalTracking.GetAllVendorCosting(Month, Year);
        }
        public DataSet GetAllVendorCostingComparison(DateTime periodAFrom, DateTime periodATo, DateTime? periodBFrom, DateTime? periodBTo)
        {
            return dalTracking.GetAllVendorCostingComparison(periodAFrom, periodATo, periodBFrom, periodBTo);
        }
        public DataTable GetAllVendorCostingInvoiceDetails(string vendor, string project, string process, DateTime fromDate, DateTime toDate)
        {
            return dalTracking.GetAllVendorCostingInvoiceDetails(vendor, project, process, fromDate, toDate);
        }

        public DataTable GetDailyVolumeReport(string Month, string Year)
        {
            return dalTracking.GetDailyVolumeReport(Month, Year);
        }
        public DataSet GetCostPerRecordReport(string Month, string Year)
        {
            return dalTracking.GetCostPerRecordReport(Month, Year);
        }
        public DataTable GetCostingHeaders()
        {
            return dalTracking.GetCostingHeaders();
        }
        public int InsertCostingHeader(string headerName, string createdBy)
        {
            return dalTracking.InsertCostingHeader(headerName, createdBy);
        }
        public int UpdateCostingHeader(int costingHeaderId, string headerName, string modifiedBy)
        {
            return dalTracking.UpdateCostingHeader(costingHeaderId, headerName, modifiedBy);
        }
        public DataTable GetCostingSubHeaders(int costingHeaderId)
        {
            return dalTracking.GetCostingSubHeaders(costingHeaderId);
        }
        public int InsertCostingSubHeader(int costingHeaderId, string name, string createdBy)
        {
            return dalTracking.InsertCostingSubHeader(costingHeaderId, name, createdBy);
        }
        public int UpdateCostingSubHeader(int id, int costingHeaderId, string name, string modifiedBy)
        {
            return dalTracking.UpdateCostingSubHeader(id, costingHeaderId, name, modifiedBy);
        }
        public DataTable GetCostingEntries()
        {
            return dalTracking.GetCostingEntries();
        }
        public int InsertCosting(int month, int year, int costingHeaderId, int? costingSubHeaderId, string costingScope, string domainName, decimal amount,
            bool appliesToAllProjects, IList<KeyValuePair<int, string>> projects, string createdBy)
        {
            return dalTracking.InsertCosting(month, year, costingHeaderId, costingSubHeaderId, costingScope, domainName, amount, appliesToAllProjects, projects, createdBy);
        }
        public int UpdateCosting(int costingId, int month, int year, int costingHeaderId, int? costingSubHeaderId, string costingScope, string domainName, decimal amount,
            bool appliesToAllProjects, IList<KeyValuePair<int, string>> projects, string modifiedBy)
        {
            return dalTracking.UpdateCosting(costingId, month, year, costingHeaderId, costingSubHeaderId, costingScope, domainName, amount,
                appliesToAllProjects, projects, modifiedBy);
        }
        public DataTable GetCostingReportRows(int month, int year)
        {
            return dalTracking.GetCostingReportRows(month, year);
        }
        public DataTable GetCostingHistory(int costingId)
        {
            return dalTracking.GetCostingHistory(costingId);
        }
        public DataTable GetMergedBillingFor561(string Month, string Year, int ProjectID)
        {
            return dalTracking.GetMergedBillingFor561(Month, Year, ProjectID);
        }
        public DataTable GetMergedBillingFor561_Revised(string BillingPeriod, int ProjectID)
        {
            return dalTracking.GetMergedBillingFor561_Revised(BillingPeriod, ProjectID);
        }
        public DataSet GetLoanBillingDetailsRevised(int ProjectID, string BillingPeriod)
        {
            return dalTracking.GetLoanBillingDetailsRevised(ProjectID, BillingPeriod);
        }
        public DataTable GetDirectBillingAttachment(int TrackingSheetID)
        {
            return dalTracking.GetDirectBillingAttachment(TrackingSheetID);
        }
        public DataTable GetYettobeBilled()
        {
            return dalTracking.GetYettobeBilled();
        }
        public DataTable GetYettobeBilled_Revised()
        {
            return dalTracking.GetYettobeBilled_Revised();
        }
        public DataTable GetYettobeBilled_Revised_New()
        {
            return dalTracking.GetYettobeBilled_Revised_New();
        }

        public DataTable GetInvoicePreview(int ProjectID, string ProcessName, string BillingPeriod, string TotalCost)
        {
            return dalTracking.GetInvoicePreview(ProjectID, ProcessName, BillingPeriod, TotalCost);
        }

        public int InsertGroupAttachmentPath_PDf_Before(string GroupName, string BillingPeriod, string strAttachmentPath, string InvoiceNumber)
        {
            return dalTracking.InsertGroupAttachmentPath_PDf_Before(GroupName, BillingPeriod, strAttachmentPath, InvoiceNumber);
        }

        public DataTable GetAllClientForAddInvoice()
        {
            return dalTracking.GetAllClientForAddInvoice();
        }

        public DataTable getPendingBillingForpayingEntity(string Month, string Year)
        {
            return dalTracking.getPendingBillingForpayingEntity(Month, Year);
        }

        public DataTable GetOtherAmount(string Month, string Year)
        {
            return dalTracking.GetOtherAmount(Month, Year);
        }

        public DataTable GetOtherAmount1(string Month)
        { 
            return dalTracking.GetOtherAmount1(Month);
        }

        public int UpdatePayingEntity(Hashtable htParam)
        {
            return dalTracking.UpdatePayingEntity(htParam);
        }

        public int UpdateOtherBillingAmount(Hashtable htParam)
        {
            return dalTracking.UpdateOtherBillingAmount(htParam);
        }

        public int InsertBillingHeader(Hashtable htParam)
        {
            return dalTracking.InsertBillingHeader(htParam);
        }

        public DataTable GetBillingHeaderValues()
        {
            return dalTracking.GetBillingHeaderValues();
        }

        public DataTable GetAllOtherCosting()
        {
            return dalTracking.GetAllOtherCosting();
        }

        public int InsertRates(Hashtable htParam)
        {
            return dalTracking.InsertRates(htParam);
        }

        public int CheckProcessExistance(string ProcessName)
        {
            return dalTracking.CheckProcessExistance(ProcessName);
        }

        public int InsertConfiguration(string ProjectName, string ToDealNo, string FromDealNo, int AddedBy)
        {
            return dalTracking.InsertConfiguration(ProjectName, ToDealNo, FromDealNo, AddedBy);
        }

        public int InsertUpdateSecuritization561Costing(Hashtable htParam)
        {
            return dalTracking.InsertUpdateSecuritization561Costing(htParam);
        }
        public DataTable GetSecuritization561Costing()
        {
            return dalTracking.GetSecuritization561Costing();
        }

        public int InsertSecuritization561Billing(Hashtable htParam)
        {
            return dalTracking.InsertSecuritization561Billing(htParam);
        }

        public DataTable GetLoanList(string BillingPeriod)
        {
            return dalTracking.GetLoanList(BillingPeriod);
        }
        public string GetPassword(string Username)
        {
            return dalTracking.GetPassword(Username);
        }

        public DataTable GetClientwiseDashboard_ERPData()
        {
            return dalTracking.GetClientwiseDashboard_ERPData();
        }

        public DataTable getAllBillingParameters_RateRevision(Hashtable htParam)
        {
            return dalTracking.getAllBillingParameters_RateRevision(htParam);
        }
        public int UpdateReminerEmailList(int ProjectID, string EmailList)
        {
            return dalTracking.UpdateReminerEmailList(ProjectID, EmailList);
        }
        public int InsertRateRevisionConfiguration(Hashtable htParam)
        {
            return dalTracking.InsertRateRevisionConfiguration(htParam);
        }
        public DataTable GetCleanLoanCosting()
        {
            return dalTracking.GetCleanLoanCosting();
        }
        public int InsertUpdateCleanLoanCosting(int cleanLoanCostingId, int projectId, string dealNo, decimal cleanLoanRate, int employeeId)
        {
            return dalTracking.InsertUpdateCleanLoanCosting(cleanLoanCostingId, projectId, dealNo, cleanLoanRate, employeeId);
        }
        public int DeleteCleanLoanCosting(int cleanLoanCostingId)
        {
            return dalTracking.DeleteCleanLoanCosting(cleanLoanCostingId);
        }
    }
}
