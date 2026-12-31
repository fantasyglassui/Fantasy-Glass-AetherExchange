local _,A=...
local X,P,N,V=A.six,A.plus,A.net,A.V
local pages,link=V.pages,P.link
for _,k in ipairs({"Auction6","Rounds6","Health6","Notify6","Replace6","Stores6","Store6","Deals6","Recovery6","Guild6"}) do A.livePages[k]=true end
function X.searchBox(box,d,search)
    local elapsed=0
    d.typing=nil
    box:SetScript("OnUpdate",function(self,dt)
        if not d.typing or V.data~=d then return end
        elapsed=elapsed+dt
        if elapsed<.13 then return end
        d.typing=nil V.offset=1
        local focused=A.call(self.HasFocus,self) or self.focused
        local cursor=A.call(self.GetCursorPosition,self)
        A.refresh()
        local other=V.fields[1]
        if focused and other then
            other:SetFocus() other:SetCursorPosition(cursor or #(V.query or ""))
        end
    end)
    box.aexNext=function()
        local o=A.filtered(V.query)[1]
        if o then V.query=A.title(o.out) d.typing=nil search() end
    end
    if V.query and V.query~="" then
        local list=A.filtered(V.query)
        if list[1] then V.say("Tab completes   /   "..A.title(list[1].out).."    /    "..#list.." matches","aqua") end
    end
end
local categories={{"All"},{"Trading","hold","request","proof"},{"Stock","stock","restock","favourite"},{"Prices","price"},{"Crafts","supply","order","matches"}}
pages.Notify6=function(d)
    V.header("Notification centre","Recent activity on this character. Choose a category or change which events alert you.")
    for i,g in ipairs(categories) do
        V.btn((i-1)*150,62,144,g[1],function() d.group=i V.offset=1 A.refresh() end,(d.group or 1)==i)
    end
    local list={}
    for _,r in ipairs(A.s.notices) do
        local show=not d.group or d.group==1
        for _,v in ipairs(categories[d.group or 1]) do if v==r.kind then show=true end end
        if show then list[#list+1]=r end
    end
    local first,last=V.pager(608,369,#list,5)
    if #list==0 then P.empty("Nothing new here","Price drops, requests and project alerts will appear here.") end
    for i=first,last do
        local y=103+(i-first)*51
        local r=list[i]
        V.bar(0,y,746,47,"base")
        V.small(9,y+13,105,(r.kind or "Market"):upper(),"gold")
        V.text(119,y,545,47,r.text)
        V.small(677,y+13,66,math.floor((A.now()-r.time)/60).."m ago")
    end
    link(0,369,109,"Home","Home") link(116,369,141,"Categories","Alerts") link(265,369,148,"Sounds","Sounds")
    V.btn(421,369,159,"Clear activity",function() A.s.notices={} A.refresh() end)
end
pages.Health6=function()
    local state=X.health()
    V.header("Realm connection",state.."    /    "..#N.queue.." queued    /    "..N.stats.failed.." failed    /    "..N.stats.held.." postponed")
    local list=N.realm.compatibility()
    V.small(0,61,735,"RESPONDING PLAYER                         CAPABILITIES                         LAST SEEN","gold")
    local first,last=V.pager(608,369,#list,6)
    if #list==0 then P.empty("No responding players",N.realm.state or "Open Network to review your audience and directory.") end
    for i=first,last do
        local y=86+(i-first)*44
        local p=list[i]
        V.bar(0,y,746,41,"base")
        V.text(11,y,271,40,p.name)
        V.text(296,y,181,40,p.kind,"aqua")
        V.text(498,y,121,40,p.age.."s")
        V.btn(606,y+5,132,"Manage",function() V.sub("Person",{who=p.name}) end)
    end
    link(0,369,117,"Home","Home")
    V.btn(128,369,172,"Check versions",function()
        A.s.inspect6=A.now()+45 A.refresh() V.say("Checking capability replies from connected quote clients.","aqua")
    end,true)
    V.btn(309,369,134,"Network",function() V.go("Network",{back="Health6"}) end)
    V.btn(452,369,142,"Diagnostics",function() V.sub("Diagnostics") end)
    V.say("4+ supports quotes. Use 7.0 peers for negotiations, meeting status and standing orders.","dim")
end
pages.Recovery6=function()
    local r,o=X.recoveries()
    V.header("Reservation recovery","Reconnect only by reviewing a new offer. Previous holds never resume automatically.")
    link(0,369,129,"Home","Home")
    if not r then P.empty("No eligible interrupted holds","History must be enabled. Finish current trades first. Blocked or offline partners and expired terms are excluded.") return end
    V.icon(1,76,r.out,52)
    V.text(70,70,607,31,A.showItem(r.out),"gold")
    V.text(70,101,607,28,r.partner.."    /    "..A.amount(r.fee).."    /    Hold #"..r.ticket)
    V.text(1,150,725,72,"Agreed materials    /    "..(#r.mats>0 and A.list(r.mats) or "None"))
    V.text(1,233,730,75,o and "Verify nothing changed hands before proceeding. Both players must approve a new hold." or
        "Waiting for the same seller, quantity, materials and fee. The seller must review their draft and offer the item again.","aqua")
    V.btn(142,369,180,"Forget reminder",function() A.db.recovery6=nil A.refresh() end)
    if o then
        V.btn(454,369,292,r.selling and "Review draft" or "Review fresh offer",function()
            local _,fresh=X.recoveries()
            if o~=fresh then A.refresh() return end
            if r.selling then V.edit(true,o) else V.showOffer(o,"Find gear","Recovery6") end
        end,true)
    end
end
pages.Replace6=function(d)
    V.header("Alternative offers","Only exact variants covering at least the missing quantity. Compare terms before replacing a lot.")
    local missing={}
    for _,e in ipairs(A.s.cart) do if not P.get(e) then missing[#missing+1]=e end end
    V.returnButton(d)
    if #missing==0 then P.empty("No unavailable lots","The cart has no changed or missing listings.") return end
    for i,item in ipairs(missing) do if d.preferred==item then d.i=i d.preferred=nil end end
    local e=missing[d.i or 1] or missing[1]
    V.text(0,60,565,33,A.showItem(e.out).."   /   was "..A.amount(e.fee).." from "..e.seller,"gold")
    V.btn(570,62,176,"Next missing lot",function() d.i=(d.i or 1)%#missing+1 V.offset=1 A.refresh() end)
    local list=X.replacements(e)
    if #list==0 then P.empty("No alternative found","Check again when more sellers connect.") end
    local first,last=V.pager(608,369,#list,4)
    for i=first,last do
        local t=list[i]
        local y=P.row(i,first,t.o.out,t.o.seller,105)
        V.text(354,y,155,52,X.money(t.cost),"gold")
        V.btn(510,y+10,102,"Review",function() V.showOffer(t.o,"Find gear","Cart") end)
        V.btn(623,y+10,117,"Replace",function()
            if P.get(e) or not P.get(t.entry) then A.refresh() return end
            for j,v in ipairs(A.s.cart) do
                if v==e then A.s.cart[j]=t.entry V.go("Cart") return end
            end
        end,true)
    end
end
pages.Rounds6=function()
    V.header("Reverse auctions","Bid against a fixed item and materials. The buyer chooses a winner after the deadline.")
    V.btn(552,0,194,"Start auction",function() V.sub("NewRound6",{qty="1",minutes=2,sealed=true}) end,true)
    local list={}
    if A.s.round6 then table.insert(list,A.s.round6) end
    for _,o in pairs(A.s.bids6) do list[#list+1]=o end
    if #list==0 then P.empty("No auctions yet","Start a timed Realm request. Other 6.0+ users can offer a fee up to your budget.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local o=list[i]
        local y=P.row(i,first,o.out,(o==A.s.round6 and "You" or o.seller).."   /   "..A.amount(o.fee))
        local left=math.max(0,o.auction-A.now())
        V.text(354,y,208,53,(o.sealed and "Private" or "Open").."    /    "..(left==0 and "Closed" or left.."s"),"gold")
        V.btn(575,y+10,161,"View bids",function() V.sub("Auction6",{o=o}) end)
    end
    link(0,369,121,"Home","Home") link(129,369,180,"Quotes & queue","Queue")
end
pages.NewRound6=function(d)
    V.header("New reverse auction","One Realm auction at a time. All bids share your output and materials. Review results within 15 minutes.")
    X.field(0,66,370,"ITEM LINK OR ID",d.item,function(t) d.item=t d.template=nil end)
    X.field(381,66,102,"QUANTITY",d.qty,function(t) d.qty=t d.template=nil end,5)
    X.field(495,66,251,"MAXIMUM FEE",d.fee,function(t) d.fee=t end,24)
    V.btn(0,140,226,"Bidding   /   "..X.durations[d.minutes].." min",function() d.minutes=d.minutes%4+1 A.refresh() end)
    V.btn(240,140,243,d.sealed and "Private bids" or "Open lowest fee",function() d.sealed=not d.sealed A.refresh() end)
    V.btn(495,140,251,"Cycle templates",function()
        local list=A.db.templates
        if #list==0 then V.say("Create a template for material terms first.") return end
        d.index=(d.index or 0)%#list+1
        local t=list[d.index]
        d.template=A.copy(t) d.item=t.out.key d.qty=tostring(t.out.qty) d.fee=A.amount(t.fee) A.refresh()
    end)
    V.text(0,188,737,65,d.sealed and "Only the buyer receives bid details." or "The lowest fee is visible to other bidders. The buyer alone sees the bidder names.","aqua")
    V.text(0,250,737,95,"Buyer materials    /    "..(d.template and #d.template.mats>0 and A.list(d.template.mats) or "None"))
    V.returnButton(d)
    V.btn(469,369,277,"Publish Realm auction",function()
        local r,err=A.row(d.item,tonumber(d.qty))
        if not r then V.say(err) return end
        local o,why=X.start(r,d.template and d.template.mats or {},A.money(d.fee or ""),X.durations[d.minutes],d.sealed)
        if o then V.go("Rounds6") else V.say(why) end
    end,true)
end
pages.Auction6=function(d)
    local o=d.o
    local mine=A.s.round6==o
    V.returnButton(d)
    if not mine and A.s.orders[A.ref(o)]~=o then V.header("Auction closed","Review active reservations in Quotes & queue.") return end
    local left=math.max(0,o.auction-A.now())
    V.header(A.showItem(o.out),o.seller.."    /    Maximum "..A.amount(o.fee).."    /    "..(o.sealed and "Private bids" or "Open lowest fee"))
    V.text(564,0,182,28,left>0 and left.."s remaining" or "Bidding closed","gold")
    local mats=A.valuation(o.mats)
    V.text(0,58,732,56,"Buyer materials    /    "..(#o.mats>0 and A.list(o.mats) or "None"),"dim")
    if mine then
        local list=X.bids(o)
        local first,last=V.pager(608,369,#list,4)
        if #list==0 then V.text(0,153,708,50,"No current bids. Check the queue for selected quotes.","dim") end
        for i=first,last do
            local q=list[i]
            local y=122+(i-first)*56
            V.bar(0,y,746,52,"base")
            V.text(12,y,220,51,q.other,"aqua")
            V.text(234,y,149,51,A.amount(q.fee))
            V.text(387,y,202,51,"Total "..X.money(mats and mats+q.fee),i==1 and "gold" or "text")
            if left==0 then V.btn(590,y+10,145,d.pick==q and "Confirm" or "Select",function()
                if d.pick~=q then d.pick=q A.refresh() return end
                local ok,err=A.jobs4.choose(q)
                if ok then V.go("Queue") else V.say(err) end
            end,i==1) end
        end
        V.btn(124,369,175,d.endIt and "Confirm cancel" or "Cancel auction",function()
            if not d.endIt then d.endIt=true A.refresh() else A.commissions.close(o) V.go("Rounds6") end
        end)
    else
        V.text(0,130,735,35,o.sealed and "Bid amounts are private." or "Current lowest fee    /    "..(o.low6 and A.amount(o.low6) or "No visible bid"),"gold")
        if left>0 then
            X.field(0,192,341,"YOUR FEE",d.fee,function(t) d.fee=t end,24)
            V.btn(358,213,182,"Submit bid",function()
                local q,why=A.jobs4.submit(o,A.money(d.fee or ""))
                if q then V.go("Queue") else V.say(why) end
            end,true)
            V.text(0,272,710,62,"To revise a bid, withdraw it in Quotes & queue and submit a new fee before bidding closes.","dim")
        end
    end
    link(315,369,203,"Quotes & queue","Queue")
end
