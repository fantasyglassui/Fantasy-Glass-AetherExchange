local _,A=...
local Y,N,X,P,V=A.seven,A.net,A.six,A.plus,A.V
local pages,link,field=V.pages,P.link,X.field
local function desk() link(0,369,129,"My exchange","Desk7") end
local groups={
    {"Buyer",{"Personal deals","Picks7"},{"Standing orders","Standing7"},{"Negotiations","Talks7"},{"Checkout","Checkout7"},{"Shopping lists","Wishes"}},
    {"Merchant",{"Product catalogue","Products7"},{"Brand & offers","Brand7"},{"Sales goals","Sales7"},{"Customer queue","Line7"},{"Achievements","Honours7"}},
    {"Crafter",{"Supply board","Needs7"},{"Guild preparation","Raid7"},{"Craft or buy","Picks7"},{"Recipe costs","Crafts6"},{"Assignments","Queue"}}
}
pages.Desk7=function()
    local pref=A.db.prefs7
    local role=pref.role
    V.header("My exchange   /   "..Y.roles[role],"Choose a heading to set your preferred workspace. Your saved listings and shortcuts stay unchanged.")
    local deals=#Y.talks()
    for i=1,3 do
        local id=(i+role-2)%3+1
        local g=groups[id]
        local x=(i-1)*253
        V.inset(x,60,240,293,i==1 and "gold" or "aqua")
        V.image(id,x+10,70,55)
        V.btn(x+76,81,151,g[1],function() pref.role=id A.refresh() end,i==1)
        for j=2,#g do
            local v=g[j]
            link(x+11,132+(j-2)*43,218,v[1]..(v[2]=="Talks7" and deals>0 and " ("..deals..")" or ""),v[2],j==2 and i==1)
        end
    end
    link(0,369,94,"Home","Home") link(105,369,150,"Accessibility","Prefs7")
    link(266,369,134,"Traffic","Network7") link(411,369,134,"Discord","Export6") link(556,369,190,"Community board","Offline6")
end
pages.Picks7=function()
    V.header("For you","Ranked on this character by shopping list, favourites, purchases, ingredients and observed savings.")
    local list=Y.picks()
    if #list==0 then P.empty("Waiting for a match","Watch an item, learn recipe costs, save a seller or build a shopping list. Live listings will appear here.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local p=list[i] local o=p.o
        local y=P.row(i,first,o.out,p.reason.."   /   "..o.seller)
        V.text(350,y+2,224,23,p.save and "Save "..X.money(p.save) or "Fee "..A.amount(o.fee),"gold")
        V.small(350,y+26,226,"Confidence   /   "..p.confidence,p.risk and "alert" or "aqua")
        V.btn(578,y+11,154,"Craft or buy",function() V.sub("Value7",{o=o}) end)
    end
    desk() link(139,369,127,"Budget","Goals7") link(275,369,118,"Cart","Cart")
    V.btn(406,369,183,"Fill shopping list",function()
        local ok,err=Y.autofill()
        if ok then V.go("Cart") end V.say(err,ok and "aqua" or "alert")
    end,true)
end
pages.Value7=function(d)
    local o=d.o
    V.returnButton(d)
    if not P.lot(o) then V.header("The listing changed","Refresh to see current terms.") return end
    local c,t,r,n=Y.signal(o)
    V.header("Craft or buy   /   "..A.showItem(o.out),"Asking prices only. Forecasts use the latest two daily medians after at least three sampled days.")
    local rows={{"Fee",A.amount(o.fee).."  +  "..A.list(o.mats)},{"Estimate",Y.craft(o)},{"Confidence",c.."   /   "..n.." observations in seven days"},{"Price trend",t},{"Gold",Y.budget(o.fee)},{"Review",r and "Possible price distortion. Verify the seller, lot and other prices." or "Check variants, recipe yields and seller history."}}
    for i,v in ipairs(rows) do
        local y=60+(i-1)*49
        V.bar(0,y,746,46,"base") V.text(9,y,143,46,v[1],"gold") V.text(157,y,577,46,v[2],i==6 and r and "alert" or "text")
    end
    V.btn(117,369,158,"Price history",function() V.sub("Graph6",{key=o.out.key}) end)
    V.btn(285,369,176,"Review listing",function() V.showOffer(o) end)
    V.btn(558,369,188,"Checkout",function() V.go("Checkout7",{o=o}) end,true)
end
pages.Goals7=function(d)
    local g=A.db.goals7
    V.header("Budgets & targets","In copper, silver or gold. Leave a field empty to clear its target.")
    for i,v in ipairs({{"budget","DAILY SPENDING"},{"daily","DAILY SALES"},{"weekly","SEVEN-DAY SALES"}}) do
        local k=v[1]
        field((i-1)*251,79,238,v[2],d[k] or g[k] and A.amount(g[k]),function(t) d[k]=t end,24)
    end
    field(0,160,238,"MINUTES PER CUSTOMER",d.eta or g.eta or 5,function(t) d.eta=t end,3)
    V.text(0,242,728,80,"Estimates use retained purchase receipts, recorded sales and a UTC day. The budget is a warning only. It cannot stop or accept a trade.","dim")
    desk()
    V.btn(514,369,232,"Save targets",function()
        local out={}
        for _,k in ipairs({"budget","daily","weekly"}) do
            if d[k]==nil then out[k]=g[k] elseif A.trim(d[k])~="" then
                out[k]=A.money(d[k]) if not out[k] then V.say("Use an amount such as 30g.") return end
            end
        end
        out.eta=tonumber(d.eta or g.eta or 5)
        if not A.int(out.eta,1,999) then V.say("Use 1-999 minutes.") return end
        A.db.goals7=out V.go("Sales7")
    end,true)
end
pages.Sales7=function()
    local g=A.db.goals7
    local today,week=A.totals()
    V.header("Sales   /   "..X.money(today).." today   /   "..X.money(week).." in 7 days","Targets   /   "..(g.daily and X.money(g.daily) or "Unset").." daily   /   "..(g.weekly and X.money(g.weekly) or "Unset").." weekly     /     "..Y.budget(0))
    local list=Y.best()
    local first,last=V.pager(608,369,#list,5)
    if #list==0 then P.empty("No recent demand","Record a sale or observe a request to see your top products and next week's estimated shortage.") end
    for i=first,last do
        local r=list[i]
        local y=P.row(i,first,{key=r.key,qty=r.sold},"Rank "..i.."   /   "..r.want.." requested")
        V.text(348,y,230,52,"Restock ~"..r.need,"gold")
        V.btn(586,y+10,145,"Review",function() P.browse(r.key) end)
    end
    desk() link(142,369,135,"Set targets","Goals7") link(290,369,141,"Expenses","Expenses") link(441,369,146,"Profit","Business")
    V.say("Units sold in seven days minus unlocked stock. Forecasts depend on the last 100 recorded exchanges.","dim")
end
pages.Line7=function()
    V.header("Customer queue","Wait estimates assume one customer at a time. Approve the individual request in Orders.")
    local list={}
    for _,o in ipairs(A.s.localOffers) do
        for _,e in ipairs(A.s.waiting[o.id] or {}) do list[#list+1]={o=o,e=e} end
    end
    table.sort(list,function(a,b) return (a.e.at or 0)<(b.e.at or 0) end)
    if #list==0 then P.empty("No waiting buyers","Live buyer requests will appear in order of arrival.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local v=list[i] local y=P.row(i,first,v.o.out,v.e.name)
        V.text(345,y,220,51,"~"..((i-1+(A.s.pin and 1 or 0))*(A.db.goals7.eta or 5)).." min","aqua")
        link(562,y+11,172,"Open orders","Requests")
    end
    desk() link(144,369,154,"Set wait time","Goals7")
end
pages.Honours7=function()
    V.header("Merchant achievements","Local, cosmetic milestones from retained history. A confirmation means both players recorded the trade.")
    for i,r in ipairs(Y.awards()) do
        local y=60+(i-1)*42
        local met=r[2]>=r[3]
        V.bar(0,y,746,39,met and "base" or "deep")
        V.text(12,y,256,39,r[1],met and "gold" or "text")
        V.text(275,y,352,39,r[2].." / "..r[3].."   "..r[4],"dim")
        V.small(638,y+10,99,met and "Earned" or "Locked",met and "green" or "dim")
    end
    desk() link(146,369,156,"Specialisation","Brand7") link(315,369,175,"History","ProofLog")
end
pages.Brand7=function(d)
    local p=A.db.prefs7
    local style=d.style or p.style or 1
    V.header("Storefront banner","Your title is cosmetic. Publish your storefront again to show changes. Discounts apply to new catalogue quotes.")
    V.inset(0,61,746,99,"gold") V.image((style-1)%3+1,12,69,80)
    V.text(108,68,611,42,A.db.shop6.title or A.me(),"gold","GameFontNormalHuge")
    field(492,78,240,"CUSTOM BADGE   /   SHARED",d.badge or p.badge,function(t) d.badge=t end,18)
    V.text(109,113,367,32,Y.styles[style],"aqua","GameFontNormalLarge")
    for i,n in ipairs(Y.styles) do
        V.btn(((i-1)%3)*251,174+math.floor((i-1)/3)*37,240,n,function() d.style=i A.refresh() end,i==style)
    end
    field(0,257,231,"PROMOTION %",d.promo or p.promo or 0,function(v) d.promo=v end,2)
    field(246,257,231,"RUN FOR MINUTES",d.mins or 30,function(v) d.mins=v end,4)
    field(492,257,254,"RETURN CUSTOMER %",d.loyalty or p.loyalty or 0,function(v) d.loyalty=v end,2)
    V.small(0,322,742,"New quotes only. Return customers require a private quote and a sale in recent history.","aqua")
    desk() link(138,369,140,"My shop","MyShop6") link(287,369,146,"Catalogue","Products7")
    V.btn(445,369,301,"Save & start promotion",function()
        local promo,mins,loyalty=tonumber(d.promo or p.promo or 0),tonumber(d.mins or 30),tonumber(d.loyalty or p.loyalty or 0)
        if not A.int(promo,0,90) or not A.int(loyalty,0,90) or not A.int(mins,1,1440) then V.say("Use 0-90% and 1-1440 minutes.") return end
        local badge=A.trim(d.badge or p.badge)
        if not X.validText(badge,18) then V.say("Use a short plain-text badge.") return end
        p.badge=badge
        p.style=style p.promo=promo p.untilTime=A.now()+mins*60 p.loyalty=loyalty V.go("Products7")
    end,true)
end
local function quote(rows,off) V.sub("Quote7",{rows=rows,off=off or 0,scope="Realm"}) end
pages.Products7=function(d)
    V.header("Product catalogue","Permanent product settings. Saving the same item again updates its price. Bundles use saved shopping lists.")
    field(0,55,233,"ITEM LINK OR ID",d.item,function(v) d.item=v end,512)
    field(245,55,116,"UNITS",d.qty or 1,function(v) d.qty=v end,5)
    field(375,55,181,"PER UNIT",d.unit,function(v) d.unit=v end,24)
    V.btn(570,76,176,"Save product",function()
        local ok,e=Y.catalog(d.item,tonumber(d.qty or 1),A.money(d.unit))
        if ok then V.go("Products7") else V.say(e) end
    end,true)
    local list=A.db.catalog7
    if #list==0 then P.empty("Start with a product","Save a price even if stock is empty. When ready, review availability and discounts before listing.") end
    local first,last=V.pager(608,369,#list,4)
    for i=first,last do
        local r=list[i] local y=P.row(i,first,r,A.amount(r.unit).." each",121)
        V.btn(345,y+11,117,"Edit",function() d.item=r.key d.qty=r.qty d.unit=A.amount(r.unit) A.refresh() end)
        V.btn(472,y+11,118,d.del==r and "Confirm" or "Remove",function() if d.del==r then table.remove(list,i) else d.del=r end A.refresh() end)
        V.btn(600,y+11,135,"Quote",function() quote({r}) end)
    end
    desk() link(139,369,119,"Bundles","Packs7") link(269,369,154,"Brand & offers","Brand7") link(433,369,156,"My shop","MyShop6")
end
pages.Packs7=function(d)
    V.header("Product bundles","Save a named shopping list with 2-6 catalogue items. Each product is a separate discounted lot.")
    local lists=A.db.shopping
    local l=lists[d.i or 1]
    V.btn(0,73,316,l and l.name or "Create a list",function()
        if not l then V.go("Wishes") else d.i=(d.i or 1)%#lists+1 A.refresh() end
    end)
    field(332,52,153,"BUNDLE % OFF",d.off or 0,function(v) d.off=v end,2)
    V.btn(496,73,250,"Create from list",function()
        if not l then V.say("Save a shopping list first.") return end
        local ok,err=Y.pack(l.name,l.rows,tonumber(d.off or 0))
        if ok then V.go("Packs7") else V.say(err) end
    end,true)
    local list=A.db.packs7
    local first,last=V.pager(608,369,#list,4)
    for i=first,last do
        local r=list[i] local y=120+(i-first)*57
        V.bar(0,y,746,54,"base") V.text(10,y,414,23,r.name.."   /   "..r.cut.."% off","gold")
        V.small(10,y+26,415,A.list(r.rows))
        V.btn(453,y+11,130,d.del==r and "Confirm" or "Remove",function() if d.del==r then table.remove(list,i) else d.del=r end A.refresh() end)
        V.btn(594,y+11,138,"Quote",function() quote(r.rows,r.cut) end)
    end
    link(0,369,148,"Products","Products7") link(162,369,162,"Shopping lists","Wishes")
end
pages.Quote7=function(d)
    V.header("Review catalogue prices","Discount order   /   Bundle, promotion, guild, returning customer. Each listing stays at its published price.")
    V.returnButton(d)
    V.btn(0,71,188,d.scope,function()
        d.scope=({Realm="Guild",Guild="One player",["One player"]="Realm"})[d.scope] d.t=nil A.refresh()
    end)
    if d.scope=="One player" then field(203,50,323,"CUSTOMER",d.who,function(v) d.who=v d.t=nil end,96) end
    V.btn(541,71,205,"Calculate",function()
        local err
        d.t,err=Y.quote(d.rows,d.off,d.scope,d.who) A.refresh() if not d.t then V.say(err) end
    end)
    if d.t then
        for i,o in ipairs(d.t.lots) do
            local y=111+(i-1)*40 V.icon(0,y,o.out,35) V.colourItem(43,y,433,34,o.out)
            V.text(501,y,225,34,A.amount(o.fee),"gold")
        end
        V.small(114,376,378,d.t.terms.."    Total "..A.amount(d.t.total),"aqua")
        V.btn(494,369,252,"List   /   "..d.scope,function()
            local ok,e=Y.sell(d.rows,d.off,d.scope,d.who,d.t)
            if ok then V.go("My stock") else V.say(e) end
        end,true)
    end
end
