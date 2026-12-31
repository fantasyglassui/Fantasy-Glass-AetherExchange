local _,A=...
local V,P,Y,X,N=A.V,A.plus,A.seven,A.six,A.net
local pages,link,field=V.pages,P.link,X.field
for _,k in ipairs({"Talks7","Terms7","Checkout7","Standing7","Needs7","Fill7","Leaders7","Desk7","Picks7","Sales7","Network7"}) do A.livePages[k]=true end
local function desk() link(0,369,130,"My exchange","Desk7") end
local function after(page,ok,why)
    if not ok then V.say(why or "Check the terms and try again.") else V.go(page) end
end
function Y.talks()
    local list={}
    for _,t in pairs(A.s.talks) do list[#list+1]=t end
    table.sort(list,function(a,b) return a.untilTime>b.untilTime end)
    return list
end
local function stage(t)
    return Y.agreed(t) and "Private lot ready" or t.endState or t.accept and "Agreed" or t.mine and "Awaiting reply" or "Your turn"
end
pages.Talks7=function()
    V.header("Negotiations","AetherExchange 7 only. Proposals expire in three minutes or when the listing changes.")
    local list=Y.talks()
    if #list==0 then P.empty("No open negotiations","Review a live listing and choose Negotiate to propose a new fee, quantity or materials.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local t=list[i]
        local y=P.row(i,first,t.terms.out,t.who.."   /   "..A.amount(t.terms.fee))
        V.text(352,y+2,210,24,stage(t),"gold") V.timer(352,y+26,204,t,true)
        V.btn(581,y+11,154,"Review terms",function() V.sub("Terms7",{t=t}) end)
    end
    desk() link(145,369,133,"Browse","Find gear") link(290,369,157,"Checkout","Checkout7")
end
function Y.edit(o,t)
    local v=t and t.terms or o
    V.sub("Propose7",{o=o,t=t,seq=t and t.seq,qty=tostring(v.out.qty),fee=A.amount(v.fee),mats=A.copy(v.mats),n="1"})
end
pages.Propose7=function(d)
    local o,t=d.o,d.t
    V.header(t and "Counteroffer" or "Negotiate   /   "..A.title(o.out),"Current listing   /   "..A.showItem(o.out).."    /    "..A.amount(o.fee).."    /    "..#o.mats.." material types")
    field(0,57,130,"QUANTITY",d.qty,function(v) d.qty=v end,5)
    field(142,57,187,"TOTAL FEE",d.fee,function(v) d.fee=v end,25)
    field(341,57,208,"BUYER MATERIAL",d.mat,function(v) d.mat=v end,512)
    field(560,57,76,"UNITS",d.n,function(v) d.n=v end,5)
    V.btn(647,78,99,"Add",function()
        local r,e=A.row(d.mat,tonumber(d.n))
        if not r or #d.mats>=12 then V.say(e or "Twelve material types maximum.") return end
        local ok,err=P.want(d.mats,r)
        if ok then d.mat="" d.n="1" A.refresh() else V.say(err) end
    end)
    V.small(0,121,563,"PROPOSED MATERIALS   /   The buyer gives these in the same trade.","aqua")
    local first,last=V.pager(608,119,#d.mats,4)
    for i=first,last do
        local r=d.mats[i] local y=150+(i-first)*40
        V.icon(1,y,r,33) V.colourItem(42,y,544,33,r)
        V.btn(606,y,140,"Remove",function() table.remove(d.mats,i) A.refresh() end)
    end
    if #d.mats==0 then V.text(0,167,725,39,"No materials. The buyer pays only the proposed fee.","dim") end
    V.text(0,311,742,46,"Sends only to "..(t and t.who or o.seller).." through the add-on. A proposal does not reserve stock.","dim")
    V.returnButton(d)
    V.btn(510,369,236,t and "Send counteroffer" or "Send proposal",function()
        if t and t.seq~=d.seq then V.say("A newer proposal arrived.") return end
        after("Talks7",Y.offer(o,tonumber(d.qty),A.money(d.fee),d.mats,t))
    end,true)
end
pages.Terms7=function(d)
    local t=d.t
    V.returnButton(d)
    local o=t.terms
    V.details(o,t.selling)
    V.text(0,282,734,32,stage(t).."   /   "..t.who.."    /    Proposal "..t.seq,"gold","GameFontNormalLarge")
    local live=Y.agreed(t)
    if live then V.btn(505,369,241,"Review private lot",function() V.go("Checkout7",{o=live}) end,true)
    elseif Y.current(t) then
        V.timer(118,373,120,t,true)
        if t.accept then
            if t.selling then
                V.small(0,324,744,"Replaces your current listing and clears its waiting list. You must relist any remainder.","alert")
                V.btn(502,369,244,"Replace with private lot",function() after("Talks7",Y.publishDeal(t)) end,true)
            else V.small(0,324,744,"Waiting for the seller to publish the exact terms. Review that lot before reserving.") end
        else
            local seq=t.seq
            local function answer(yes)
                if seq~=t.seq then V.say("Terms changed.") return end
                after("Talks7",Y.respond(t,yes))
            end
            V.btn(244,369,123,t.mine and "Withdraw" or "Decline",function() answer(false) end)
            if not t.mine then
                V.btn(378,369,151,"Counter",function() Y.edit(t.base,t) end)
                V.btn(540,369,206,"Agree to terms",function() answer(true) end,true)
            end
            V.small(0,324,742,"After agreement the seller publishes a new private lot. Both players review it before trading.")
        end
    end
end
local function coord(loc)
    if not loc then return "No meeting point shared" end
    return loc.label..(loc.map>0 and string.format("   /   Map %d   %.2f, %.2f",loc.map,loc.x/100,loc.y/100) or "")
end
local function scaled(s)
    local n=tonumber(s or "0")
    return n and math.floor(n*100+.5)
end
pages.Meet7=function(d)
    local p=d.p
    V.returnButton(d)
    if p~=A.s.pin or not Y.reference(p) then V.header("Hold ended","Review your orders.") return end
    local loc=p.there7 or p.place7 or {}
    if not d.label then d.label=loc.label or "" d.map=loc.map or 0 d.x=(loc.x or 0)/100 d.y=(loc.y or 0)/100 end
    V.header("Meet   /   "..p.partner,"Partner   /   "..(Y.states[p.other7] or "No update").."     /     "..coord(p.there7))
    field(0,69,338,"MEETING POINT",d.label,function(t) d.label=t end,42)
    field(348,69,139,"MAP ID",d.map,function(t) d.map=t end,6)
    field(497,69,119,"X   (0-100)",d.x,function(t) d.x=t end,6)
    field(626,69,120,"Y   (0-100)",d.y,function(t) d.y=t end,6)
    for i,n in ipairs({"Auction house","Guild bank","Inn","Flight master"}) do
        V.btn((i-1)*189,139,179,n,function() d.label=n d.map=0 d.x=0 d.y=0 A.refresh() end)
    end
    V.text(0,182,735,55,"Choose a status to send the fields above. Map 0 shares just a place name. Your actual location is never read.","dim")
    V.small(0,253,740,"YOUR STATUS   /   "..(Y.states[p.state7] or "Not sent"),"gold")
    for i,v in ipairs(Y.states) do
        V.btn((i-1)*252,285,240,v,function()
            local ok,err=Y.meet(p,i,d.label,tonumber(d.map),scaled(d.x),scaled(d.y))
            if ok then A.refresh() V.say("Status queued for "..p.partner,"aqua") else V.say(err) end
        end,i==p.state7,38)
    end
    if p.there7 then V.btn(124,369,228,"Use partner waypoint",function()
        local ok,why=Y.waypoint(p.there7) V.say(ok and "Waypoint requested." or why,ok and "aqua" or "alert")
    end) end
    link(560,369,186,"Checkout","Checkout7")
end
pages.Checkout7=function(d)
    local pin=A.s.pin or A.s.pending
    local o=d.o or N.pending and N.pending.o or pin and pin.source
    if not o then
        for _,e in ipairs(A.s.cart) do if P.get(e) then o=P.get(e) break end end
    end
    local active=pin and pin.source==o
    local pending=N.pending and N.pending.o==o
    local step=active and (A.s.pending and 6 or pin.other7==2 and pin.state7==2 and 5 or 4) or pending and 3 or o and 2 or 1
    for i,label in ipairs({"Select","Confirm price","Reserve","Meet","Trade","Complete"}) do
        local x=(i-1)*125
        V.bar(x,0,120,32,i==step and "base" or "deep")
        V.center(x,0,120,32,i.."  "..label,i==step and "gold" or i<step and "aqua" or "dim","GameFontNormalSmall")
    end
    if o then
        V.details(active and pin.terms or o,active and pin.selling,40)
        if active then
            V.text(0,321,746,42,(Y.reference(pin) or "Manual checklist").."    /    "..(step==6 and "Record the result in Orders." or "Check both sides in the game trade window."),"aqua")
            if step<6 and pin.ticket6 then V.btn(339,369,190,"Meeting point",function() V.sub("Meet7",{p=pin}) end) end
        elseif pending then V.text(0,322,730,40,o.progress or "Awaiting seller approval","gold")
        elseif P.lot(o) and (not d.r or Y.matches(d.r,o)) then
            local budget,room=Y.budget(o.fee)
            local _,_,risky=Y.signal(o)
            if risky or room and room<0 then V.say(risky and "Unusual pricing or repeated listings. Recheck the terms before requesting." or "Over your daily budget. Recheck the price before requesting.","alert") end
            V.text(0,320,742,45,(d.r and "Order   /   "..(d.r.qty-d.r.done).." left    /    " or "")..budget,"gold")
            V.btn(342,369,193,"Negotiate",function() Y.edit(o) end)
            V.btn(545,369,201,"Confirm & reserve",function()
                local ok,err
                if d.r then ok,err=Y.reserve(d.r,o) else ok,err=N.request(o) end
                after("Checkout7",ok,err)
            end,true)
        else V.small(0,330,725,"Listing or order changed. Review current stock.","alert") end
    else P.empty("Choose a lot","Open Browse or your cart. Each seller and each lot has a separate checkout.") end
    desk() link(141,369,90,"Cart","Cart") link(241,369,91,"Browse","Find gear")
    if step==1 or step>=3 then link(541,369,205,step==6 and "Record outcome" or "Orders","Requests",true) end
end
