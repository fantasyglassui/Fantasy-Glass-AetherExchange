using System;
using System.Drawing;
using System.IO;
using System.Net.Http;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows.Forms;

namespace AetherExchange {
    internal sealed class Digest {
        internal string Content;
        internal long Stamp;
        internal static long Now() { return (DateTime.UtcNow.Ticks - 621355968000000000L)/10000000L; }
        // Parse one literal field. The selected saved-variable file is never executed or uploaded.
        internal static Digest Parse(string file, long now,string category="Realm") {
            if(category!="Realm" && category!="Merchant" && category!="Guild" && category!="Price" && category!="Listing" && category!="Store" && category!="Auction" && category!="Supply" && category!="Weekly") return null;
            string suffix=category=="Realm"?"":category;
            var m=Regex.Matches(file,@"(?m)^AetherExchange"+suffix+@"Digest[ \t]*=[ \t]*""AEX7:([0-9]{10}):([A-F0-9]{2,3200})""[ \t]*\r?$");
            if (m.Count!=1) return null;
            long timestamp=long.Parse(m[0].Groups[1].Value);
            if (timestamp>now+60 || now-timestamp>7200) return null;
            string hex=m[0].Groups[2].Value;
            if (hex.Length%2!=0) return null;
            byte[] raw=new byte[hex.Length/2];
            for(int i=0;i<raw.Length;i++) raw[i]=Convert.ToByte(hex.Substring(i*2,2),16);
            string text;
            try { text=new UTF8Encoding(false,true).GetString(raw); }
            catch(DecoderFallbackException) {return null;}
            string[] lines=text.Split('\n');
            if(category!="Realm") {
                if(lines.Length<4 || lines.Length>(category=="Supply"?9:7) ||
                   !Regex.IsMatch(lines[0],@"\AAetherExchange 7\.0\.0  /  "+category+@" summary  /  \d{4}-\d\d-\d\d \d\d:\d\d local time\z")) return null;
                const string money=@"\d+[gsc]( \d+[sc]){0,2}\z";
                const string item=@"\AItem [\d:-]{1,220} x\d{1,5}";
                if(category=="Store") {
                    if(lines.Length!=5 || lines[1]!="Realm storefront" || !Regex.IsMatch(lines[2],@"\AShop  [^\p{C}|@<>~^{}\\]{1,32}\z")
                        || lines[2].Contains("://") || !Regex.IsMatch(lines[3],@"\AMerchant  [\p{L} '0-9-]{2,96}\z") ||
                        !Regex.IsMatch(lines[4],@"\AStock lots  \d{1,2}\z")) return null;
                } else if(category=="Auction") {
                    long closes;
                    if(lines.Length!=5 || lines[1]!="Realm reverse auction" || !Regex.IsMatch(lines[2],item+@"\z") ||
                        !Regex.IsMatch(lines[3],@"\ABudget  "+money) || !Regex.IsMatch(lines[4],@"\AEnds  \d{10}\z") ||
                        !long.TryParse(lines[4].Substring(6),out closes) || closes<=now || closes>timestamp+600) return null;
                } else if(category=="Supply" || category=="Weekly" || category=="Listing") {
                    if(category=="Supply" && (lines[1]!="Guild preparation" || lines[2]!="Recorded units / target") ||
                       category=="Weekly" && (lines[1]!="Weekly Realm gazette" || lines[2]!="Public asks / requested units") ||
                       category=="Listing" && (lines[1]!="My Realm lots" || lines[2]!="Recheck availability in game")) return null;
                    for(int i=3;i<lines.Length;i++)
                        if(!Regex.IsMatch(lines[i],category=="Listing"?item+@"  /  \d+[gsc]( \d+[sc]){0,2}  /  Materials \d{1,2}\z":
                            @"\AItem [\d:-]{1,220}  /  \d{1,10} / \d{1,10}\z")) return null;
                } else if(category=="Guild") {
                    if(!Regex.IsMatch(lines[1],@"\AGuild project #\d{1,12}\z")) return null;
                    for(int i=2;i<lines.Length;i++)
                        if(!Regex.IsMatch(lines[i],item+@"  /  (Open|Reserved|On hold|Delivered|Needs review|Closed)\z")) return null;
                } else if(category=="Merchant") {
                    if(lines.Length!=4 || lines[1]!="Seven UTC days of recorded sale fees" || !Regex.IsMatch(lines[2],@"\AFees  "+money)
                       || !Regex.IsMatch(lines[3],@"\ARecent sale receipts  \d{1,3}\z")) return null;
                } else if(lines.Length!=4 || lines[1]!="Public Realm price alert" ||
                    !Regex.IsMatch(lines[2],item+@"\z") || !Regex.IsMatch(lines[3],@"\AObserved lot cost  "+money)) return null;
                return new Digest{Content=text,Stamp=timestamp};
            }
            if(lines.Length<4 || lines.Length>7 ||
                !Regex.IsMatch(lines[0],@"\AAetherExchange 7\.0\.0  /  Realm snapshot  /  \d{4}-\d\d-\d\d \d\d:\d\d local time\z") ||
                !Regex.IsMatch(lines[1],@"\ATop "+(lines.Length-3)+@" of [1-9]\d{0,3} items seen from other players, by demand\z") ||
                lines[2]!="Units ready / wanted  -  lowest fee-only ask per unit") return null;
            for(int i=3;i<lines.Length;i++) {
                if(!Regex.IsMatch(lines[i],@"\A[^<>@\|\r\n]{1,38}   \d{1,10} / \d{1,10}   -   (No fee-only ask|\d+[gsc]( \d+[sc]){0,2})\z")) return null;
            }
            return new Digest{Content=text,Stamp=timestamp};
        }
        internal static Digest Read(string path,string category) {
            if (String.IsNullOrWhiteSpace(path) || !String.Equals(Path.GetFileName(path),"AetherExchange.lua",StringComparison.OrdinalIgnoreCase)) return null;
            try {
                using(var f=new FileStream(path,FileMode.Open,FileAccess.Read,FileShare.ReadWrite|FileShare.Delete)) {
                    if (f.Length>8388608L) return null;
                    using(var reader=new StreamReader(f,Encoding.UTF8,true)) return Parse(reader.ReadToEnd(),Now(),category);
                }
            } catch(IOException) {return null;} catch(UnauthorizedAccessException) {return null;}
        }
    }
    internal sealed class PostingPlan {
        internal long Next,Last;
        internal int Seconds;
        internal bool Active;
        internal void Start(long now,int minutes) {
            if (minutes<1 || minutes>10080) throw new ArgumentOutOfRangeException("minutes");
            Seconds=minutes*60; Next=now+Seconds; Active=true;
        }
        internal bool Take(long now,Digest item) {
            if (!Active || now<Next) return false;
            if (item==null || item.Stamp<=Last || item.Stamp>now+60 || now-item.Stamp>7200) return false;
            Last=item.Stamp; Next=now+Seconds;
            return true;
        }
    }
    internal sealed class Scheduler : Form {
        private readonly string url;
        private readonly TextBox view=new TextBox();
        private readonly Button interval=new Button();
        private int index=7, kind=0;
        private readonly string[] names={"Realm","Merchant","Guild","Price","Listing","Store","Auction","Supply","Weekly"};
        private readonly string[] periods={"15 min","30 min","1 hour","2 hours","4 hours","8 hours","12 hours","Daily","Weekly","1 min","3 min","5 min"};
        private readonly Label info=new Label();
        private readonly Button browse=new Button(),toggle=new Button();
        private readonly Timer timer=new Timer();
        private readonly PostingPlan plan=new PostingPlan();
        private readonly int[] minutes={15,30,60,120,240,480,720,1440,10080,1,3,5};
        private readonly Button topic=new Button();
        private string path;
        private bool busy;
        private readonly Color gold=Color.FromArgb(255,216,148);
        internal Scheduler(string destination) {
            url=destination;
            Text="AetherExchange   /   Schedule";
            ClientSize=new Size(694,544);
            FormBorderStyle=FormBorderStyle.FixedDialog; MaximizeBox=false;
            Font=new Font("Segoe UI",10f);
            StartPosition=FormStartPosition.CenterParent;
            BackColor=Color.FromArgb(21,24,43); ForeColor=Color.FromArgb(232,239,255);
            AutoScaleDimensions=new SizeF(96f,96f); AutoScaleMode=AutoScaleMode.Dpi;
            Label heading=new Label{Text="Scheduled Discord reports",Font=new Font("Segoe UI",16f,FontStyle.Bold),ForeColor=gold};
            Place(heading,22,15,630,37);
            Place(new Label{Text="Use /aex tools to enable Discord export, then reload or log out. Choose your character's AetherExchange.lua file under SavedVariables."},24,61,645,52);
            SetButton(browse,"Select file",24,117,164);
            browse.Click+=Choose;
            SetButton(interval,"Interval / Daily",201,117,205);
            SetButton(topic,"Report / Realm",419,117,247);
            interval.Click+=delegate {
                index=(index+1)%(kind==6?minutes.Length:9);
                interval.Text="Interval / "+periods[index];
            };
            topic.Click+=delegate {
                kind=(kind+1)%names.Length;
                index=new int[]{7,8,1,0,0,3,9,1,8}[kind];
                topic.Text="Report / "+names[kind];
                interval.Text="Interval / "+periods[index];
                plan.Last=0; RefreshPreview();
            };
            view.Multiline=true; view.ReadOnly=true; view.ScrollBars=ScrollBars.Vertical;
            view.BackColor=Color.FromArgb(13,18,32); view.ForeColor=ForeColor;
            Place(view,24,171,644,178);
            info.ForeColor=gold;
            info.Text="Click Interval or Report to cycle options. Choose a file to preview before confirming.";
            Place(info,24,363,644,54);
            Place(new Label{Text="Leave this window open. Each interval posts at most one newly saved snapshot under two hours old. Closing the window stops the schedule."},24,413,648,60);
            SetButton(toggle,"Start schedule",441,484,227);
            toggle.Click+=Toggle;
            timer.Interval=30000; timer.Tick+=Tick;
            FormClosing+=delegate(object s,FormClosingEventArgs args) {
                if (busy && args.CloseReason==CloseReason.UserClosing) { args.Cancel=true; return; }
                plan.Active=false; timer.Stop();
            };
            FormClosed+=delegate {timer.Dispose();};
        }
        private void Place(Control c,int x,int y,int w,int h) { c.SetBounds(x,y,w,h); Controls.Add(c); }
        private void SetButton(Button b,string text,int x,int y,int w) {
            b.Text=text; b.FlatStyle=FlatStyle.Flat; b.ForeColor=gold; Place(b,x,y,w,37);
        }
        private void Choose(object sender,EventArgs args) {
            using(var dlg=new OpenFileDialog{Filter="AetherExchange saved data|AetherExchange.lua",Title="Choose the character's saved variables",RestoreDirectory=true}) {
                if (dlg.ShowDialog(this)!=DialogResult.OK) return;
                path=dlg.FileName; plan.Last=0;
            }
            RefreshPreview();
        }
        private void RefreshPreview() {
            var item=Digest.Read(path,names[kind]);
            view.Text=item==null?"":item.Content.Replace("\n","\r\n");
            info.Text=item==null?"No recent report. Check the selected category, character and export setting.":"Review the data above. Use a private channel for guild, merchant and price reports.";
        }
        private void Stop() {
            plan.Active=false; timer.Stop(); topic.Enabled=browse.Enabled=interval.Enabled=true;
            toggle.Text="Start schedule";
        }
        private void Toggle(object sender,EventArgs e) {
            if(plan.Active) { Stop(); info.Text="Schedule stopped."; return; }
            var item=Digest.Read(path,names[kind]);
            if(item==null || Delivery.Check(item.Content,url)!=null) { info.Text="Select a fresh, valid snapshot first."; return; }
            if(view.Text.Replace("\r\n","\n")!=item.Content) {
                view.Text=item.Content.Replace("\n","\r\n"); info.Text="Snapshot changed. Review the new preview before starting."; return;
            }
            int n=minutes[index];
            if(kind==6 && n>5) { info.Text="Choose 1, 3 or 5 minutes for short auctions."; return; }
            if(MessageBox.Show(this,"Allow "+names[kind]+" reports ("+periods[index]+") to Discord webhook "+Delivery.WebhookID(url)+
                " while this window is open? Future eligible snapshots will post without further prompts.",
                "Confirm recurring posts",MessageBoxButtons.YesNo,MessageBoxIcon.Question,MessageBoxDefaultButton.Button2)!=DialogResult.Yes) return;
            plan.Start(Digest.Now(),n); topic.Enabled=browse.Enabled=interval.Enabled=false; toggle.Text="Stop schedule";
            info.Text="Scheduled. First check at "+DateTime.Now.AddMinutes(n).ToShortTimeString()+".";
            timer.Start();
        }
        private async void Tick(object sender,EventArgs e) {
            long now=Digest.Now();
            if(busy || !plan.Active || now<plan.Next) return;
            var item=Digest.Read(path,names[kind]);
            if(!plan.Take(now,item)) {info.Text="Waiting for a new snapshot. Reload or log out to save one."; return;}
            busy=true; toggle.Enabled=false;
            view.Text=item.Content.Replace("\n","\r\n");
            info.Text="Waiting for Discord...";
            try {
                using(var client=new HttpClient(Delivery.Handler())) {
                    client.Timeout=TimeSpan.FromSeconds(15); client.MaxResponseContentBufferSize=262144;
                    string result=await Delivery.Send(client,item.Content,url);
                    info.Text=result;
                    if(!result.StartsWith("Posted to Discord.",StringComparison.Ordinal)) Stop();
                }
            } catch(Exception) {Stop(); info.Text="Schedule stopped. Check the destination before restarting.";}
            finally {busy=false; toggle.Enabled=true;}
        }
    }
}
