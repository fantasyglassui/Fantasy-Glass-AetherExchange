"""Private AetherExchange board. Serves only the three UI assets and the authenticated JSON API."""
import argparse,hashlib,json,os,re,secrets,sqlite3,time
from contextlib import closing
from pathlib import Path
from wsgiref.simple_server import make_server

ROOT=Path(__file__).resolve().parent
DATABASE=Path(os.environ.get("AEX_BOARD_DB",str(Path.home()/"AetherExchange-Board.sqlite3")))
SCHEMA="""
CREATE TABLE IF NOT EXISTS members(name TEXT PRIMARY KEY COLLATE NOCASE,token TEXT UNIQUE,active INTEGER DEFAULT 1);
CREATE TABLE IF NOT EXISTS latest(owner TEXT PRIMARY KEY,stamp INTEGER);
CREATE TABLE IF NOT EXISTS shops(owner TEXT PRIMARY KEY, title TEXT NOT NULL, description TEXT NOT NULL, stamp INTEGER);
CREATE TABLE IF NOT EXISTS products(owner TEXT, key TEXT, label TEXT, qty INTEGER, fee INTEGER, stamp INTEGER, PRIMARY KEY(owner,key));
CREATE TABLE IF NOT EXISTS watch(owner TEXT,key TEXT,cap INTEGER, PRIMARY KEY(owner,key));
CREATE TABLE IF NOT EXISTS guilds(owner TEXT PRIMARY KEY,title TEXT);
CREATE TABLE IF NOT EXISTS roster(member TEXT PRIMARY KEY,owner TEXT,accepted INTEGER);
CREATE TABLE IF NOT EXISTS targets(id INTEGER PRIMARY KEY,owner TEXT,key TEXT,qty INTEGER,done INTEGER,assigned TEXT, due INTEGER);
CREATE TABLE IF NOT EXISTS lots(ref TEXT PRIMARY KEY,owner TEXT,terms TEXT,stamp INTEGER,active INTEGER);
CREATE TABLE IF NOT EXISTS records(id INTEGER PRIMARY KEY,ref TEXT,buyer TEXT,stamp INTEGER,state TEXT,
  UNIQUE(ref,buyer),FOREIGN KEY(ref) REFERENCES lots(ref));
"""
def db():
    c=sqlite3.connect(DATABASE,timeout=5)
    c.row_factory=sqlite3.Row
    c.executescript(SCHEMA)
    return c

def require(ok,message="Review the selected record and try again."):
    if not ok: raise ValueError(message)

def account(c,who):
    require(re.fullmatch(r"[\w '~-]{2,96}",who) and "-" in who,"Use the exact Character-Realm name.")
    key=secrets.token_urlsafe(32)
    c.execute("INSERT INTO members(name,token) VALUES(?,?) ON CONFLICT(name) DO UPDATE SET token=excluded.token,active=1",
              (who,hashlib.sha256(key.encode()).hexdigest()))
    return key

def number(s,high,low=1):
    require(isinstance(s,str) and re.fullmatch(r"[0-9]{1,12}",s) and low<=int(s)<=high,"Invalid quantity, fee or identifier.")
    return int(s)
def item(v):
    require(re.fullmatch(r"[1-9][0-9]{0,9}(:-?[0-9]{0,11}){0,63}",v) and len(v)<=220,"Invalid variant.")
    return v
def snapshot(data,who,now):
    stamp=number(data["stamp"],9999999999)
    require(now-172800<stamp<=now+60,"Export expired or clock incorrect.")
    owner,*lines=data["body"].split("\n")
    require(owner==who and 0<len(lines)<=12,"Use your own character and up to 12 public lots.")
    rows={}
    if lines==["-"]: return stamp,rows
    for line in lines:
        ident,rev,key,qty,fee,name,*mats=line.split("|")
        require(0<len(name)<=256 and name.isprintable() and len(mats)<=12)
        ref=who+"/"+str(number(ident,999999999999))+"/"+str(number(rev,99999999))
        require(ref not in rows)
        inputs=[]
        for m in mats:
            k,n=m.split("x")
            inputs.append([item(k),number(n,99999)])
        rows[ref]=json.dumps(dict(key=item(key),qty=number(qty,99999),fee=number(fee,99999999999,0),name=name,mats=inputs))
    return stamp,rows

def plain(text,n,required=False):
    require(isinstance(text,str) and len(text)<=n and (not text or text.isprintable()) and (not required or text.strip()))
    return text.strip()

def guild_owner(c,who):
    r=c.execute("SELECT owner FROM roster JOIN members ON name=owner WHERE member=? AND accepted=1 AND active=1",(who,)).fetchone()
    return r and r[0]

def extras(c,who,d,now):
    cmd=d["cmd"]
    owner=guild_owner(c,who)
    if cmd=="shop":
        c.execute("INSERT OR REPLACE INTO shops VALUES(?,?,?,?)",(who,plain(d["title"],32,True),plain(d["description"],120),now))
    elif cmd=="closeShop":
        c.execute("DELETE FROM products WHERE owner=?",(who,))
        c.execute("DELETE FROM shops WHERE owner=?",(who,))
    elif cmd=="product":
        require(c.execute("SELECT 1 FROM shops WHERE owner=?",(who,)).fetchone(),"Use a shop name first.")
        key=item(d["key"])
        require(c.execute("SELECT COUNT(*) FROM products WHERE owner=? AND key<>?",(who,key)).fetchone()[0]<48)
        c.execute("INSERT OR REPLACE INTO products VALUES(?,?,?,?,?,?)",(who,key,plain(d["label"],80,True),number(d["qty"],99999),number(d["fee"],99999999999,0),now))
    elif cmd=="delProduct":
        c.execute("DELETE FROM products WHERE owner=? AND key=?",(who,item(d["key"])))
    elif cmd=="watch":
        key=item(d["key"])
        require(c.execute("SELECT COUNT(*) FROM watch WHERE owner=? AND key<>?",(who,key)).fetchone()[0]<64)
        c.execute("INSERT OR REPLACE INTO watch VALUES(?,?,?)",(who,key,number(d["cap"],99999999999,0)))
    elif cmd=="unwatch":
        c.execute("DELETE FROM watch WHERE owner=? AND key=?",(who,item(d["key"])))
    elif cmd=="guild":
        require(not owner or owner==who)
        c.execute("INSERT OR REPLACE INTO guilds VALUES(?,?)",(who,plain(d["title"],42,True)))
        c.execute("INSERT OR REPLACE INTO roster VALUES(?,?,1)",(who,who))
    elif cmd=="invite":
        member=d["member"]
        require(owner==who and member!=who and c.execute("SELECT 1 FROM members WHERE name=? COLLATE BINARY AND active=1",(member,)).fetchone())
        c.execute("INSERT INTO roster VALUES(?,?,0)",(member,who))
    elif cmd=="join":
        require(not owner)
        c.execute("UPDATE roster SET accepted=1 WHERE member=? AND owner=?",(who,d["owner"]))
    elif cmd=="leave":
        member=d["member"]
        require(member==who or owner==who)
        if member==who and owner==who:
            for table in ("targets","roster","guilds"):
                c.execute("DELETE FROM "+table+" WHERE owner=?",(who,))
        else:
            c.execute("DELETE FROM roster WHERE member=? AND (member=? OR owner=?)",(member,who,who))
            if owner:
                c.execute("UPDATE targets SET assigned='' WHERE owner=? AND assigned=?",(owner,member))
    elif cmd=="target":
        assign=d.get("assigned","")
        require(owner==who and (not assign or guild_owner(c,assign)==who))
        require(c.execute("SELECT count(*) FROM targets WHERE owner=? AND due>?",(who,now)).fetchone()[0]<50)
        c.execute("INSERT INTO targets(owner,key,qty,done,assigned,due) VALUES(?,?,?,0,?,?)",(who,item(d["key"]),number(d["qty"],99999),assign,now+604800))
    elif cmd=="progress":
        require(owner and owner==who)
        n=number(d["qty"],99999,0)
        require(c.execute("UPDATE targets SET done=? WHERE id=? AND owner=? AND due>? AND qty>=?",(n,d["id"],owner,now,n)).rowcount==1)
    else: require(cmd=="read")

def public(c,now):
    shops=[dict(r) for r in c.execute("""SELECT s.*, (SELECT count(*) FROM records r JOIN lots t ON t.ref=r.ref JOIN members b ON b.name=r.buyer
      WHERE t.owner=s.owner AND b.active=1 AND r.state='Confirmed') AS agreements FROM shops s JOIN members m ON m.name=s.owner WHERE m.active=1 ORDER BY stamp DESC""")]
    products=[dict(r) for r in c.execute("SELECT p.* FROM products p JOIN members m ON m.name=p.owner WHERE m.active=1 AND stamp>? ORDER BY stamp DESC",(now-2592000,))]
    prices={}
    for r in c.execute("SELECT terms,stamp FROM lots JOIN members m ON m.name=owner WHERE m.active=1 AND lots.active<>-1 AND stamp>? ORDER BY stamp DESC LIMIT 5000",(now-2592000,)):
        t=json.loads(r["terms"])
        if not t["mats"]:
            vals=prices.setdefault((t["key"],r["stamp"]//86400),[])
            vals.append(round(t["fee"]/t["qty"]))
    history=[dict(key=k,day=day,low=min(v),high=max(v),n=len(v)) for (k,day),v in prices.items()]
    return dict(shops=shops,products=products,prices=history)

def transact(c,who,d,now):
    cmd=d["cmd"]
    if cmd=="publish":
        stamp,rows=snapshot(d,who,now)
        require(not c.execute("SELECT 1 FROM lots WHERE owner=? AND stamp>?",(who,stamp)).fetchone(),"Use a newer export.")
        require(not c.execute("SELECT 1 FROM latest WHERE owner=? AND stamp>?",(who,stamp)).fetchone(),"Use a newer export.")
        c.execute("INSERT OR REPLACE INTO latest VALUES(?,?)",(who,stamp))
        c.execute("UPDATE lots SET active=0 WHERE owner=? AND active=1",(who,))
        for ref,terms in rows.items():
            old=c.execute("SELECT terms,active FROM lots WHERE ref=?",(ref,)).fetchone()
            require(not old or old["terms"]==terms and old["active"]>=0,"Listing changed or moderated. Relist in WoW first.")
            c.execute("INSERT INTO lots VALUES(?,?,?,?,1) ON CONFLICT(ref) DO UPDATE SET active=1,stamp=excluded.stamp",(ref,who,terms,stamp))
    elif cmd=="withdraw":
        c.execute("UPDATE lots SET active=0 WHERE ref=? AND owner=? AND active=1",(d["ref"],who))
    elif cmd=="report":
        lot=c.execute("SELECT * FROM lots WHERE ref=? AND active=1 AND stamp>?",(d["ref"],now-172800)).fetchone()
        require(lot and lot["owner"]!=who,"Choose another merchant's current listing.")
        c.execute("INSERT INTO records(ref,buyer,stamp,state) VALUES(?,?,?,'Reported')",(d["ref"],who,now))
    elif cmd in ("confirm","dispute"):
        row=c.execute("SELECT r.ref FROM records r JOIN lots l ON l.ref=r.ref JOIN members m ON m.name=r.buyer WHERE id=? AND l.owner=? AND l.active>=0 AND m.active=1 AND state='Reported'",(d["id"],who)).fetchone()
        require(row)
        c.execute("UPDATE records SET state=? WHERE id=?",("Confirmed" if cmd=="confirm" else "Disputed",d["id"]))
        if cmd=="confirm":
            require(not c.execute("SELECT 1 FROM records WHERE ref=? AND state='Confirmed' AND id<>?",(row[0],d["id"])).fetchone())
            c.execute("UPDATE lots SET active=-2 WHERE ref=?",(row[0],))
            c.execute("UPDATE records SET state='Disputed' WHERE ref=? AND state='Reported'",(row[0],))
    else: extras(c,who,d,now)
    lots=[dict(r) for r in c.execute("""SELECT l.*,(SELECT count(*) FROM records r JOIN lots t ON t.ref=r.ref
       JOIN members b ON b.name=r.buyer WHERE b.active=1 AND t.owner=l.owner AND r.state='Confirmed') AS agreements
       FROM lots l JOIN members m ON l.owner=m.name WHERE m.active=1 AND l.active=1 AND l.stamp>? ORDER BY stamp DESC""",(now-172800,))]
    records=[dict(r) for r in c.execute("""SELECT r.*,l.owner,l.terms FROM records r JOIN lots l ON r.ref=l.ref
      WHERE r.buyer=? OR l.owner=? ORDER BY id DESC LIMIT 200""",(who,who))]
    owner=guild_owner(c,who)
    watch=[dict(r) for r in c.execute("SELECT key,cap FROM watch WHERE owner=?",(who,))]
    invites=[dict(r) for r in c.execute("SELECT g.* FROM guilds g JOIN roster r ON r.owner=g.owner JOIN members m ON m.name=g.owner WHERE member=? AND accepted=0 AND m.active=1",(who,))]
    guild=None
    if owner:
        guild=dict(c.execute("SELECT * FROM guilds WHERE owner=?",(owner,)).fetchone())
        guild["members"]=[r[0] for r in c.execute("SELECT member FROM roster JOIN members m ON m.name=member WHERE owner=? AND accepted=1 AND m.active=1",(owner,))]
        guild["targets"]=[dict(r) for r in c.execute("SELECT * FROM targets WHERE owner=? AND due>?",(owner,now))]
    return dict(who=who,lots=lots,history=records,watch=watch,invites=invites,guild=guild,**public(c,now))

def application(env,start):
    code="200 OK"
    kind="application/json"
    path=env["PATH_INFO"]
    assets={"/":("index.html","text/html"),"/app.js":("app.js","text/javascript"),"/style.css":("style.css","text/css")}
    if env["REQUEST_METHOD"]=="GET" and path in assets:
        name,kind=assets[path]
        body=(ROOT/name).read_bytes()
    elif path=="/board" and env["REQUEST_METHOD"]=="POST":
        try:
            n=int(env.get("CONTENT_LENGTH") or "0")
            require(0<n<=96000 and env.get("CONTENT_TYPE")=="application/json")
            token=env.get("HTTP_AUTHORIZATION","")
            require(token.startswith("Bearer "))
            with closing(db()) as c, c:
                c.execute("BEGIN IMMEDIATE")
                row=c.execute("SELECT name FROM members WHERE active=1 AND token=?",(hashlib.sha256(token[7:].encode()).hexdigest(),)).fetchone()
                require(row,"Check your board access key.")
                result=transact(c,row[0],json.loads(env["wsgi.input"].read(n)),int(time.time()))
            body=json.dumps(result).encode()
        except (ValueError,TypeError,AttributeError,KeyError,sqlite3.Error,RecursionError) as exc:
            code="400 Bad Request"
            msg=str(exc) if type(exc) is ValueError and str(exc).startswith(("Use ","Review ","Check ","Export ","Listing ","Choose ")) else "Request declined. Check the record and refresh."
            body=json.dumps({"error":msg}).encode()
    else:
        code="404 Not Found";body=b"{}"
    start(code,[("Content-Type",kind+"; charset=utf-8"),("Cache-Control","no-store"),("X-Content-Type-Options","nosniff"),
        ("Content-Security-Policy","default-src 'self'; object-src 'none'; base-uri 'none'; frame-ancestors 'none'; form-action 'none'")])
    return [body]

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action",choices=("serve","add","disable","remove","disputes","void"))
    parser.add_argument("value",nargs="?",default="")
    args=parser.parse_args()
    with closing(db()) as c,c:
        v=args.value
        if args.action=="add": print("Private board access key for",v,account(c,v))
        elif args.action=="disable":
            c.execute("UPDATE members SET active=0 WHERE name=?",(v,))
            c.execute("UPDATE lots SET active=0 WHERE owner=? COLLATE NOCASE AND active=1",(v,))
        elif args.action=="remove": c.execute("UPDATE lots SET active=-1 WHERE ref=?",(v,))
        elif args.action=="void": c.execute("UPDATE records SET state='Voided' WHERE id=?",(int(v),))
        elif args.action=="disputes":
            for r in c.execute("SELECT * FROM records WHERE state='Disputed'"): print(dict(r))
    if args.action=="serve":
        with make_server("127.0.0.1",8766,application) as httpd:
            print("Board running at http://127.0.0.1:8766/  -  Ctrl+C to stop.")
            try: httpd.serve_forever()
            except KeyboardInterrupt: pass
if __name__=="__main__": main()
