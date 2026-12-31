"""Opt-in one-way sync. Never loads Lua or sends the saved-variable file."""
import argparse,getpass,time,urllib.request,urllib.parse,json,re
from pathlib import Path
class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self,*args): return None
def extract(file):
    if file.name!="AetherExchange.lua" or file.stat().st_size>8388608: raise ValueError
    hits=re.findall(r'^AetherExchangeBoardDigest[ \t]*=[ \t]*"BOARD7:(\d{10}):([A-F0-9]{2,96000})"[ \t]*$',file.read_text(encoding="utf-8-sig"),re.M)
    if len(hits)!=1: raise ValueError
    stamp,raw=hits[0]
    body=bytes.fromhex(raw).decode("utf-8")
    return dict(cmd="publish",stamp=stamp,body=body)
def send(url,key,d):
    parts=urllib.parse.urlsplit(url)
    if parts.path!="/board" or parts.query or parts.fragment or parts.username or not (parts.scheme=="https" or url=="http://127.0.0.1:8766/board"): raise ValueError
    req=urllib.request.Request(url,json.dumps(d).encode(),{"Authorization":"Bearer "+key,"Content-Type":"application/json"})
    with urllib.request.build_opener(NoRedirect).open(req,timeout=10) as res:
        return json.load(res)["who"]
def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("file",type=Path)
    p.add_argument("--url",default="http://127.0.0.1:8766/board")
    p.add_argument("--watch",action="store_true",help="Publish future saved public stock snapshots every 60 seconds until stopped")
    args=p.parse_args()
    key=getpass.getpass("Board access key: ")
    who=send(args.url,key,dict(cmd="read"))
    sample=extract(args.file)
    if sample["body"].splitlines()[0]!=who: raise ValueError
    print(who,args.url,repr(sample["body"]))
    warning="Publish this and future public stock until stopped?" if args.watch else "Publish this public stock once?"
    if input(warning+" Type YES to proceed. ")!="YES": return
    last=0
    while True:
        current=extract(args.file)
        if not args.watch and current!=sample: raise ValueError
        if current["body"].splitlines()[0]!=who: raise ValueError
        if int(current["stamp"])>last:
            send(args.url,key,current)
            last=int(current["stamp"])
            print("Published",last)
        if not args.watch: break
        time.sleep(60)
if __name__=="__main__":
    try: main()
    except KeyboardInterrupt: pass
    except (ValueError,KeyError,IndexError,OSError): raise SystemExit("Sync stopped. Check server, export, character, expiry and access key.")
