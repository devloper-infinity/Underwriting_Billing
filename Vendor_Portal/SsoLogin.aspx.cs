using System;
using System.Configuration;
using System.Security.Cryptography;
using System.Text;
using System.Web;
using System.Web.Script.Serialization;
using System.Web.Security;

namespace BillingPortalSso {
 public sealed class Claim { public int uid { get; set; } public string role { get; set; } public string aud { get; set; } public long exp { get; set; } public string nonce { get; set; } }
 public partial class SsoLogin : System.Web.UI.Page {
  protected void Page_Load(object sender, EventArgs e) { try { var c=Validate(Request.QueryString["token"]);int[] allowed={8128,235,5,12,9771,209};if(Array.IndexOf(allowed,c.uid)<0)throw new UnauthorizedAccessException();IssueCookie(c);Response.Redirect("~/BDM/Dashboard.aspx",false);Context.ApplicationInstance.CompleteRequest(); } catch(Exception ex) { System.Diagnostics.Trace.TraceError("SSO failed: "+ex);Response.StatusCode=401;Response.Write("Invalid, expired, or unauthorized single sign-on request."); } }
  void IssueCookie(Claim c) { var ticket=new FormsAuthenticationTicket(1,c.uid.ToString(),DateTime.Now,DateTime.Now.AddMinutes(30),false,"Admin",FormsAuthentication.FormsCookiePath); Response.Cookies.Add(new HttpCookie(FormsAuthentication.FormsCookieName,FormsAuthentication.Encrypt(ticket)){HttpOnly=true,Secure=Request.IsSecureConnection,SameSite=SameSiteMode.Lax}); }
  static Claim Validate(string token) { var parts=(token??"").Split('.');if(parts.Length!=2)throw new Exception();var expected=Sign(parts[0]);var actual=Decode(parts[1]);if(expected.Length!=actual.Length||!Fixed(expected,actual))throw new Exception();var c=new JavaScriptSerializer().Deserialize<Claim>(Encoding.UTF8.GetString(Decode(parts[0])));var audience=ConfigurationManager.AppSettings["SsoAudience"];if(c==null||c.uid<=0||c.aud!=audience||c.exp<DateTimeOffset.UtcNow.ToUnixTimeSeconds()||c.exp>DateTimeOffset.UtcNow.AddMinutes(2).ToUnixTimeSeconds())throw new Exception();return c; }
  static byte[] Sign(string body) { using(var h=new HMACSHA256(Encoding.UTF8.GetBytes(ConfigurationManager.AppSettings["SsoSigningKey"])))return h.ComputeHash(Encoding.ASCII.GetBytes(body)); }
  static byte[] Decode(string s) { s=s.Replace('-','+').Replace('_','/');return Convert.FromBase64String(s+new string('=',(4-s.Length%4)%4)); }
  static bool Fixed(byte[] a,byte[] b) { var d=0;for(var i=0;i<a.Length;i++)d|=a[i]^b[i];return d==0; }
 }
}
