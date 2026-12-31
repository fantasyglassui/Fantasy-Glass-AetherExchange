"""Exercise the real Realm code in a deterministic, isolated Lua 5.1 crowd."""
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime

os.chdir(Path(__file__).resolve().parent)
src = Path("Marketplace.lua").read_text(encoding="utf-8")
setup = src[:src.index('local s=peer("Mira Moon"')] + 'local s,b,c,lot\n'
setup += src[src.index('local function realmClient'):src.index('s=realmClient("Amber Mist"')]

import sys
# Keep all production modules and all production transport callbacks. Avoid
# rendering windows, keeping packet logs or searching all clients per packet.
setup=setup.replace('e.A.open()', '').replace('history[#history+1]=m','').replace('local function peer',"""
local cache,byName={},{}
local function peer""").replace('return setfenv(assert(loadfile(f)),e)','if not cache[f] then cache[f]=string.dump(assert(loadfile(f))) end return setfenv(assert(loadstring(cache[f])),e)').replace('peers[#peers+1]=e','peers[#peers+1]=e byName[name]=e').replace('for _,v in ipairs(peers) do\n        if not v.mute','for _,v in ipairs(m.to and {byName[m.to]} or peers) do\n        if not v.mute')
case=r"""
local n=POP
for i=1,n do
    local e=realmClient("Realm"..string.char(65+math.floor((i-1)/26))..string.char(65+(i-1)%26))
end
local function audit(t)
    local low,links,sales,peak,sends=999,0,0,0,0
    for _,e in ipairs(peers) do
        local net=e.A.net
        local count=net.realm.count()
        low=math.min(low,count) links=links+count peak=math.max(peak,#net.queue)
        sends=sends+net.stats.sent
        assert(not net.error,net.error)
        if next(e.A.s.inbox) then sales=sales+1 end
    end
    print(n,"clients",t,"seconds","links",links,"minimum",low,"listing reached",sales,"queued",peak,"sent",sends)
    io.flush()
    return low,sales
end
local t=0
for i=1,math.ceil(n*.6/30) do run(30) t=t+30 audit(t) end
lot=listing(peers[1],"Realm")
local low,sales
for i=1,math.ceil(n*.83/30) do
    run(30) t=t+30 low,sales=audit(t)
    if sales==n-1 and low==n-1 then break end
end
assert(low==n-1 and sales==n-1)
for i=2,n do
    local o=peers[i].A.search("901")[1]
    assert(o and o.id==lot.id and o.seller==lot.seller and o.rev==lot.rev)
end
quiet()
print("PASS   Complete directory coverage and one exact listing for all other clients.")
"""
for size in (map(int,sys.argv[1:]) if sys.argv[1:] else (250,500)):
    LuaRuntime().execute(setup+case.replace("POP",str(size)),name="@Crowd.lua")
