local _,A=...
local V=A.V
local pages=V.pages
local N=A.net
local R=N.realm
local function network()
    V.go("Network",{tab="Settings",back="Find gear"})
end
local function reach()
    return R.enabled() and R.status() or N.status()
end
local function refresh()
    R.clicked() A.discover(true)
    V.query="" V.go("Find gear")
    V.say(N.active() and ("Listening for listings   /   "..reach()..". Only active listings appear.") or
        "Check Settings for market access. Private deals work offline.",N.active() and "aqua" or "alert")
end
local function route(o,d)
    if d.compare then
        if d.compare==o then V.say("Choose a second offer.") return end
        V.go("Compare",{tab="Find gear",a=d.compare,b=o,values={}})
    else V.showOffer(o,"Find gear") end
end
pages["Find gear"]=function(d)
    local function search()
        A.plus.recent(V.query)
        V.offset=1 A.refresh()
    end
    V.small(0,0,736,(A.s.filters.job and A.s.filters.job>1 and A.jobs[A.s.filters.job] or "Find an item or seller").."    /    "..reach(),"gold")
    local box=V.input(0,21,324,V.query,function(t) V.query=t d.typing=true end,search,512)
    A.six.searchBox(box,d,search)
    V.btn(332,21,76,"Search",search)
    V.btn(415,21,63,"Clear",function() V.query="" A.s.filters={} search() end)
    V.btn(486,21,114,"Private deal",function() V.edit(false) end)
    V.btn(608,21,138,"Refresh market",refresh,true)
    local list=d.compare and A.rank(A.search(V.query or ""),true) or A.filtered(V.query)
    if d.compare then
        V.text(0,59,590,26,"Choose an alternative to "..A.title(d.compare.out).." from "..d.compare.seller..".","aqua")
        V.btn(616,59,130,"Exit compare",function() V.go("Find gear") end,false,25)
    else
        V.btn(0,58,134,next(A.s.filters) and "Filters active" or "Filters",V.filters,next(A.s.filters),27)
        V.browseControls()
        V.btn(470,58,129,"Materials",function() V.materials("Find gear") end,false,27)
        V.btn(608,58,138,"Basket  /  "..#A.s.cart,function() A.seven.toggle("Cart") end,false,27)
    end
    if not d.compare then A.plus.bar() end
    if #list==0 then
        V.inset(0,108,746,196,"aqua")
        V.image(1,32,156,97)
        V.text(153,135,570,38,"No current offers match this search.","gold","GameFontNormalLarge")
        V.text(153,179,560,49,"Try another name or clear the search. Listings update while the market is open.","text")
        V.btn(153,248,165,"Show all offers",function() V.query="" A.s.filters={} search() end)
        return
    end
    V.browseRows(list,d,route)
end
pages.Details=function(d)
    local o=d.o
    local fit=V.details(o,false)
    local active=A.available(o,A.now()) or o.status=="Private"
    local mine=A.s.pin and A.s.pin.source==o
    local waiting=N.pending and N.pending.o==o
    local help=o.status=="Private" and "Private checklist. Confirm the terms with the seller." or
        mine and "Your terms are pinned. Check the player and every item in the game trade window." or
        waiting and o.progress or active and "Request this lot. The seller must approve before the item is reserved." or
        "This listing has closed or changed. Check the live market for fresh stock."
    local rate=o.live and A.six.rating(o)
    if active and o.repost7 then
        help="Repeated listings in one minute. Extra samples were excluded. Verify this price with another seller."
    elseif active and o.duplicate6 then
        help="Multiple lots from this seller match this variant. Confirm availability before requesting."
    elseif rate and rate.risk and active then
        help="Unusual total compared with "..rate.kind..". Check the lot size, variants and fee before requesting."
    end
    if A.plus.lot(o) and not waiting then
        V.btn(0,287,138,"Negotiate",function() A.seven.edit(o) end)
        V.btn(147,287,143,"Checkout",function() V.go("Checkout7",{o=o}) end,true)
        V.btn(299,287,142,"Craft or buy",function() V.sub("Value7",{o=o}) end)
        if o.repost7 or o.duplicate6 or rate and rate.risk then V.say(help,"alert") end
    else V.text(0,280,o.live and 442 or 740,44,help,"dim") end
    if o.live and d.tab~="Requests" then
        if not active then V.btn(574,369,172,"Find another",function() A.plus.browse(o.out.key) end)
        else V.btn(574,369,172,"Price trends",function() V.sub("Graph6",{key=o.out.key}) end) end
    end
    if o.live then
        V.btn(451,287,126,"Preview",function() V.sub("Equipment",{row=o.out}) end)
        V.btn(587,287,159,"Add to cart",function()
            local ok,why=A.plus.add(o)
            if ok then V.go("Cart") else V.say(why) end
        end)
    end
    V.btn(0,328,100,"Back",function() V.go(d.back or d.tab) end)
    if o.status=="Private" then
        V.btn(110,328,145,"Counteroffer",function() V.edit(false,o) end)
        if fit~="Does not fit one trade" then V.btn(574,328,172,"Pin agreed terms",function() V.pin(o,false) end,true) end
    elseif waiting then
        V.btn(574,328,172,"Cancel request",function() N.cancel() V.go("Requests") end)
    elseif mine then
        V.btn(574,328,172,"View reservation",function() V.go("Requests") end,true)
    elseif active and fit~="Does not fit one trade" and o.status=="Available" then
        V.btn(574,328,172,"Request trade",function()
            local ok,err=N.request(o)
            if ok then V.go("Requests") else V.say(err) end
        end,true)
    end
    if not o.live then V.btn(265,328,163,"Materials first?",function() V.go("Separate",{o=o,tab="Requests"}) end) end
    if active then V.btn(0,369,160,"Compare offers",function() V.go("Find gear",{compare=o}) end) end
    V.btn(169,369,128,"Price check",function() V.pricing(o,false) end)
    V.btn(305,369,120,A.db.watch[o.out.key] and "Unwatch" or "Watch item",function() V.watch(o.out.key) end)
    V.btn(433,369,131,"Seller profile",function() V.profile(o.seller) end)
    if o.live then
        V.btn(328,328,148,"Price alert",function() V.alertFor(o.out.key) end)
        V.btn(486,328,78,"Report",function() V.discord("trade") end)
    end
    if o.live and #o.mats>0 then
        V.materialButton(o,110,328,207)
    end
    if d.tab=="Requests" and not waiting and not (mine and o.ticket) then
        V.btn(574,369,172,"Dismiss request",function() V.dismiss(o) end)
    end
end
function V.dismiss(o)
    if A.s.pin and A.s.pin.source==o then A.unpin() end
    for i,r in ipairs(A.s.requests) do if r==o then table.remove(A.s.requests,i) break end end
    V.go("Requests")
end
pages.Separate=function(d)
    V.header("A separate handover","This requires a separate handover. AetherExchange cannot check it as a single trade.")
    A.request(d.o)
    if A.s.pin and A.s.pin.source==d.o then A.unpin() end
    V.text(0,74,739,150,A.list(d.o.mats),"text")
    V.text(0,244,740,50,"Keep this list for reference. Do not give materials in advance.","alert")
    V.btn(0,369,160,"Dismiss request",function() V.dismiss(d.o) end)
    V.btn(553,369,193,"Return to search",function() V.go("Find gear") end,true)
end
local function estimate(key)
    local api=Auctionator and Auctionator.API and Auctionator.API.v1
    if not api then return end
    local value
    if key:find(":",1,true) then
        local item=A.resolve(key)
        if item and item.link then value=A.call(api.GetAuctionPriceByItemLink,"AetherExchange",item.link) end
    else
        value=A.call(api.GetAuctionPriceByItemID,"AetherExchange",tonumber(key))
    end
    if not (issecretvalue and issecretvalue(value)) and A.int(value,1,A.MAX) then return value end
end
A.estimate=estimate
local function qty(o,key)
    for _,m in ipairs(o.mats) do if m.key==key then return m.qty end end
    return 0
end
local function change(n)
    return n==0 and "same cost" or (A.amount(math.abs(n))..(n>0 and " more" or " less"))
end
pages.Compare=function(d)
    local a,b=d.a,d.b
    if (a.status~="Private" and not A.available(a,A.now())) or (b.status~="Private" and not A.available(b,A.now())) then
        V.header("Listing changed","Return to the market to compare current stock.") V.back("Find gear") return
    end
    local prices=A.copy(A.s.prices)
    if not d.estimates then
        d.estimates={}
        local _,keys,delta=A.difference(a,b,{})
        for _,k in ipairs(keys) do
            if delta[k]~=0 and not prices[k] then d.estimates[k]=estimate(k) end
        end
    end
    for k,v in pairs(d.estimates) do if not prices[k] and d.values[k]==nil then prices[k]=v end end
    if next(d.estimates) then V.say("Estimated unit prices from Auctionator. Check or edit them, then choose Update prices.","aqua") end
    local total,keys,_,problem=A.difference(a,b,prices)
    V.small(0,0,292,"MATERIAL     /     PER OFFER","gold")
    for i,o in ipairs({a,b}) do
        local x=294+(i-1)*144
        V.small(x,0,143,(i==1 and "A   " or "B   ")..o.seller,"aqua")
        V.text(x,21,140,38,A.showItem(o.out))
        V.text(x,61,142,23,A.amount(o.fee),"gold")
        local _,p,fit=V.limit(o,false)
        V.small(x,88,140,p.slots.." stacks  /  "..(fit=="Fits by stack count" and "fits" or "check"),fit=="Fits by stack count" and "dim" or "alert")
    end
    V.text(0,22,280,42,"B fee vs A    "..change(b.fee-a.fee),"aqua")
    V.small(0,82,280,"QUANTITY    /    MISSING IN BAGS","gold")
    V.small(586,82,156,"VALUE EACH  (e.g. 3g)","gold")
    local first,last=V.pager(608,299,#keys,5)
    local bags=A.bags()
    for i=first,last do
        local y=111+(i-first)*36
        local key=keys[i]
        local row={key=key}
        V.icon(0,y,row,28)
        V.text(37,y,250,30,A.title(row))
        for j,o in ipairs({a,b}) do
            local q=qty(o,key)
            local have=bags and (bags[key] and bags[key].count or (not bags.unknown and 0 or nil))
            local missing=have and math.max(0,q-have)
            V.text(294+(j-1)*144,y,130,30,q.."   /   "..(missing or "?"),missing and missing>0 and "alert" or "text")
        end
        V.input(586,y,157,d.values[key] or (prices[key] and A.amount(prices[key])),function(t) d.values[key]=t end)
    end
    local same=a.out.key==b.out.key and a.out.qty==b.out.qty
    V.text(0,298,596,43,not same and "Different output or quantity. Check the variants." or
        (problem or (total==0 and "Both offers cost the same at these prices.") or
        (total and ("B costs "..change(total).." including the material difference.") or "Price the differing materials or compare quantities only.")),"gold")
    V.btn(0,369,115,"Choose A",function() V.showOffer(a) end)
    V.btn(124,369,115,"Choose B",function() V.showOffer(b) end)
    V.btn(250,369,190,"Seller comparison",function() V.sub("Sellers") end)
    V.btn(580,369,166,"Update prices",function()
        for k,v in pairs(d.values) do
            if A.trim(v)~="" and not A.money(v) then V.say("Use 3g, 40s or 1c for the value per item.") return end
        end
        for k,v in pairs(d.values) do A.s.prices[k]=A.money(v) end
        A.refresh()
    end,true)
end
