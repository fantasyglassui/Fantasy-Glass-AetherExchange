"""Run python -B Checks.py from the extracted folder. Uses a temporary database and no external service."""
import io,json,tempfile
from contextlib import closing
from pathlib import Path
import Board
from unittest.mock import patch
from wsgiref.util import setup_testing_defaults

def call(auth="",cmd="read",bad=False,**fields):
    data=json.dumps({"cmd":cmd,**fields}).encode()
    env={}
    setup_testing_defaults(env)
    env.update(PATH_INFO="/board",REQUEST_METHOD="POST",HTTP_AUTHORIZATION="Bearer "+auth,CONTENT_LENGTH=str(len(data)),CONTENT_TYPE="application/json")
    env["wsgi.input"]=io.BytesIO(data)
    status=[]
    result=json.loads(b"".join(Board.application(env,lambda s,h:status.append(s))))
    assert status==["400 Bad Request" if bad else "200 OK"],result
    return result

raw=(Board.ROOT/"Board.txt").read_text().strip()
_,stamp,hextext=raw.split(":")
body=bytes.fromhex(hextext).decode()
with tempfile.TemporaryDirectory() as temp, patch.object(Board.time,"time",return_value=int(stamp)+300):
    Board.DATABASE=Path(temp)/"test.sqlite3"
    with closing(Board.db()) as c,c:
        seller=Board.account(c,"Forge-Test")
        buyer=Board.account(c,"Moon-Test")
        visitor=Board.account(c,"Vale-Test")
    call(bad=True)
    call(buyer,"publish",True,stamp=stamp,body=body)
    call(seller,"publish",True,stamp=str(int(stamp)-172800),body=body)
    assert call(seller,"publish",stamp=stamp,body=body)["lots"]
    listing=call(buyer)["lots"][0]
    assert listing["owner"]=="Forge-Test" and json.loads(listing["terms"])["fee"]==13100
    print("PASS  Real Lua export, identity, expiry, withheld credentials and cross-session browsing")
    ref=listing["ref"]
    call(buyer,"withdraw",ref=ref)
    call(seller,"report",True,ref=ref)
    r=call(buyer,"report",ref=ref)["history"][0]
    call(buyer,"confirm",True,id=r["id"])
    assert not call(visitor)["history"]
    call(seller,"confirm",id=r["id"])
    call(seller,"publish",True,stamp=stamp,body=body)
    assert call(buyer)["history"][0]["state"]=="Confirmed" and not call(buyer)["lots"]
    print("PASS  Only the two parties see receipts, seller must confirm, sold revision cannot reappear")
    rows=body.splitlines()
    newer=rows[0]+"\n"+"2|" + rows[1].split("|",1)[1]
    lot=call(seller,"publish",stamp=stamp,body=newer)["lots"][0]
    assert lot["agreements"]==1
    r=call(buyer,"report",ref=lot["ref"])["history"][0]
    call(seller,"dispute",id=r["id"])
    assert call(buyer)["history"][0]["state"]=="Disputed"
    for arg in [["remove",lot["ref"]],["void",str(r["id"])],["disable","Moon-Test"]]:
        with patch("sys.argv",["Board.py",*arg]): Board.main()
    call(buyer,bad=True)
    assert not call(visitor)["lots"] and call(seller)["history"][0]["state"]=="Voided"
    print("PASS  Dispute routing, removal, moderator resolution and account suspension")

    import Sync
    sample=Path(temp)/"AetherExchange.lua"
    sample.write_text('AetherExchangeDB = {["notes"]="private"}\nAetherExchangeBoardDigest = "'+raw+'"\n')
    assert Sync.extract(sample)==dict(cmd="publish",stamp=stamp,body=body)
    sample.write_text(sample.read_text()*2)
    try: Sync.extract(sample)
    except ValueError: pass
    else: raise AssertionError("Duplicate export")
    call(seller,"shop",title="Dusty Goods",description="Sat")
    call(seller,"product",key="901",qty="4",fee="1234",label="Ore")
    assert call(visitor)["products"][0]["qty"]==4
    call(visitor,"watch",key="901",cap="999")
    assert not call(seller)["watch"] and call(visitor)["watch"][0]["cap"]==999
    snap="Forge-Test\n3|1|901|4|2000|Ore"
    data=call(seller,"publish",stamp=stamp,body=snap)
    assert data["prices"][0]["low"]==500
    print("PASS  Isolated snapshot extraction, catalogue, private watches and cash-only price history")
    call(seller,"guild",title="Glass")
    call(seller,"invite",member="Vale-Test")
    assert call(visitor)["invites"] and not call(visitor)["guild"]
    call(visitor,"join",owner="Forge-Test")
    call(seller,"target",key="901",qty="5",assigned="Vale-Test")
    t=call(visitor)["guild"]["targets"][0]
    call(visitor,"progress",True,id=t["id"],qty="5")
    call(seller,"progress",True,id=t["id"],qty="6")
    call(seller,"progress",id=t["id"],qty="3")
    assert call(visitor)["guild"]["targets"][0]["done"]==3
    call(seller,"leave",member="Vale-Test")
    assert not call(visitor)["guild"]
    print("PASS  Board guild invites, explicit joining, assignment, organizer-only goals, overfill protection and removal")

    dash="Forge-Test\n-"
    assert not call(seller,"publish",stamp=str(int(stamp)+1),body=dash)["lots"]
    call(seller,"publish",True,stamp=stamp,body=snap)
    print("PASS  An explicit zero-stock snapshot withdraws public lot records and the board rejects older replays")
