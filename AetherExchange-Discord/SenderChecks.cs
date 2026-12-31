using System;
using System.Drawing;
using System.Net;
using System.Net.Http;
using System.Threading;
using System.Threading.Tasks;
using System.Web.Script.Serialization;
using System.Collections.Generic;
using System.Windows.Forms;
using AetherExchange;
internal sealed class Sink : HttpMessageHandler {
    internal int calls;
    internal int code=200;
    internal string sent,path;
    internal string data="{\"id\":\"123456789012345678\"}";
    protected override async Task<HttpResponseMessage> SendAsync(HttpRequestMessage request,CancellationToken token) {
        calls++;
        if (code==0) throw new HttpRequestException("Should not appear "+request.RequestUri);
        if (request.Method!=HttpMethod.Post || request.Content.Headers.ContentType.MediaType!="application/json") throw new Exception("type");
        path=request.RequestUri.AbsoluteUri;
        sent=await request.Content.ReadAsStringAsync();
        return new HttpResponseMessage((HttpStatusCode)code) {Content=new StringContent(data)};
    }
}
internal static class Checks {
    private static void Ensure(bool ok) { if(!ok) throw new Exception("Offline check failed"); }
    private static void Prepare(Control parent) {
        Ensure(parent.Handle!=IntPtr.Zero);
        foreach(Control child in parent.Controls) Prepare(child);
    }
    [STAThread]
    public static void Main() {
        string url="https://discord.com/api/webhooks/123456789012345678/ABCDEFGHIJKLMNOPQRSTUVWXYZ1234567890";
        string text="AetherExchange 7.0.0  /  Realm snapshot  /  2026-12-31 10:55 local time\nTop 2 of 2 items seen from other players, by demand\nUnits ready / wanted  -  lowest fee-only ask per unit\nExample ore   40 / 20   -   5s\nFlask   2 / 0   -   2g 50s\nNote  A \"quoted\" line and a \\ slash \u00e9.";
        using(var h=Delivery.Handler()) Ensure(!h.AllowAutoRedirect && !h.UseDefaultCredentials && !h.UseCookies);
        using(var sink=new Sink())
        using(var client=new HttpClient(sink)) {
            Func<string,string,string> run=(message,address)=>Delivery.Send(client,message,address).GetAwaiter().GetResult();
            foreach (string invalid in new[]{url.Replace("https:","http:"),url+"?wait=false",url+"#fragment",url.Replace("discord.com","discord.com.example.org"),url.Replace("discord.com","discord.com@other.invalid"),url.Replace("discord.com","127.0.0.1"),"",url+"/messages",url+"\n"}){
                Ensure(Delivery.WebhookID(invalid)==null);
                Ensure(!run(text,invalid).StartsWith("Posted"));
            }
            foreach (string invalid in new[]{"",text+" @here",text+" <#555>",text+" https://example.org",text+" "+url,text+new string('a',2001),text+" \u202e","Unrelated clipboard text",text+url.Substring(url.LastIndexOf('/')+1)})
                Ensure(!run(invalid,url).StartsWith("Posted"));
            Ensure(sink.calls==0);
            Console.WriteLine("PASS  Invalid hosts, redirects, malformed URLs, secrets, mentions, unrelated content and excessive length blocked.");
            Ensure(run(text,url)=="Posted to Discord. Message ID 123456789012345678" && sink.calls==1);
            var payload=new JavaScriptSerializer().Deserialize<Dictionary<string,object>>(sink.sent);
            var embed=(Dictionary<string,object>)((System.Collections.ArrayList)payload["embeds"])[0];
            Ensure(payload.Count==2 && (string)embed["title"]+"\n"+(string)embed["description"]==text && !sink.sent.Contains("webhooks/"));
            Ensure(sink.path==url+"?wait=true" && sink.sent.Contains("\"parse\":[]") && embed.ContainsKey("color"));
            Console.WriteLine("PASS  One JSON POST, exact Unicode report, mentions disabled, confirmation requested, returned message ID checked.");
            foreach(int code in new[]{204,301,400,401,403,404,429,500,0,200}) {
                sink.code=code; sink.data="{}"; int n=sink.calls;
                string reply=run(text,url);
                Ensure(!reply.StartsWith("Posted") && !reply.Contains("ABCDEFGHIJKLMNOPQRSTUVWXYZ") && sink.calls==n+1);
            }
            Console.WriteLine("PASS  Unconfirmed, redirected, rejected, rate limited, interrupted and server-error responses never retry or leak the URL.");
        }
        string rawDigest=System.IO.File.ReadAllText(System.IO.Path.Combine(AppDomain.CurrentDomain.BaseDirectory,"digest.txt")).Trim();
        string saved="AetherExchangeDB = { [\"notes\"] = \"private\" }\nAetherExchangeDigest = \""+rawDigest+"\"\n";
        long stamp=long.Parse(rawDigest.Split(':')[1]);
        Digest d=Digest.Parse(saved,stamp);
        Ensure(d!=null && d.Content.Contains("Realm snapshot") && !d.Content.Contains("private"));
        Ensure(Digest.Parse(saved,stamp-120)==null && Digest.Parse(saved,stamp+7201)==null);
        Ensure(Digest.Parse(saved+saved,stamp)==null && Digest.Parse(saved.Replace("AEX7","WILD"),stamp)==null);
        Ensure(Digest.Parse(saved.Replace("5265616C6D","4275672020"),stamp)==null);
        Ensure(Delivery.Check(d.Content,url)==null);
        Console.WriteLine("PASS  Parsed an actual Lua 7.0 public export. Wrong type, stale, future and duplicate records rejected.");
        foreach(var key in new[]{"Merchant","Guild","Price","Listing","Store","Auction","Supply","Weekly"}) {
            var raw=System.IO.File.ReadAllText(System.IO.Path.Combine(AppDomain.CurrentDomain.BaseDirectory,key+".txt")).Trim();
            long ts=long.Parse(raw.Split(':')[1]);
            string selected=saved+"AetherExchange"+key+"Digest = \""+raw+"\"\n";
            var report=Digest.Parse(selected,ts,key);
            Ensure(report!=null && report.Content.Contains(key+" summary") && Delivery.Check(report.Content,url)==null);
            Ensure(Digest.Parse(selected.Replace(raw,rawDigest),ts,key)==null);
            Ensure(Digest.Parse(selected,ts+7201,key)==null && Digest.Parse(selected,ts,"Trade")==null);
        }
        Console.WriteLine("PASS  All eight specialist categories isolated, stale or wrong-category reports rejected.");
        var plan=new PostingPlan();
        Ensure(!plan.Take(stamp,d));
        plan.Start(stamp,15);
        Ensure(!plan.Take(stamp+899,d) && plan.Take(stamp+900,d) && !plan.Take(stamp+1800,d));
        d.Stamp=stamp+1800;
        Ensure(plan.Take(stamp+1801,d));
        plan.Active=false; d.Stamp=stamp+3600;
        Ensure(!plan.Take(stamp+3600,d));
        using(var sink=new Sink())
        using(var client=new HttpClient(sink)) {
            string status=Delivery.Send(client,d.Content,url).GetAwaiter().GetResult();
            Ensure(status.StartsWith("Posted") && sink.calls==1 && !sink.sent.Contains("private"));
        }
        Console.WriteLine("PASS  Opt-in, recurring interval, duplicate suppression, shutdown and one simulated public-only POST.");
        if(Environment.GetEnvironmentVariable("AEX_CHECK_FORM")=="1"){
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            using(var form=new Scheduler(url)){
                Prepare(form);
                using(var bmp=new Bitmap(form.Width,form.Height))
                using(var ms=new System.IO.MemoryStream()){
                    form.DrawToBitmap(bmp,new Rectangle(0,0,form.Width,form.Height));
                    bmp.Save(ms,System.Drawing.Imaging.ImageFormat.Png);
                    Console.WriteLine("SCHED "+Convert.ToBase64String(ms.ToArray()));
                }
            }
            using (var f=new Sender()) {
                Ensure(f.hook.UseSystemPasswordChar && f.hook.Text=="" && f.report.Text=="");
                f.report.Text=text.Replace("\n","\r\n");
                Prepare(f);
                using (var bmp=new Bitmap(f.Width,f.Height)) {
                    f.DrawToBitmap(bmp,new Rectangle(0,0,f.Width,f.Height));
                    using(var ms=new System.IO.MemoryStream()){
                        bmp.Save(ms,System.Drawing.Imaging.ImageFormat.Png);
                        Console.WriteLine("PNG "+Convert.ToBase64String(ms.ToArray()));
                    }
                }
            }
            Console.WriteLine("PASS  Offline rendering and initial empty fields with masked webhook.");
        }
    }
}
