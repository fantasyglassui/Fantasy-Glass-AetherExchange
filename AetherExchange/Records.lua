local _,A=...
local V=A.V
local pages=V.pages
pages.Requests=function()
    local s=A.s
    if s.pending then
        local p=s.pending
        V.header("How did the trade end?","The trade closed without a verified result. Only mark it completed if you received the agreed exchange.")
        V.text(0,64,742,61,A.showItem(p.terms.out).."   /   "..A.amount(p.terms.fee).."   /   "..p.partner,"gold")
        V.text(0,126,740,75,A.list(p.terms.mats),"text")
        V.text(0,222,742,65,"A completed live trade can share confirmation with this partner if enabled in People. Only mark Completed after checking what you received.","dim")
        for i,result in ipairs({"Unresolved","Cancelled","Completed"}) do
            V.btn((i-1)*251,353,241,result,function()
                A.outcome(result)
                if s.restock and p.selling and result=="Completed" then V.go("Restock",{tab="My stock"})
                else V.go("Requests") end
            end)
        end
        return
    end
    V.header("Orders")
    V.btn(134,0,176,"Quotes & queue",function() V.go("Queue") end)
    V.btn(318,0,150,"Crafting orders",function() V.go("Board",{tab="Requests"}) end,true)
    V.btn(476,0,112,"Materials",function() V.materials("Requests") end)
    V.btn(596,0,150,"Private deal",function() V.edit(false) end)
    local N=A.net
    local p=s.pin
    if p then
        V.bar(0,41,746,77,"base")
        V.text(10,43,523,27,"Pinned   /   "..p.partner.."   /   "..A.showItem(p.terms.out),"aqua")
        V.text(10,73,290,30,A.amount(p.terms.fee).."    /    r"..p.terms.rev)
        if p.terms.untilTime then V.timer(283,79,237,p.terms) end
        V.btn(530,60,94,"Review",function()
            if p.selling then V.stockView(p.source) else V.showOffer(p.source,"Requests") end
        end)
        V.btn(632,60,104,p.source.ticket and "Release" or "Unpin",function() N.stop(p) A.refresh() end)
    else
        V.text(0,45,740,57,"Seller approval reserves one lot and pins both checklists for up to five minutes.","dim")
    end
    local records={}
    for _,o in ipairs(s.localOffers) do
        for _,entry in ipairs(s.waiting[o.id] or {}) do
            if entry.ticket then records[#records+1]={o=o,entry=entry} end
        end
    end
    for _,o in ipairs(s.requests) do
        if not p or p.source~=o then records[#records+1]={o=o} end
    end
    if #records==0 and p then
        local t=p.terms
        local materials=A.list(t.mats)
        local payment=A.amount(t.fee)
        if #t.mats>0 then payment=materials..(t.fee>0 and (" + "..payment) or "") end
        local out=A.showItem(t.out)
        for i,box in ipairs({{"You give",p.selling and out or payment,"gold"},{"You receive",p.selling and payment or out,"aqua"}}) do
            local x=(i-1)*379
            V.inset(x,136,367,143,box[3])
            V.text(x+16,149,330,26,box[1],box[3],"GameFontNormalLarge")
            V.text(x+16,180,330,85,box[2])
        end
        local summary,plan,fit=V.limit(t,p.selling)
        V.text(0,291,746,41,summary,(fit~="Fits by stack count" or plan.short) and "alert" or "aqua")
        V.text(0,341,746,51,"Use Review for every item and quantity. Complete the exchange in one trade and record the outcome here.","dim")
    elseif #records==0 and not p then
        V.inset(0,132,746,190,"aqua")
        V.image(2,35,166,106)
        V.text(170,158,545,34,"No requests yet","gold","GameFontNormalLarge")
        V.text(170,197,546,57,"Open a listing and choose Request trade. Buyers interested in your stock will appear here.")
        V.btn(170,266,175,"Browse market",function() V.go("Find gear") end,true)
    end
    if p then
        V.say(p.selling and p.source.ticket and not p.source.ack and "Waiting for buyer receipt. Check this before trading." or
            "Meet the other player, open the normal trade and verify both sides.","aqua")
    end
    local first,last=V.pager(608,369,#records,4)
    for i=first,last do
        local o,entry=records[i].o,records[i].entry
        local y=129+57*(i-first)
        V.bar(0,y,746,54,"deep")
        V.icon(6,y+8,o.out,37)
        V.text(50,y+1,317,27,A.showItem(o.out))
        V.small(50,y+27,315,(entry and entry.name or o.seller).."    /    "..A.amount(o.fee))
        if entry then
            V.btn(369,y+12,107,"Review",function() V.stockView(o) end)
            V.btn(484,y+12,115,"Decline",function() N.decline(o,entry) A.refresh() end)
            V.btn(607,y+12,130,"Approve",function()
                local ok,err=N.approve(o,entry)
                A.refresh()
                if not ok then V.say(err) end
            end,true)
        else
            local waiting=N.pending and N.pending.o==o
            V.text(373,y+1,waiting and 174 or 231,26,o.progress or o.status,"aqua")
            if A.available(o,A.now()) then V.timer(373,y+26,205,o) end
            if waiting then V.btn(547,y+12,85,"Cancel",function() N.cancel() A.refresh() end) end
            V.btn(640,y+12,97,"Details",function() V.showOffer(o,"Requests") end)
        end
    end
end
pages.Restock=function()
    local t=A.s.restock
    if not t then V.back("My stock") return end
    V.header("Make another "..A.title(t.out),"Self-reported receipt. Compare replacement materials with your current bags before crafting.")
    local plan=A.plan(t.mats,A.bags())
    V.small(0,69,370,"REPORTED RECEIVED","gold")
    V.small(375,69,190,"NOW IN BAGS","gold")
    V.small(577,69,150,"STILL NEEDED","gold")
    local first,last=V.pager(608,299,#plan.lines,5)
    for i=first,last do
        local l=plan.lines[i]
        local y=95+39*(i-first)
        V.icon(0,y,l.row,29)
        V.text(41,y,321,28,A.showItem(l.row))
        V.text(375,y,173,28,tostring(l.have or "?"))
        V.text(577,y,145,28,tostring(l.missing or "?"),l.missing==0 and "aqua" or "alert")
    end
    V.text(0,294,590,49,"Fee income   "..A.amount(t.fee)..". Income excludes material values and does not measure profit.","gold")
    V.back("My stock")
    V.btn(515,369,231,"Prepare a new draft",function() V.edit(true,t,true) end,true)
end
pages.History=function(d)
    d.tab="Analytics"
    V.header("Private history","Sales income   "..A.amount(A.income()).."    /    Self-reported fees only. This does not measure profit.")
    local list=A.db.history
    if #list==0 then V.text(0,90,744,39,A.db.keepHistory and "No recorded outcomes." or "History is turned off in Settings.","dim") end
    local first,last=V.pager(608,328,#list,6)
    for i=first,last do
        local h=list[i]
        local y=62+43*(i-first)
        V.bar(0,y,746,40,"base")
        V.small(7,y+10,105,date("%Y-%m-%d",h.date))
        V.text(112,y,227,40,A.showItem({key=h.item,qty=h.quantity}))
        V.text(344,y,125,40,A.amount(h.fee),"gold")
        V.small(470,y+10,273,h.outcome,"aqua")
    end
    if A.s.restock then V.btn(0,369,203,"Last sale materials",function() V.go("Restock",{tab="History"}) end) end
    V.btn(570,369,176,d.clear and "Confirm clear" or "Clear history",function()
        if not d.clear then d.clear=true A.refresh() return end
        A.clearLedger() A.s.restock=nil V.go("History")
    end)
end
pages.Settings=function()
    V.btn(566,0,180,"Discord report",function() V.discord() end,false,26)
    V.header("Character settings","/aex opens this window.  /aex reset restores the default rim position and recentres the window.")
    local b=A.launcher
    local owned=b and b:GetParent()~=Minimap
    V.text(0,68,498,44,owned and "The tray owns this icon. Rim visibility applies on the minimap." or "Show the launcher on the minimap rim.","aqua")
    V.btn(516,76,230,A.db.hideRim and "Show rim icon" or "Hide rim icon",function()
        -- A hidden button collected during login still needs a recovery path.
        if owned then V.say("The collector controls visibility. Use the rim option with collection off.") return end
        A.db.hideRim=not A.db.hideRim A.syncLauncher() A.refresh()
    end)
    V.text(0,125,502,57,"Save the last 100 outcomes and running sales totals on this character.","dim")
    V.btn(516,136,230,A.db.keepHistory and "Turn off history" or "Turn on history",function()
        A.db.keepHistory=not A.db.keepHistory A.seven.mark(true) A.db.recovery6=nil A.s.confirmations={} A.refresh()
    end)
    V.bar(0,199,746,1,"border")
    V.text(0,212,355,35,A.net.realm.enabled() and A.net.realm.status() or A.net.status(),"aqua","GameFontNormal")
    V.btn(365,214,140,"Network",function() V.go("Network",{tab="Settings",back="Settings"}) end)
    V.btn(516,214,230,A.db.offline and "Resume market" or "Pause market",function()
        local ok,err=A.net.pause()
        if ok then A.refresh() else V.say(err) end
    end)
    V.small(0,251,744,"Realm uses one temporary channel. Buyers and sellers share published lots, orders and optional profiles.")
    V.text(0,278,746,34,"Trade review    /    "..A.reviewMode(),"gold","GameFontNormalLarge")
    V.btn(0,320,174,"Notifications",function() V.go("Alerts",{tab="Settings"}) end)
    V.btn(183,320,174,"Appearance",function() V.go("Looks",{tab="Settings"}) end)
    V.btn(366,320,174,"My profile",function() V.profile(A.me(),true) end)
    V.btn(549,320,197,"Market data",function() V.go("Data",{tab="Settings"}) end)
    local version,build,_,toc=GetBuildInfo()
    V.small(0,367,741,"AetherExchange 7.0.0    /    "..(A.window.aexTheme and "Fantasy Glass UI" or "Standalone glass").."    /    "..tostring(version).." ("..tostring(build)..")    /    "..tostring(toc).."    /    "..GetLocale(),"aqua")
end

pages.Network=function(d)
    local N=A.net
    local R=N.realm
    local n,m=R.count()
    V.btn(560,0,186,"Diagnostics",function() V.sub("Diagnostics") end)
    V.header("Realm network","AetherExchange 7.0.0    /    "..(R.enabled() and R.state or A.db.offline and "Market paused" or "Realm off"))
    local cards={{"Connected players",n},{"Realm listings",m},{"My Realm lots",0}}
    for _,o in ipairs(A.s.localOffers) do
        if o.route and o.route.REALM and A.available(o,A.now()) then cards[3][2]=cards[3][2]+1 end
    end
    for i,card in ipairs(cards) do
        local x=252*(i-1)
        V.inset(x,68,240,93,i==2 and "gold" or "aqua")
        V.center(x+4,77,232,38,tostring(card[2]),i==2 and "gold" or "aqua","GameFontNormalHuge")
        V.center(x+4,116,232,32,card[1],"text")
    end
    V.text(0,177,744,32,"How players connect","gold","GameFontNormalLarge")
    V.text(0,211,741,58,"AetherXNet uses one temporary channel slot to find players. Only responding add-ons count as connected. Listings and orders come directly from their owners.","text")
    local msg=A.db.offline and "Resume the market in Settings to connect. Saved drafts stay private." or
        not N.active() and "Add-on messaging is unavailable. Private deals still work." or
        not R.enabled() and "Enable Realm to discover other players. Your saved drafts stay private." or
        n==0 and "No other players have responded. Try Refresh market. A full channel list or separate server layers can limit discovery." or
        "New public lots default to Realm. For a smaller audience, choose Guild, Group or One player before listing."
    V.text(0,272,741,62,msg,"dim")
    V.btn(0,369,119,"Back",function() V.go(d.back or "Settings") end)
    V.btn(127,369,183,A.db.regular and "Standard traffic" or "Smart traffic",function()
        A.db.regular=not A.db.regular A.refresh()
        V.say(A.db.regular and "Standard discovery enabled." or "Smart traffic prioritizes active buyers and sellers.","aqua")
    end)
    V.btn(319,369,203,A.db.realmOff and "Enable Realm" or "Turn off Realm",function()
        local ok,err=R.toggle()
        if ok then A.refresh() else V.say(err) end
    end)
    V.btn(531,369,215,"Refresh market",function()
        if not R.enabled() then V.say("Enable the market and Realm sharing first.") return end
        R.clicked() A.discover(true) A.refresh()
    end,true)
    V.say("Other sharing options    /    "..N.status()..".   Reservations and buyer requests are direct.","dim")
end
