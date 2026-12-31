-- Plain Lua 5.1, no game frames, external libraries or live characters.
local A={}
local function load(part) assert(loadfile("../AetherExchange/"..part..".lua"))("AetherExchange",A) end
load("Terms") load("Market") load("Compare")
local forbidden=0
for _,fn in ipairs({"SendChatMessage","SendAddonMessage","AcceptTrade","CancelTrade","PickupContainerItem",
    "ClickTradeButton","SetTradeMoney","InitiateTrade","PickupTradeMoney","UseContainerItem"}) do
    _G[fn]=function() forbidden=forbidden+1 error("unexpected action") end
end
local clock=1900000000
local buyer,seller="Dusty-Test","Elara-Test"
local me=seller
function A.now() return clock end
function A.me() return me end
local names={["901"]="Dawnsteel Blade",["902"]="Bar",["903"]="Opal",["904"]="Dawnsteel Blade",["905"]="Extra",["901:3"]="Dawnsteel Blade"}
function A.resolve(k) if names[k] then return {name=names[k],key=k,stack=k=="901" and 1 or 20} end end
local function row(k,n) return {key=k,qty=n} end
local base={out=row("901",1),mats={row("902",6),row("903",2)},fee=250000,seller=seller,
    id=4,rev=1,checked=clock,expires=clock+900,mode="A"}
local stock={["901"]={count=1,stacks={1}}}
local tests=0
local function pass(n) tests=tests+1 assert(forbidden==0) print("PASS  "..n) end
local function find(list,pattern)
    for _,d in ipairs(list) do if d:find(pattern,1,true) then return true end end
    error("Expected '"..pattern.."' in "..table.concat(list,", "))
end
for _,selling in ipairs({false,true}) do
    local who=selling and "seller" or "buyer"
    local pin={selling=selling,partner=selling and buyer or seller,terms=base}
    local session={pin=pin}
    local function blank(n) return {money=n,slots={false,false,false,false,false,false}} end
    local function read(edit,state,pattern)
        local b,s=blank(250000),blank(0)
        b.slots[1],b.slots[2]=row("902",6),row("903",2)
        s.slots[1]=row("901",1)
        local snap={fresh=true,events=true,partner=pin.partner,give=selling and s or b,get=selling and b or s}
        if edit then edit(b,s,snap) end
        local r=A.evaluate(session,function() assert(session.result==nil) return snap end)
        assert(r.state==state,r.state.." not "..state)
        if pattern then find(state=="Mismatch" and r.differences or r.unknown,pattern) end
        return r
    end
    local match,wrong,unknown="Matches agreed terms","Mismatch","Cannot verify"
    local function baseline() return read(nil,match) end
    baseline() assert(not session.completed) pass("01 "..who.." exact terms, no completion")
    local split=read(function(b) b.slots[1].qty=4 b.slots[3]=row("902",2) end,match)
    local side=selling and split.snapshot.get or split.snapshot.give
    assert(side.slots[1].qty==4 and side.slots[3].qty==2) pass("02 "..who.." split totals and original stacks")
    read(function(_,s) s.slots[1]=false end,wrong,"missing #901")
    pass("03 "..who.." removed output clears prior match")
    read(function(_,s) s.slots[1]=row("904",1) end,wrong,"unexpected item or variant #904")
    read(function(_,s) s.slots[1]=row("901:3",1) end,wrong,"#901:3")
    read(function(_,s) s.slots[1]={qty=1} end,unknown,"slot 1")
    pass("04 "..who.." same label, wrong ID, changed variant and hidden identity")
    read(function(b) b.money=250001 end,wrong,"1c extra")
    read(function(_,s) s.money=1 end,wrong,"1c extra")
    pass("05 "..who.." extra copper both directions")
    baseline() read(function(_,_,snap) snap.partner="Other-Test" end,wrong,"Partner is Other-Test")
    read(function(_,_,snap) snap.partner=nil end,unknown,"partner")
    pass("06 "..who.." partner replaced or missing")
    baseline() read(function(b) b.slots[1]=nil end,unknown,"slot 1")
    local mixed=read(function(b,s) b.money=nil s.slots[1]=false end,wrong,"missing #901")
    find(mixed.unknown,"check money")
    read(function(_,_,snap) snap.events=false end,unknown,"updates")
    read(function(_,_,snap) snap.fresh=false end,unknown,"stale")
    read(function(b) b.slots[7]=row("905",1) end,match)
    assert(A.evaluate(session,function() error("blocked") end).state==unknown)
    pass("07 "..who.." unreadable field, concurrent mismatch, stale data and excluded service slot")
    local huge=A.copy(base)
    huge.mats[1].qty=101
    assert(A.capacity(huge,stock,selling)=="Does not fit one trade")
    huge=A.copy(base) huge.out.qty=7
    assert(A.capacity(huge,stock,selling)=="Does not fit one trade")
    pass("08 "..who.." oversized split or finished stack")
    read(function(b) b.slots[5]=row("905",1) end,wrong,"#905")
    read(function(b,s) b.slots[1]=false b.slots[2]=false b.money=0 s.slots[1]=false end,wrong,"missing #901")
    pass("extra "..who.." unsolicited item and empty offer")
end
local db={}
A.init(db)
local function offer()
    local o=assert(A.save(base))
    assert(A.publish(o,stock,clock))
    return o
end
local o=offer()
local old=A.pack(o)
local function hold()
    local rev=o.rev
    assert(A.queue(o,buyer,rev,clock))
    assert(A.queue(o,"Other-Test",rev,clock))
    assert(A.hold(o,buyer,rev,clock,stock))
    assert(not A.hold(o,"Other-Test",rev,clock,stock))
    assert(not A.queue(o,"Other-Test",o.rev,clock))
    assert(o.buyer==buyer)
end
hold()
local held=A.pack(o)
assert(o.untilTime==clock+300)
me=buyer
assert(A.import(held))
local ok,err=A.import(old)
assert(not ok and err:find("Stale") and #A.search("")==1)
assert(A.search("")[1].buyer==buyer)
me=seller
clock=clock+300
A.tick(clock)
assert(o.status=="Needs review" and not o.buyer and not next(A.s.inbox))
assert(A.publish(o,stock,clock))
clock=clock+850 hold()
assert(o.untilTime==clock+50)
pass("09 two buyers, one hold, stale listing, expiry and listing cap")
local pin=assert(A.pin(o,true,stock))
A.closeReview(pin)
assert(not A.s.pin and A.s.pending and #db.history==0 and A.income()==0)
A.init(db)
assert(#db.history==0 and A.income()==0 and not A.s.pending and not next(A.s.inbox))
o=A.s.localOffers[1]
assert(o.status=="Needs review" and not o.buyer and not o.untilTime and not o.expires)
pass("10 ambiguous close and reload preserve only a draft")
assert(A.publish(o,stock,clock))
A.tick(clock,{},true) assert(o.status=="Needs review")
assert(A.publish(o,stock,clock)) hold()
pin=assert(A.pin(o,true,stock))
A.closeReview(pin) A.outcome("Unresolved")
assert(A.income()==0)
assert(A.publish(o,stock,clock)) hold()
pin=assert(A.pin(o,true,stock))
A.closeReview(pin) A.outcome("Completed") A.outcome("Completed")
assert(A.income()==250000 and o.status=="Completed" and #db.drafts==0 and #db.history==2)
for k in pairs(db.history[1]) do assert(({item=true,quantity=true,date=true,fee=true,outcome=true})[k]) end
pass("Stock change, self-report, income and history minimization")
local bags={["902"]={count=4,stacks={4}},["903"]={count=3,stacks={3}}}
local _,p=A.capacity(base,bags,false)
assert(p.lines[1].missing==2 and p.lines[2].missing==0)
local alt=A.copy(base) alt.mats[1].qty=8 alt.fee=200000
assert(A.difference(base,alt,{["902"]=30000})==10000)
assert(not A.difference(base,alt,{}))
assert(A.money("25g 1c")==250001 and A.money("-1g")==nil and A.money("1.2g")==nil)
pass("X04 shortages, spare opal, marginal price and integer fees")
A.init({}) me=buyer
base.checked=clock base.expires=clock+900
local code=A.pack(base)
local imported=assert(A.import(code))
assert(not A.import(code))
alt.checked=clock alt.expires=clock+900
assert(not A.import(A.pack(alt)))
assert(A.pin(imported,false,bags))
alt.rev=2
local improved=assert(A.import(A.pack(alt)))
assert(not A.s.pin and imported.status=="Superseded")
assert(A.pin(improved,false,bags))
alt.rev=3 alt.mode="W" assert(A.import(A.pack(alt)))
assert(not A.s.pin and #A.search("")==0)
for _,raw in ipairs({code.." 1x999",code.." 1x902",code.." |T:bad|t",code.." 0x905",
    code.." 1x-2",code.." 1x9.5",string.rep("a",4097),"return true",code:gsub("250000","-1",1)}) do
    assert(not A.decode(raw,clock))
end
assert(A.key("|cffffffff|Hitem:901:3:::::-7:10:60:2|h[False]|h|r")=="901:3:::::-7:10")
assert(not A.key("Same visible name"))
pass("X07 strict wire record, duplicate, conflicting, counteroffer, withdrawal and expiry guards")
print("X08 complete: "..tests.." groups, "..forbidden.." automatic chat or trade actions.")
