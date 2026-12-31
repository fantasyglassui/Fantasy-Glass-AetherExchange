// Windows sender for reviewed reports and optional scheduled public summaries.
// Scheduler reads a user-selected snapshot file only after opt-in.
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Net;
using System.Net.Http;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Windows.Forms;

[assembly: AssemblyTitle("AetherExchange Discord Sender")]
[assembly: AssemblyVersion("7.0.0.0")]

namespace AetherExchange {
    internal static class Delivery {
        private static readonly Regex Address = new Regex(
            @"\Ahttps://discord\.com/api/(?:v10/)?webhooks/([0-9]{15,22})/([A-Za-z0-9_.-]{30,200})\z",
            RegexOptions.CultureInvariant);
        internal static string WebhookID(string url) {
            Match m=Address.Match(url ?? "");
            return m.Success ? m.Groups[1].Value : null;
        }
        internal static string Check(string text, string url) {
            if (text==null || !Regex.IsMatch(text,@"\AAetherExchange \d+\.\d+\.\d+  /  (Bug report|Trade issue|Realm snapshot|Sales recap|Merchant summary|Price summary|Guild summary|Listing summary|Store summary|Auction summary|Supply summary|Weekly summary)  /  ") || !text.Contains("\n"))
                return "Paste a complete report copied from /aex report.";
            if (text.Length>2000) return "The report exceeds 2,000 characters. Shorten it before sending.";
            if (text.IndexOf("webhooks/",StringComparison.OrdinalIgnoreCase)>=0 ||
                text.Contains("://") || text.Contains("@") || text.Contains("<#") ||
                Regex.IsMatch(text,@"[\x00-\x08\x0b\x0c\x0e-\x1f\u202a-\u202e\u2066-\u2069]"))
                return "Remove links, mentions or hidden controls from the report.";
            if (WebhookID(url)==null) return "Paste a Discord text-channel webhook starting with https://discord.com/api/webhooks/.";
            if (text.Contains(url.Substring(url.LastIndexOf('/')+1))) return "Remove the webhook token from the report.";
            return null;
        }
        internal static HttpClientHandler Handler() {
            return new HttpClientHandler {
                AllowAutoRedirect=false, UseCookies=false, UseDefaultCredentials=false
            };
        }
        internal static async Task<string> Send(HttpClient client, string text, string url) {
            string error=Check(text,url);
            if (error!=null) return error;
            var json=new JavaScriptSerializer();
            int line=text.IndexOf('\n');
            string title=text.Substring(0,line).Trim();
            if (title.Length>256) return "Use a short report title.";
            var card=new {title=title, description=text.Substring(line+1), color=title.Contains("Trade issue")?15497823:4817866};
            string body=json.Serialize(new {embeds=new[]{card}, allowed_mentions=new {parse=new string[0]}});
            try {
                using (var request=new HttpRequestMessage(HttpMethod.Post,url+"?wait=true")) {
                    request.Headers.UserAgent.ParseAdd("AetherExchange/7.0.0");
                    request.Content=new StringContent(body,Encoding.UTF8,"application/json");
                    using (var response=await client.SendAsync(request)) {
                        switch ((int)response.StatusCode) {
                            case 200:
                                var result=json.Deserialize<Dictionary<string,object>>(await response.Content.ReadAsStringAsync());
                                object id;
                                if (result!=null && result.TryGetValue("id",out id) &&
                                    Regex.IsMatch(id as string ?? "",@"\A[0-9]{15,22}\z"))
                                    return "Posted to Discord. Message ID " + id;
                                break;
                            case 400: return "Discord rejected the request. Use a standard text channel.";
                            case 401:
                            case 403:
                            case 404: return "Discord rejected the webhook. Check its channel and permissions.";
                            case 429: return "Discord is rate limiting this webhook. Wait before trying again.";
                            default:
                                if ((int)response.StatusCode>=300 && (int)response.StatusCode<400)
                                    return "Redirect refused. Use the exact Discord webhook URL.";
                                break;
                        }
                    }
                }
            } catch (Exception) {
                // Error messages from HTTP libraries can include the private URL.
            }
            return "Delivery uncertain. Check the Discord channel before trying again.";
        }
    }

    internal sealed class Sender : Form {
        internal readonly TextBox report=new TextBox();
        internal readonly TextBox hook=new TextBox();
        private readonly Label status=new Label();
        private readonly Label count=new Label();
        private readonly Button post=new Button();
        private readonly Button clear=new Button();
        private readonly Button schedule=new Button();
        private readonly Color ink=Color.FromArgb(232,239,255);
        private readonly Color gold=Color.FromArgb(255,216,148);
        private readonly Color mint=Color.FromArgb(135,230,218);
        private readonly Color muted=Color.FromArgb(176,193,219);
        private bool busy;
        public Sender() {
            Text="AetherExchange   /   Discord";
            Font=new Font("Segoe UI",10f);
            BackColor=Color.FromArgb(21,24,43);
            ForeColor=ink;
            ClientSize=new Size(720,590);
            FormBorderStyle=FormBorderStyle.FixedSingle;
            MaximizeBox=false;
            StartPosition=FormStartPosition.CenterScreen;
            AutoScaleDimensions=new SizeF(96f,96f);
            AutoScaleMode=AutoScaleMode.Dpi;
            using (var stream=Assembly.GetExecutingAssembly().GetManifestResourceStream("Exchange.png"))
            using (var image=Image.FromStream(stream)) {
                var art=new PictureBox{Image=new Bitmap(image),SizeMode=PictureBoxSizeMode.Zoom};
                Place(art,25,22,50,50);
            }
            LabelAt("AetherExchange",86,14,435,36,gold,18f,true);
            LabelAt("DISCORD REPORTS     /     7.0.0",88,48,425,24,mint,9f,true);
            LabelAt("Copy the selected text from /aex report, then paste it here with Ctrl+V.",26,85,670,28,ink,10.5f,false);
            LabelAt("REPORT PREVIEW",26,124,340,22,mint,9f,true);
            count.TextAlign=ContentAlignment.MiddleRight;
            count.ForeColor=muted;
            Place(count,510,122,184,24);
            report.Multiline=true;
            report.ScrollBars=ScrollBars.Vertical;
            report.AcceptsReturn=true;
            report.MaxLength=32000;
            Input(report,26,152,668,209);
            report.TextChanged+=delegate {
                count.Text=report.TextLength.ToString("N0")+" / 2,000";
                count.ForeColor=report.TextLength>2000 ? gold : muted;
                if (!busy) status.Text="";
            };
            count.Text="0 / 2,000";
            LabelAt("DISCORD WEBHOOK",26,377,180,24,mint,9f,true);
            LabelAt("Use a trusted text channel. The URL stays in memory for this session.",207,377,495,24,muted,9.3f,false);
            hook.UseSystemPasswordChar=true;
            hook.MaxLength=512;
            hook.TextChanged+=delegate { if (!busy) status.Text=""; };
            Input(hook,26,407,668,36);
            LabelAt("Check the destination. Send trade issues only to private moderator channels.",26,452,668,27,ink,10f,false);
            status.TextAlign=ContentAlignment.MiddleLeft;
            status.ForeColor=gold;
            Place(status,26,479,668,40);
            ActionButton(clear,"Clear both fields",26,530,184,false);
            ActionButton(post,"Post to Discord",497,530,197,true);
            clear.Click+=delegate { report.Clear(); hook.Clear(); status.Text=""; report.Focus(); };
            ActionButton(schedule,"Schedule",249,530,183,false);
            schedule.Click+=delegate {
                string url=hook.Text.Trim();
                if (Delivery.WebhookID(url)==null) { status.Text="Enter a Discord text-channel webhook first."; return; }
                using(var form=new Scheduler(url)) form.ShowDialog(this);
            };
            post.Click+=PostClick;
            FormClosing+=delegate(object sender, FormClosingEventArgs args) {
                if (busy && args.CloseReason==CloseReason.UserClosing) args.Cancel=true;
            };
        }
        private void Place(Control c,int x,int y,int w,int h) {
            c.SetBounds(x,y,w,h);
            Controls.Add(c);
        }
        private void LabelAt(string text,int x,int y,int w,int h,Color color,float size,bool bold) {
            var l=new Label{Text=text,ForeColor=color,TextAlign=ContentAlignment.MiddleLeft,UseMnemonic=false,
                Font=new Font("Segoe UI",size,bold?FontStyle.Bold:FontStyle.Regular)};
            Place(l,x,y,w,h);
        }
        private void Input(TextBox field,int x,int y,int w,int h) {
            var frame=new Panel{BackColor=Color.FromArgb(64,87,119)};
            Place(frame,x,y,w,h);
            var fill=new Panel{BackColor=Color.FromArgb(13,18,32)};
            fill.SetBounds(1,1,w-2,h-2);
            frame.Controls.Add(fill);
            field.BorderStyle=BorderStyle.None;
            field.BackColor=fill.BackColor;
            field.ForeColor=ink;
            field.SetBounds(10,7,w-22,h-16);
            fill.Controls.Add(field);
            field.Enter+=delegate {frame.BackColor=mint;};
            field.Leave+=delegate {frame.BackColor=Color.FromArgb(64,87,119);};
        }
        private void ActionButton(Button b,string caption,int x,int y,int w,bool primary) {
            b.Text=caption;
            b.FlatStyle=FlatStyle.Flat;
            b.FlatAppearance.BorderSize=1;
            b.FlatAppearance.BorderColor=primary?gold:Color.FromArgb(90,116,149);
            b.BackColor=primary?gold:Color.FromArgb(33,45,69);
            b.ForeColor=primary?BackColor:ink;
            b.Font=new Font("Segoe UI",10f,FontStyle.Bold);
            Place(b,x,y,w,37);
        }
        private async void PostClick(object sender,EventArgs args) {
            if (busy) return;
            string text=report.Text.Replace("\r\n","\n").Trim(), url=hook.Text.Trim();
            string issue=Delivery.Check(text,url);
            if (issue!=null) { status.Text=issue; return; }
            string question="Post this report to the Discord channel for webhook "+Delivery.WebhookID(url)+"?\n\n"+
                "Anyone with channel access may read it. Verify your destination and personal details first.";
            if (MessageBox.Show(this,question,"Confirm Discord post",MessageBoxButtons.YesNo,
                    MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.Yes) return;
            busy=true;
            schedule.Enabled=post.Enabled=clear.Enabled=hook.Enabled=report.Enabled=false;
            status.Text="Waiting for Discord...";
            try {
                using (var client=new HttpClient(Delivery.Handler())) {
                    client.Timeout=TimeSpan.FromSeconds(15);
                    client.MaxResponseContentBufferSize=262144;
                    string result=await Delivery.Send(client,text,url);
                    status.Text=result;
                    if (result.StartsWith("Posted to Discord.",StringComparison.Ordinal)) report.Clear();
                }
            } catch (Exception) { status.Text="Delivery uncertain. Check the Discord channel before trying again."; }
            finally {
                busy=false;
                schedule.Enabled=post.Enabled=clear.Enabled=hook.Enabled=report.Enabled=true;
            }
        }
        [STAThread]
        private static void Main() {
            ServicePointManager.SecurityProtocol=SecurityProtocolType.Tls12;
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new Sender());
        }
    }
}
