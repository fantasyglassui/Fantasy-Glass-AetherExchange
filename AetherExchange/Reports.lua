local _,A=...
local V,N=A.V,A.net
local pages=V.pages
local function nav()
    V.btn(0,369,144,"Workbench",function() V.go("Tools") end)
    V.btn(156,369,128,"Analytics",function() V.go("Analytics") end)
end
local function card(x,y,w,label,value,tint)
    V.inset(x,y,w,85,tint or "aqua")
    V.center(x+6,y+10,w-12,22,label,"dim","GameFontNormalSmall")
    V.center(x+6,y+34,w-12,37,tostring(value),tint or "aqua","GameFontNormalLarge")
end
function V.margin(profit,revenue)
    if not profit or not revenue or revenue==0 then return "Unknown" end
    return string.format("%.1f%%",100*profit/revenue)
end
local function money(v) return v and A.amount(v) or "Unknown" end
pages.Advice=function(d)
    local p=d.values
    local r=p.result
    local fee,n,market,floor=A.suggest(p.o,r.cost,r.mats)
    V.header("Suggested fee",A.showItem(p.o.out).."    /    "..n.." fee-only observations in the past 7 days")
    card(0,66,240,"MARKET LESS MATERIALS",money(market))
    card(253,66,240,"COST + 10% LESS MATERIALS",money(floor))
    card(506,66,240,"SUGGESTED LOT FEE",money(fee),"gold")
    V.text(0,168,738,37,"Profit margin at the entered fee    /    "..V.margin(r.profit,r.total),"gold","GameFontNormalLarge")
    V.text(0,211,732,67,"The higher available estimate uses the median asking price per unit or your production cost plus 10%. Both subtract the value returned by the buyer.","dim")
    V.text(0,278,731,72,not r.mats and "Enter the unit value of each buyer material to calculate a fee." or
        not r.cost and "Add production cost to check profitability." or
        "Use the suggestion to try a price in the calculator. Published listings and orders stay unchanged.","aqua")
    V.returnButton(d)
    if fee then V.btn(490,369,256,"Try in calculator",function()
        p.fee=A.amount(fee)
        p.result=A.cost({fee=fee,out=p.o.out,mats=p.o.mats},p.valuesUsed or {},r.cost)
        p.result.cost=r.cost V.restore(d)
    end,true) end
end
function V.alertFor(key)
    local n=A.db.limits[key] or A.db.targets[key]
    V.sub("Threshold",{key=key,total=A.db.limits[key]~=nil,fee=n and A.amount(n) or ""})
end
pages.Threshold=function(d)
    V.header("Price alert",d.total and "Total includes material values. Unknown prices cannot trigger an alert." or "Set a maximum fee for the entire lot, excluding materials.")
    V.btn(496,78,248,d.total and "Fee + materials" or "Fee only",function() d.total=not d.total A.refresh() end,d.total)
    V.icon(0,78,{key=d.key},52)
    V.text(66,80,418,47,A.title({key=d.key}),"gold","GameFontNormalLarge")
    V.input(0,157,252,d.fee,function(t) d.fee=t end)
    V.text(274,154,460,33,"Use 25g, 3s 20c or 0.","aqua")
    V.text(0,212,736,92,"New offers for this item trigger an alert at or below the selected limit. Click the price mode above to switch. Check quantities and materials before requesting a trade.","dim")
    V.returnButton(d)
    if A.db.targets[d.key] or A.db.limits[d.key] then V.btn(119,369,205,"Remove limit",function() A.db.targets[d.key]=nil A.db.limits[d.key]=nil V.restore(d) end) end
    V.btn(543,369,203,"Save alert",function()
        local n=A.money(d.fee)
        if not n then V.say("Enter a valid lot fee.") return end
        A.db.targets[d.key]=not d.total and n or nil A.db.limits[d.key]=d.total and n or nil A.db.watch[d.key]=true
        A.s.alerts5={} V.restore(d)
        V.say("Alert saved in Favourites.","aqua")
    end,true)
end
function V.noteFor(who)
    V.sub("Note",{who=who,note=A.db.notes[who:lower()] or ""})
end
pages.Note=function(d)
    V.header("Private note",d.who)
    V.text(0,92,733,43,"Only this character can see the note. Clear the text and save to remove it.","dim")
    V.input(0,151,742,d.note,function(v) d.note=v end,nil,140)
    V.returnButton(d)
    V.btn(568,369,178,"Save note",function()
        local v=A.trim(d.note:gsub("[|%c]",""))
        A.db.notes[d.who:lower()]=v~="" and v or nil V.restore(d)
    end,true)
end
pages.Diagnostics=function(d)
    local s=N.stats
    local now=A.now()
    V.header("Network diagnostics","This session    /    "..(N.realm.enabled() and N.realm.status() or N.status()))
    local values={{"SENT LOCALLY",s.sent},{"ADD-ON WHISPERS",s.direct},{"RECEIVED",s.received},
        {"REJECTED OR FAILED",s.failed},{"EXPIRED IN QUEUE",s.expired},{"THROTTLE EVENTS",s.held}}
    for i,v in ipairs(values) do card((i-1)%3*253,60+math.floor((i-1)/3)*96,240,v[1],v[2],i>3 and "gold" or "aqua") end
    V.text(0,259,736,29,"Queued    "..#N.queue.."      /      Last received    "..(s.last and ((now-s.last).."s ago") or "None")..
        "      /      Last Realm reply    "..(s.rtt and (s.rtt.."s round trip") or "Waiting"),"aqua")
    V.text(0,297,735,55,"Counts include protocol traffic and message fragments. A local send cannot confirm the recipient received the message.","dim")
    V.returnButton(d)
    V.btn(120,369,172,"Discord report",function() V.discord("bug") end)
    V.btn(558,369,188,"Update counters",function() A.refresh() end)
end
pages.Reports=function()
    local list=A.marketStats()
    V.btn(566,0,180,"Discord report",function() V.discord("market") end,false,26)
    A.plus.link(380,0,171,"Market heatmap","Heat")
    V.header("Local market report","Past 7 days    /    Seen listings, Realm buy orders and change in fee-only unit prices")
    V.small(0,62,269,"ITEM","gold") V.small(275,62,103,"LOTS","gold")
    V.small(372,62,132,"UNITS WANTED","gold") V.small(505,62,111,"PRICE","gold")
    if #list==0 then V.text(0,125,738,76,"No local observations yet. Leave the market enabled to collect asking prices and order demand.","dim") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=87+54*(i-first)
        V.bar(0,y,746,51,"base")
        V.icon(7,y+5,r,40)
        V.text(56,y,212,50,A.title(r))
        V.text(275,y,92,50,tostring(r.asks))
        V.text(372,y,127,50,tostring(r.wanted),"aqua")
        local delta=(r.samples or 0)>1 and r.first>0 and string.format("%+.1f%%",100*(r.latest/r.first-1))
        V.text(505,y,105,50,delta or "Insufficient","gold")
        V.btn(615,y+10,122,"Trend",function() V.prices(r.key) end)
    end
    nav()
    V.btn(296,369,138,"My receipts",function() V.go("Receipts") end)
    V.btn(446,369,145,"My characters",function() V.go("Account") end)
end
local function timestamp(t)
    return A.call(date,"%d %b %Y   %H:%M",t) or tostring(t)
end
pages.Receipts=function()
    V.btn(566,0,180,"Discord report",function() V.discord("sales") end,false,26)
    A.plus.link(375,0,173,"Business","Business")
    V.header("Personal trade receipts","Your last 100 self-reported completions. History controls recording and deletion.")
    local list=A.db.receipts
    if #list==0 then V.text(0,116,734,63,"No completed trades recorded since updating to 4.0.","dim") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=66+(i-first)*59
        V.bar(0,y,746,55,"base") V.icon(6,y+6,r.out,43)
        V.colourItem(58,y+4,330,25,r.out)
        V.small(58,y+28,330,(r.both and "Both confirmed   /   " or r.sold and "Sold to    " or "Bought from    ")..(r.partner or "Unknown"),"aqua")
        V.text(397,y+4,208,24,A.amount(r.fee),"gold")
        V.small(397,y+28,206,timestamp(r.at))
        V.btn(608,y+12,126,"Receipt",function() V.sub("Receipt",{r=r}) end)
    end
    nav()
end
pages.Receipt=function(d)
    local r=d.r
    V.btn(566,0,180,"Report trade",function() V.discord("trade") end,false,26)
    V.header(r.sold and "Sale receipt" or "Purchase receipt",timestamp(r.at).."    /    "..(r.partner or "Unknown"))
    V.icon(0,66,r.out,52)
    V.colourItem(64,66,442,45,r.out)
    V.text(516,66,226,45,A.amount(r.fee),"gold")
    V.small(0,128,725,r.ref7 and ("REFERENCE   "..r.ref7.."    /    "..(r.sold and "MATERIALS RECEIVED" or "MATERIALS GIVEN")) or "LOT  "..(r.id or "?")..(r.ticket and "   /   HOLD  "..r.ticket or "").."    /    REVISION  "..(r.rev or "?").."    /    "..(r.sold and "MATERIALS RECEIVED" or "MATERIALS GIVEN"),"gold")
    if #r.mats==0 then V.text(0,161,390,35,"Fee only","dim") end
    local first,last=V.pager(608,369,#r.mats,5)
    for i=first,last do
        local m=r.mats[i]
        local y=157+(i-first)*40
        V.icon(0,y,m,33) V.text(43,y,665,33,A.showItem(m).."     /     #"..m.key)
    end
    V.returnButton(d)
    if not r.sold then V.btn(118,369,182,"Buy again",function() V.sub("PlanLots",{rows={A.copy(r.out)}}) end,true) end
    if r.sold then V.btn(118,369,148,"Record costs",function() V.sub("SaleCosts",{r=r}) end) end
    V.small(277,375,316,r.both and "Both players confirmed" or "Self-reported",r.both and "aqua" or "dim")
end
pages.Account=function()
    V.header("My characters","Personal totals from characters loaded with 4.0 or later. Older trade counts use retained history.")
    local keys=A.keys(AetherExchangeAccount)
    local earned,spent=0,0
    for _,k in ipairs(keys) do
        local r=AetherExchangeAccount[k]
        earned=earned+r.earned spent=spent+r.spent
    end
    card(0,60,366,"SALE FEES",A.amount(earned))
    card(380,60,366,"PURCHASE FEES",A.amount(spent),"gold")
    V.small(0,160,257,"CHARACTER","gold") V.small(270,160,129,"SOLD / BOUGHT","gold")
    V.small(417,160,152,"EARNED","gold") V.small(583,160,159,"SPENT","gold")
    local first,last=V.pager(608,369,#keys,4)
    for i=first,last do
        local k=keys[i]
        local r=AetherExchangeAccount[k]
        local y=184+(i-first)*43
        V.bar(0,y,746,40,"base")
        V.text(8,y,250,39,k,"aqua")
        V.text(270,y,137,39,r.sold.." / "..r.bought)
        V.text(417,y,159,39,A.amount(r.earned),"gold")
        V.text(583,y,156,39,A.amount(r.spent))
    end
    nav()
    V.btn(296,369,272,A.db.noAccount and "Include this character" or "Exclude this character",function()
        A.db.noAccount=not A.db.noAccount A.account() A.refresh()
    end)
end
