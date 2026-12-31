"""Exercise the real Realm code in a deterministic, isolated Lua 5.1 crowd."""
import os
from pathlib import Path
from lupa.lua51 import LuaRuntime

os.chdir(Path(__file__).resolve().parent)
src = Path("Marketplace.lua").read_text(encoding="utf-8")
setup = src[:src.index('local s=peer("Mira Moon"')] + 'local s,b,c,lot\n'
setup += src[src.index('local function realmClient'):src.index('s=realmClient("Amber Mist"')]
case = r"""

fresh()
local population={}
for i=1,88 do
    local e=realmClient("Realm"..string.char(65+math.floor((i-1)/26))..string.char(65+(i-1)%26))
    population[i]=e e.A.window:Hide()
end
s=population[1]
lot=listing(s,"Realm")
assert(s.A.six.openShop({title="Cobalt",desc="Armour",state=1}))
assert(population[2].A.six.start({key="902",qty=2},{},30000,5,true))
local function health(t)
    local min,count,high,links=999,0,0,0
    for _,e in ipairs(population) do
        local n=e.A.net.realm.count()
        min=math.min(n,min)
        links=links+n
        if next(e.A.s.inbox) then count=count+1 end
        high=math.max(high,#e.A.net.queue)
    end
    print(t,"clients",#population,"avg",links/#population,"min",min,"inbox",count,"history",#history,"high",high)
    if t==180 then assert(min==#population-1 and count==#population-1) end
end
local total=0
for _,t in ipairs({10,20,30,60,60}) do
    run(t) total=total+t health(total)
end
quiet()

for j=2,#population do
    local x=population[j].A.search("")
    assert(#x==1 and x[1].id==lot.id and x[1].seller==lot.seller and x[1].channel=="REALM")
end
for j=1,#population do
    if j~=1 then assert(#population[j].A.six.shops()==1) end
    if j~=2 then assert(next(population[j].A.s.bids6)) end
end
print("PASS   Shop and timed auction each reached all 87 other peers.")
print("PASS   One Realm listing received by 87 separate clients without a guild or group.")
"""
LuaRuntime().execute(setup+case, name="@RealmLoad.lua")
