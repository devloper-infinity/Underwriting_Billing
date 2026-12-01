using System;
using System.Collections.Generic;
using System.Data;
using System.Linq;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.Services;
using System.Web.UI;
using System.Web.UI.WebControls;
using Vendor_Portal.App_Code.BLL;

namespace Vendor_Portal.BDM
{
    public partial class Dashboard : System.Web.UI.Page
    {
        protected void Page_Load(object sender, EventArgs e)
        {
            if (!UserHasDashboardAccess())
                Response.Redirect("ProjectDetailsMaster.aspx", true);
        }

        private static bool UserHasDashboardAccess()
        {
            int employeeId;
            return Int32.TryParse(HttpContext.Current.User.Identity.Name, out employeeId)
                && (employeeId == 235 || employeeId == 5 || employeeId == 8128 || employeeId == 12);
        }

        [WebMethod]
        public static string GetClientwiseDashboard_ERpData()
        {
            if (!UserHasDashboardAccess())
                return "[]";

            DataTable dt1 = new bllTracking().GetClientwiseDashboard_ERPData();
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
    }
}
