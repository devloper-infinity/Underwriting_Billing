using System;
using System.Collections;
using System.Collections.Generic;
using System.Data;
using System.Data.SqlClient;
using System.IO;
using System.Linq;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.Services;
using System.Web.UI;
using System.Web.UI.WebControls;
using Vendor_Portal.App_Code.BLL;

namespace Vendor_Portal.BDM
{
    public partial class ProjectDetails : System.Web.UI.Page
    {
        public bool CanViewDealAndRateTabs { get; private set; }

        protected void Page_Load(object sender, EventArgs e)
        {
            int employeeId;
            CanViewDealAndRateTabs = Int32.TryParse(HttpContext.Current.User.Identity.Name, out employeeId)
                && (employeeId == 235 || employeeId == 5 || employeeId == 8128 || employeeId == 12);
            try
            {
                HttpContext postedContext = HttpContext.Current;
                HttpPostedFile file = postedContext.Request.Files[0];

                string name = file.FileName;
                byte[] binaryWriteArray = new byte[file.InputStream.Length];
                file.InputStream.Read(binaryWriteArray, 0,
                (int)file.InputStream.Length);

                FileInfo file_Info = new FileInfo(file.FileName);
                string ext = file_Info.Extension;

                string file_Name = Guid.NewGuid().ToString() + "_" + DateTime.Now.Day + DateTime.Now.Month + DateTime.Now.Year + ext;
                if (file.FileName.Contains("ScopeDoc_"))
                {
                    string NewFileName_scope = Server.MapPath("..//TempFiles//" + "ScopeDoc_" + file_Name);
                    Session["SalesScopeTempFile"] = NewFileName_scope;
                    Session["SalesScopeOriginalFile"] = Path.GetFileName(file.FileName).Replace("ScopeDoc_", "");
                    FileStream objfilestream = new FileStream(NewFileName_scope, FileMode.Create, FileAccess.ReadWrite);
                    objfilestream.Write(binaryWriteArray, 0,
                    binaryWriteArray.Length);
                    objfilestream.Close();
                }
                if (file.FileName.Contains("AgreementDoc_"))
                {
                    string NewFileName_agreement = Server.MapPath("..//TempFiles//" + "AgreementDoc_" + file_Name);
                    Session["SalesNDATempFile"] = NewFileName_agreement;
                    Session["SalesNDAOriginalFile"] = Path.GetFileName(file.FileName).Replace("AgreementDoc_", "");
                    FileStream objfilestream = new FileStream(NewFileName_agreement, FileMode.Create, FileAccess.ReadWrite);
                    objfilestream.Write(binaryWriteArray, 0,
                    binaryWriteArray.Length);
                    objfilestream.Close();
                }
                if (file.FileName.Contains("SLADoc_"))
                {
                    string NewFileName_sla = Server.MapPath("..//TempFiles//" + "SLADoc_" + file_Name);
                    Session["SalesMSATempFile"] = NewFileName_sla;
                    Session["SalesMSAOriginalFile"] = Path.GetFileName(file.FileName).Replace("SLADoc_", "");
                    FileStream objfilestream = new FileStream(NewFileName_sla, FileMode.Create, FileAccess.ReadWrite);
                    objfilestream.Write(binaryWriteArray, 0,
                    binaryWriteArray.Length);
                    objfilestream.Close();
                }

            }
            catch { }
        }
        [WebMethod]
        public static string GetProjectInformation(int ProjectID)
        {
            DataTable dt1 = new bllTracking().GetbyProjectApproval_IdReq(ProjectID);
            List<Dictionary<string, object>> rows = new List<Dictionary<string, object>>();
            Dictionary<string, object> row;
            if (dt1 != null)
            {
                foreach (DataRow dr in dt1.Rows)
                {
                    row = new Dictionary<string, object>();
                    foreach (DataColumn col in dt1.Columns)
                    {
                        row.Add(col.ColumnName, dr[col]);
                    }
                    rows.Add(row);
                }
            }
            JavaScriptSerializer ser = new JavaScriptSerializer();
            ser.MaxJsonLength = int.MaxValue;
            return ser.Serialize(rows);
        }

        [WebMethod]
        public static string GetAllSalesBDM()
        {
            DataTable dt1 = new bllTracking().getallMarketingEmployee();
            List<Dictionary<string, object>> rows = new List<Dictionary<string, object>>();
            Dictionary<string, object> row;
            if (dt1 != null)
            {
                foreach (DataRow dr in dt1.Rows)
                {
                    row = new Dictionary<string, object>();
                    foreach (DataColumn col in dt1.Columns)
                    {
                        row.Add(col.ColumnName, dr[col]);
                    }
                    rows.Add(row);
                }
            }
            JavaScriptSerializer ser = new JavaScriptSerializer();
            ser.MaxJsonLength = int.MaxValue;
            return ser.Serialize(rows);
        }

        [WebMethod]
        public static string GetCOnfiguredProcessDeals(int ProjectID)
        {
            DataTable dt1 = new bllTracking().GetUWProcess(ProjectID);
            List<Dictionary<string, object>> rows = new List<Dictionary<string, object>>();
            Dictionary<string, object> row;
            if (dt1 != null)
            {
                foreach (DataRow dr in dt1.Rows)
                {
                    row = new Dictionary<string, object>();
                    foreach (DataColumn col in dt1.Columns)
                    {
                        row.Add(col.ColumnName, dr[col]);
                    }
                    rows.Add(row);
                }
            }
            JavaScriptSerializer ser = new JavaScriptSerializer();
            ser.MaxJsonLength = int.MaxValue;
            return ser.Serialize(rows);
        }

        //[WebMethod]
        //public static int InsertUpdateProject(int ProjectApprovalID, string Project, string Company, string ContactPerson, string Phone, string Email, string WebURL, string Address, string Remark, int ProjectID)
        //{
        //    int returnvalue = 0;
        //    Hashtable htParam = new Hashtable();
        //    htParam["ProjectApproval_Id"] = ProjectApprovalID;
        //    htParam["Company_Id"] = "0";
        //    htParam["ProjectName"] = Project;
        //    htParam["Company_Name"] = Company;
        //    htParam["Contact_Person"] = ContactPerson;
        //    htParam["Phonenumber"] = Phone;
        //    htParam["Email-Id"] = Email;
        //    htParam["Url"] = WebURL;
        //    htParam["Address"] = Address;
        //    htParam["Result"] = Remark;
        //    htParam["UpdatedBY"] = Convert.ToInt32(HttpContext.Current.User.Identity.Name);
        //    htParam["ERPProjectId"] = ProjectID;
        //    returnvalue = new bllTracking().UpdateProjectApprovalRequest(htParam);
        //    return returnvalue;
        //}

        [WebMethod]
        public static int InsertProject(string Project, string Company, string ContactPerson, string Phone, string Email, string WebURL, string Address, string Remark)
        {
            int returnvalue = 0;
            Hashtable htParam = new Hashtable();
            htParam["Company_Id"] = "0";
            htParam["ProjectName"] = Project;
            htParam["Company_Name"] = Company;
            htParam["Contact_Person"] = ContactPerson;
            htParam["Phonenumber"] = Phone;
            htParam["Email-Id"] = Email;
            htParam["Url"] = WebURL;
            htParam["Address"] = Address;
            htParam["Result"] = Remark;
            htParam["ProcessName"] = "";
            htParam["Type"] = true;
            htParam["Dealwise"] = false;
            htParam["AddedBy"] = Convert.ToInt32(HttpContext.Current.User.Identity.Name);
            returnvalue = new bllTracking().InsertProjectApprovalRequest(htParam);
            return returnvalue;

        }
        [WebMethod]
        public static int UpdateProject(int ProjectApprovalID, string Project, string Company, string ContactPerson, string Phone, string Email, string WebURL, string Address, string Remark, int ProjectID)
        {
            int returnvalue = 0;
            Hashtable htParam = new Hashtable();
            htParam["ProjectApproval_Id"] = ProjectApprovalID;
            htParam["Company_Id"] = "0";
            htParam["ProjectName"] = Project;
            htParam["Company_Name"] = Company;
            htParam["Contact_Person"] = ContactPerson;
            htParam["Phonenumber"] = Phone;
            htParam["Email-Id"] = Email;
            htParam["Url"] = WebURL;
            htParam["Address"] = Address;
            htParam["Result"] = Remark;
            htParam["UpdatedBY"] = Convert.ToInt32(HttpContext.Current.User.Identity.Name);
            htParam["ERPProjectId"] = ProjectID;
            returnvalue = new bllTracking().UpdateProjectApprovalRequest(htParam);
            return returnvalue;
        }


        [WebMethod]
        public static int AddNewProcessDeal(string ProcessName, int ProjectID, bool CopyDeal, string FromDealNo)
        {
            int returnvalue = 0;
            Hashtable htParam = new Hashtable();
            htParam.Add("ProcessName", ProcessName);
            htParam.Add("ProjectId", ProjectID);
            htParam.Add("AddedBy", int.Parse(HttpContext.Current.User.Identity.Name.ToString()));
            if (CopyDeal == true)
            {
                htParam.Add("FromDealNo", FromDealNo);
                htParam.Add("ToDealNo", ProcessName);
            }
            returnvalue = new bllTracking().InsertUWProcess(htParam);
            return returnvalue;
        }

        [WebMethod]
        public static string GetSalesInformation(int ProjectID)
        {
            DataTable dt1 = new bllTracking().GetProjectApprovalInformation(ProjectID);
            List<Dictionary<string, object>> rows = new List<Dictionary<string, object>>();
            Dictionary<string, object> row;
            if (dt1 != null)
            {
                foreach (DataRow dr in dt1.Rows)
                {
                    row = new Dictionary<string, object>();
                    foreach (DataColumn col in dt1.Columns)
                    {
                        row.Add(col.ColumnName, dr[col]);
                    }
                    rows.Add(row);
                }
            }
            JavaScriptSerializer ser = new JavaScriptSerializer();
            ser.MaxJsonLength = int.MaxValue;
            return ser.Serialize(rows);
        }

        [WebMethod]
        public static string GetSalesDocumentHistory(int ProjectID, string ProjectName)
        {
            List<Dictionary<string, object>> rows = new List<Dictionary<string, object>>();
            try
            {
                DataTable documents = new bllTracking().GetSalesDocumentHistory(ProjectID);
                if (documents != null)
                {
                    foreach (DataRow document in documents.Rows)
                    {
                        rows.Add(new Dictionary<string, object>
                        {
                            { "DocumentType", document["DocumentType"] },
                            { "OriginalFileName", document["OriginalFileName"] },
                            { "DateAdded", document["DateAdded"] },
                            { "AddedBy", documents.Columns.Contains("AddedBy") ? ResolveUserCode(document["AddedBy"]) : "" },
                            { "DownloadUrl", VirtualPathUtility.ToAbsolute(Convert.ToString(document["FilePath"])) }
                        });
                    }
                }
            }
            catch (SqlException) { }

            AddPhysicalDocumentHistory(rows, ProjectName);

            JavaScriptSerializer serializer = new JavaScriptSerializer();
            serializer.MaxJsonLength = int.MaxValue;
            return serializer.Serialize(rows);
        }

        private static void AddPhysicalDocumentHistory(List<Dictionary<string, object>> rows, string projectName)
        {
            if (String.IsNullOrWhiteSpace(projectName)) return;

            string documentRoot = HttpContext.Current.Server.MapPath("~/ProjectDocuments");
            string projectPath = Path.GetFullPath(Path.Combine(documentRoot, projectName));
            string rootPrefix = Path.GetFullPath(documentRoot).TrimEnd(Path.DirectorySeparatorChar) + Path.DirectorySeparatorChar;
            if (!projectPath.StartsWith(rootPrefix, StringComparison.OrdinalIgnoreCase)) return;

            string[,] documentTypes = { { "Scope", "Scope Document" }, { "NDA", "NDA" }, { "MSA", "MSA" } };
            for (int i = 0; i < documentTypes.GetLength(0); i++)
            {
                string folder = Path.Combine(projectPath, documentTypes[i, 0]);
                if (!Directory.Exists(folder)) continue;

                foreach (FileInfo file in new DirectoryInfo(folder).GetFiles())
                {
                    string relativePath = file.FullName.Substring(documentRoot.TrimEnd(Path.DirectorySeparatorChar).Length)
                        .TrimStart(Path.DirectorySeparatorChar).Replace(Path.DirectorySeparatorChar, '/');
                    string downloadUrl = VirtualPathUtility.ToAbsolute("~/ProjectDocuments/" + relativePath);
                    bool alreadyAdded = rows.Any(row => String.Equals(
                        Convert.ToString(row["DownloadUrl"]), downloadUrl, StringComparison.OrdinalIgnoreCase));
                    if (alreadyAdded) continue;

                    rows.Add(new Dictionary<string, object>
                    {
                        { "DocumentType", documentTypes[i, 1] },
                        { "OriginalFileName", file.Name },
                        { "DateAdded", file.CreationTime },
                        { "AddedBy", "" },
                        { "DownloadUrl", downloadUrl }
                    });
                }
            }
        }

        private static string ResolveUserCode(object addedBy)
        {
            int employeeId;
            if (!Int32.TryParse(Convert.ToString(addedBy), out employeeId))
                return Convert.ToString(addedBy);

            DataTable user = new bllLogin().GetUserInformation(employeeId);
            if (user == null || user.Rows.Count == 0)
                return Convert.ToString(addedBy);

            string[] userCodeColumns = { "UserCode", "User_Code", "Code", "Username", "UserName", "LoginID", "EmployeeCode", "Employee_Code" };
            foreach (string column in userCodeColumns)
            {
                if (!user.Columns.Contains(column)) continue;
                string userCode = Convert.ToString(user.Rows[0][column]).Trim();
                if (userCode.Length > 0) return userCode;
            }

            return Convert.ToString(addedBy);
        }

        [WebMethod(EnableSession = true)]
        public static int AddSalesInformation(int projectApprovalID, string ProjectName, int BDM, string Scope, string ExpectedVolume, string ExpectedStartDate, string isNDA, string NDAStartDate, string NDAENdDate, string NDAClient, string NDAInfinity, string isSLA, string SLAStartDate, string SLAEndDate, string SLAClient, string SLAInfinity, string ProjectStatus, string Duration, string Remark, string RateRevisionDate)
        {
            int returnvalue = 0;
            List<Dictionary<string, string>> uploadedDocuments = new List<Dictionary<string, string>>();
            string NewFileName_scope = Convert.ToString(HttpContext.Current.Session["SalesScopeTempFile"]);
            string NewFileName_agreement = Convert.ToString(HttpContext.Current.Session["SalesNDATempFile"]);
            string NewFileName_sla = Convert.ToString(HttpContext.Current.Session["SalesMSATempFile"]);
            string FolderPath = HttpContext.Current.Server.MapPath(@"~\ProjectDocuments");
            Hashtable htParam = new Hashtable();
            htParam.Add("ProjectApproval_Id", projectApprovalID);
            htParam.Add("ProcessName", "");
            htParam.Add("ProjectName", ProjectName);
            htParam.Add("BDM", BDM);
            htParam.Add("RequestedDate", DateTime.Now.ToString("dd-MMM-yyyy"));
            htParam.Add("ScopeOfProject", Scope);
            bool nda = isNDA == "1" ? true : false;
            if (isNDA == "0")
                htParam.Add("NDASigned", null);
            else if (isNDA == "1")
            {
                htParam.Add("NDASigned", isNDA);
                htParam.Add("DateOfNDAAgreement", NDAStartDate);
                htParam.Add("ExpirationDateofNDAAgreement", NDAENdDate);
                htParam.Add("NDASignedByClient", NDAClient == "1" ? true : false);
                htParam.Add("NDASignedBYInfinity", NDAInfinity == "1" ? true : false);
            }
            else
            {
                htParam.Add("NDASigned", false);
                htParam.Add("NDASignedByClient", null);
                htParam.Add("NDASignedBYInfinity", null);
            }
            if (isSLA == "0")
                htParam.Add("SLASigned", null);
            else if (isSLA == "1")
            {
                htParam.Add("SLASigned", isSLA);
                htParam.Add("DateOfSLAAgreement", SLAStartDate);
                htParam.Add("ExpirationDateofSLAAgreement", SLAEndDate);
                htParam.Add("SLASignedByClient", SLAClient == "1" ? true : false);
                htParam.Add("SLASignedByInfinity", SLAInfinity == "1" ? true : false);
            }
            else
            {
                htParam.Add("SLASigned", false);
                htParam.Add("SLASignedByClient", null);
                htParam.Add("SLASignedByInfinity", null);
            }
            htParam.Add("ProjectStatus", ProjectStatus);
            htParam.Add("ExpectedVolume", ExpectedVolume);
            htParam.Add("ExpectedStartDate", ExpectedStartDate);
            htParam.Add("ProjectDuration", Duration);
            htParam.Add("Remark", Remark);
            htParam.Add("AddedBy", int.Parse(HttpContext.Current.User.Identity.Name.ToString()));
            htParam.Add("ERPProjectId", projectApprovalID);
            htParam.Add("RateRevisionDate", RateRevisionDate);
            string projName = ProjectName;

            if (NewFileName_scope != "")
            {
                if (!Directory.Exists(FolderPath))
                {
                    Directory.CreateDirectory(FolderPath);
                }
                string SubPath = FolderPath + "\\" + projName;
                if (!Directory.Exists(SubPath))
                {
                    Directory.CreateDirectory(SubPath);
                }
                string UniquePath = SubPath + "\\Scope";
                if (!Directory.Exists(UniquePath))
                {
                    Directory.CreateDirectory(UniquePath);
                }
                string FileName = UniquePath + "\\" + NewFileName_scope.Substring(NewFileName_scope.LastIndexOf("\\") + 1);
                File.Copy(NewFileName_scope, FileName);

                htParam.Add("ScopeDocument", FileName);
                uploadedDocuments.Add(new Dictionary<string, string>
                {
                    { "DocumentType", "Scope Document" },
                    { "FilePath", "~/ProjectDocuments/" + projName + "/Scope/" + Path.GetFileName(FileName) },
                    { "OriginalFileName", Convert.ToString(HttpContext.Current.Session["SalesScopeOriginalFile"]) }
                });
            }
            else
                htParam.Add("ScopeDocument", "");


            if (NewFileName_agreement != "")
            {
                if (!Directory.Exists(FolderPath))
                {
                    Directory.CreateDirectory(FolderPath);
                }
                string SubPath = FolderPath + "\\" + projName;
                if (!Directory.Exists(SubPath))
                {
                    Directory.CreateDirectory(SubPath);
                }
                string UniquePath = SubPath + "\\NDA";
                if (!Directory.Exists(UniquePath))
                {
                    Directory.CreateDirectory(UniquePath);
                }
                string FileName = UniquePath + "\\" + NewFileName_agreement.Substring(NewFileName_agreement.LastIndexOf("\\") + 1);
                File.Copy(NewFileName_agreement, FileName);

                htParam.Add("LogoPathNDA", FileName);
                uploadedDocuments.Add(new Dictionary<string, string>
                {
                    { "DocumentType", "NDA" },
                    { "FilePath", "~/ProjectDocuments/" + projName + "/NDA/" + Path.GetFileName(FileName) },
                    { "OriginalFileName", Convert.ToString(HttpContext.Current.Session["SalesNDAOriginalFile"]) }
                });
            }
            else
                htParam.Add("LogoPathNDA", "");

            if (NewFileName_sla != "")
            {
                if (!Directory.Exists(FolderPath))
                {
                    Directory.CreateDirectory(FolderPath);
                }
                string SubPath = FolderPath + "\\" + projName;
                if (!Directory.Exists(SubPath))
                {
                    Directory.CreateDirectory(SubPath);
                }
                string UniquePath = SubPath + "\\MSA";
                if (!Directory.Exists(UniquePath))
                {
                    Directory.CreateDirectory(UniquePath);
                }
                string FileName = UniquePath + "\\" + NewFileName_sla.Substring(NewFileName_sla.LastIndexOf("\\") + 1);
                File.Copy(NewFileName_sla, FileName);

                htParam.Add("LogoPathMSA", FileName);
                uploadedDocuments.Add(new Dictionary<string, string>
                {
                    { "DocumentType", "MSA" },
                    { "FilePath", "~/ProjectDocuments/" + projName + "/MSA/" + Path.GetFileName(FileName) },
                    { "OriginalFileName", Convert.ToString(HttpContext.Current.Session["SalesMSAOriginalFile"]) }
                });
            }
            else
                htParam.Add("LogoPathMSA", "");


            returnvalue = new bllTracking().InsertSalesInformation(htParam);
            if (returnvalue > 0)
            {
                int addedBy = int.Parse(HttpContext.Current.User.Identity.Name);
                bllTracking tracking = new bllTracking();
                try
                {
                    foreach (Dictionary<string, string> document in uploadedDocuments)
                        tracking.InsertSalesDocumentHistory(projectApprovalID, document["DocumentType"], document["FilePath"], document["OriginalFileName"], addedBy);
                }
                catch (SqlException) { }
                HttpContext.Current.Session.Remove("SalesScopeTempFile");
                HttpContext.Current.Session.Remove("SalesScopeOriginalFile");
                HttpContext.Current.Session.Remove("SalesNDATempFile");
                HttpContext.Current.Session.Remove("SalesNDAOriginalFile");
                HttpContext.Current.Session.Remove("SalesMSATempFile");
                HttpContext.Current.Session.Remove("SalesMSAOriginalFile");
            }
            return returnvalue;
        }
    }
}
