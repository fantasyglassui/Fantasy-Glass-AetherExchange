local _,A=...
local V,F,J,N=A.V,A.crafting,A.jobs4,A.net
local pages=V.pages
local function scope(o) return o.guild and "Guild only" or "Realm" end
local function work()
    V.go("Tools")
end
local function footer()
    V.btn(0,369,136,"Workbench",work)
end
local function go(name) return function() V.go(name) end end
local function empty(title,info)
    V.inset(0,102,746,197,"aqua")
    V.image(2,25,141,110)
    V.text(159,137,565,36,title,"gold","GameFontNormalLarge")
    V.text(159,178,560,84,info,"dim")
end
local function row(i,first,out,detail)
    local y=65+(i-first)*58
    V.bar(0,y,746,55,i%2==0 and "deep" or "base")
    V.icon(6,y+5,out,45)
    V.colourItem(60,y+4,304,24,out)
    V.small(60,y+29,305,detail,"aqua")
    return y
end
pages.Tools=function(d)
    V.header("Workbench","Crafting, schedules and personal records")
    A.plus.link(395,0,171,"Market tools","More",true)
    V.btn(576,0,170,"New buy order",function() V.newOrder() end,true)
    local tiles={
        {"Queue","Quotes & queue",#A.keys(A.s.contracts).." open quotes and jobs"},
        {"Guild","Guild board","Guild orders and stock"},
        {"Recipes","Recipe scanner",#A.keys(A.s.known).." learned outputs"},
        {"Templates","My templates",#A.db.templates.." saved listings"},
        {"Catalogue","Catalogues",#A.keys(A.s.services).." services on Realm"},
        {"Supply","Supply plans",#A.db.supply.." recurring orders"},
        {"Reports","Market report","Demand and price trends"},
        {"Receipts","My receipts",#A.db.receipts.." completed trades"},
        {"Account","My characters","Personal trading totals"}
    }
    for j,title in ipairs({"Crafting","Supply","Trading records"}) do
        local x=(j-1)*253
        V.inset(x,58,240,296,j==1 and "gold" or "aqua")
        V.image(j,x+12,69,51)
        V.text(x+73,77,160,36,title,"gold","GameFontNormalLarge")
        for k=1,3 do
            local v=tiles[(j-1)*3+k]
            local y=132+(k-1)*71
            V.btn(x+14,y,212,v[2],go(v[1]),k==1 and j==1,32)
            V.center(x+8,y+35,224,21,v[3],"dim","GameFontNormalSmall")
        end
    end
    if d.prior then V.returnButton(d) else V.back("Home") end
    V.btn(118,369,157,"Shopping list",function() V.materials("Tools") end)
    V.btn(287,369,151,"Diagnostics",function() V.sub("Diagnostics") end)
    V.btn(448,369,122,"Discord report",function() V.discord() end)
    V.btn(580,369,166,"Realm orders",function() V.go("Board",{tab="Requests"}) end)
end
pages.Queue=function(d)
    local list={}
    for _,q in pairs(A.s.contracts) do
        if not d.order or A.ref(d.order)==A.ref(q.o) then list[#list+1]=q end
    end
    table.sort(list,function(a,b)
        if a.reserved~=b.reserved then return a.reserved==true end
        if a.o.id~=b.o.id then return a.o.id>b.o.id end
        if a.fee~=b.fee then return a.fee<b.fee end
        return a.other<b.other
    end)
    V.header("Quotes & crafting queue","Reserved jobs first. Quotes for the same order are sorted by lowest fee.")
    if d.order then V.btn(568,0,178,"Show all jobs",go("Queue")) end
    if #list==0 then empty("No active quotes","Open a crafting order to send a quote. Buyers can choose one crafter before work starts. Keep all materials until handover.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local q=list[i]
        local y=row(i,first,q.o.out,(q.buying and "Crafter   " or "Buyer   ")..q.other)
        V.text(367,y+4,214,24,A.amount(q.fee),"gold")
        V.small(367,y+29,222,(q.received and q.stage=="Offered" and "Delivered" or q.stage).."   /   "..scope(q.o))
        V.btn(597,y+12,139,q.stage=="Received" and "Review quote" or "View job",function() V.sub("Job",{q=q}) end,q.stage=="Received")
    end
    footer()
    V.btn(148,369,143,"Orders",go("Requests"))
    V.btn(304,369,162,"Crafting orders",function() V.go("Board",{tab="Requests"}) end)
end
local function terms(o,fee)
    V.inset(0,0,746,74,"gold")
    V.icon(12,11,o.out,52)
    V.colourItem(77,7,390,29,o.out)
    V.small(77,39,405,scope(o).."    /    Buyer    "..o.seller,"aqua")
    V.text(483,9,249,24,"Fee   "..A.amount(fee or o.fee),"gold")
    V.small(483,39,247,"Maximum    "..A.amount(o.fee))
    V.small(0,82,710,"BUYER MATERIALS AT HANDOVER","gold")
    local first,last=V.pager(608,110,#o.mats,4)
    if #o.mats==0 then V.text(0,105,568,27,"Fee only","dim") end
    for i=first,last do
        local x,y=(i-first)%2*295,104+math.floor((i-first)/2)*32
        local r=o.mats[i]
        V.icon(x,y,r,28) V.text(x+36,y,253,28,A.showItem(r))
    end
end
pages.Quote=function(d)
    local o=d.o
    V.returnButton(d)
    terms(o)
    V.text(0,183,735,32,"Quote a fee for this exact order","gold","GameFontNormalLarge")
    V.input(0,231,217,d.fee or A.amount(o.fee),function(v) d.fee=v end)
    V.text(234,222,508,50,"Use 0 or a fee up to the buyer's maximum. Only the buyer receives this quote.","dim")
    V.text(0,282,738,60,"Wait until the queue shows Reserved before crafting. A reservation lasts up to 15 minutes. The buyer still needs to request your finished stock.","aqua")
    V.btn(523,369,223,"Submit quote",function()
        local q,err=J.submit(o,A.money(d.fee or A.amount(o.fee)))
        if q then V.go("Queue") else V.say(err) end
    end,true)
end
pages.Job=function(d)
    local q=d.q
    V.returnButton(d)
    if A.s.contracts[q.key]~=q then V.header("Job closed","Check Orders for a handover or return to the queue.") return end
    local o=q.o
    terms(o,q.fee)
    V.text(0,178,529,28,(q.buying and "Crafter    " or "Buyer    ")..q.other.."    /    "..q.stage,"gold","GameFontNormalLarge")
    V.timer(543,183,201,{untilTime=q.untilTime,checked=q.since,status="Held"})
    V.text(0,210,735,27,"Budget remaining    "..A.amount(o.fee-q.fee).."     /     "..(A.db.notes[q.other:lower()] or "No private note"),"dim")
    V.btn(116,369,136,d.cancel and "Confirm end" or "End quote",function()
        if not d.cancel then d.cancel=true d.choose=nil A.refresh() return end
        J.cancel(q) V.go("Queue")
    end)
    V.btn(262,369,130,"Private note",function() V.noteFor(q.other) end)
    if q.buying then
        if #o.mats>0 then V.materialButton(o,402,369,154,"order") end
        if q.stage=="Received" then
            V.text(0,249,729,76,"Choosing this crafter closes competing quotes after confirmation. Keep your materials and fee until the single trade for the finished item.","aqua")
            V.btn(566,369,180,d.choose and "Confirm choice" or "Choose crafter",function()
                if not d.choose then d.choose=true d.cancel=nil A.refresh() return end
                local ok,why=J.choose(q)
                if ok then V.go("Queue") else V.say(why) end
            end,true)
        else
            local ready
            for _,lot in ipairs(A.search(o.out.key)) do
                if lot.channel=="WHISPER" and J.same(q,lot,true) then ready=lot break end
            end
            V.text(0,247,741,73,ready and "Finished item offered. Review the seller, quantity, materials and fee before requesting a trade." or
                q.reserved and "Reserved. Waiting for the finished item. Stay online and keep your materials." or "Waiting for the crafter to confirm.","aqua")
            if ready then V.btn(566,369,180,"Review stock",function() V.showOffer(ready,"Find gear","Queue") end,true) end
        end
    else
        local bags=A.bags()
        local have=bags and (bags[o.out.key] and bags[o.out.key].count or not bags.unknown and 0)
        local recipe=A.recipe(o.out)
        V.text(0,250,546,29,"Finished in bags    "..(have or "?").." / "..o.out.qty.."    /    "..(recipe and "Recipe available" or "Check recipe manually"),"aqua")
        V.text(0,283,728,63,q.reserved and (q.lot and "Direct offer sent. Check Orders for the buyer's request." or
            "Craft in your profession window. Send the finished item offer when it is ready.") or "Wait for a confirmed reservation before crafting.","dim")
        if q.reserved and not q.lot then
            if recipe then
                V.btn(402,369,155,"Materials",function()
                    local k="craft/"..q.key
                    if not A.s.materials[k] then A.basket(k,{out=o.out,mats=recipe,rev=o.rev}) end
                    V.materials("Queue")
                end)
            end
            V.btn(566,369,180,"Offer stock",function()
                local lot,why=J.offer(q)
                if lot then V.stockView(lot) else V.say(why) end
            end,true)
            if q.stage=="Reserved" then V.btn(558,249,188,"Mark in progress",function() q.stage="Working" A.refresh() end) end
        elseif q.lot then V.btn(566,369,180,"View stock",function() V.stockView(q.lot) end) end
    end
end
local function openOrder(o)
    V.go("Commission",{o=o,tab="Requests",mine=A.s.posts[o.id]==o})
end
local function boardRows(list,stock)
    table.sort(list,function(a,b) return a.checked>b.checked end)
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local o=list[i]
        local y=row(i,first,o.out,scope(o).."    /    "..o.seller)
        V.text(367,y+5,215,22,(stock and "Fee   " or "Up to   ")..A.amount(o.fee),"gold")
        V.timer(367,y+30,216,o)
        V.btn(590,y+12,145,stock and "Review" or "View order",function()
            if stock then V.showOffer(o,"Find gear","Guild") else openOrder(o) end
        end)
    end
end
pages.Guild=function(d)
    A.plus.link(151,0,154,"Projects","Projects")
    V.header("Guild board","Only guild members receive guild posts. Quotes go directly to the buyer.")
    V.btn(314,0,111,"Orders",go("Guild"),not d.stock)
    V.btn(433,0,113,"Stock",function() V.go("Guild",{stock=true}) end,d.stock)
    V.btn(554,0,192,"New guild order",function() V.newOrder(true) end,true)
    local list={}
    if d.stock then
        for _,o in ipairs(A.search("")) do if o.channel=="GUILD" then list[#list+1]=o end end
    else
        for _,source in ipairs({A.s.posts,A.s.orders}) do
            for _,o in pairs(source) do if o.guild and F.sameGuild(o) then list[#list+1]=o end end
        end
    end
    if #list==0 then empty("No guild posts here",N.guild() and "Post a guild order or choose Guild as the audience for finished stock in Sell." or "Join a guild to use this board.") end
    boardRows(list,d.stock) footer()
    V.btn(148,369,144,"Sell",go("My stock"))
    V.btn(304,369,166,"Quotes & queue",go("Queue"))
end
pages.Recipes=function()
    V.header("Recipe scanner","Learned outputs from your open professions are matched to current buyer orders.")
    V.btn(552,0,194,"Scan profession",function()
        local n,why=F.scan() A.refresh()
        V.say(n and (n.." learned outputs read for this session.") or why,n and "aqua" or "alert")
    end,true)
    local list={}
    for _,o in pairs(A.s.orders) do if A.s.known[o.out.key] then list[#list+1]=o end end
    if #list==0 then empty("No matching orders","Open your profession, expand recipes and scan. Check quantities and skill requirements before quoting. You can still browse all orders.") end
    boardRows(list) footer()
    V.small(158,375,420,#A.keys(A.s.known).." outputs scanned    /    "..#list.." matching orders","aqua")
end
pages.Templates=function()
    V.header("My listing templates","Save reusable terms here. Publishing a service advertises your catalogue for 15 minutes.")
    V.btn(563,0,183,"New template",function() V.edit(true) end,true)
    local list=A.db.templates
    if #list==0 then empty("No saved templates","Fill in a listing and choose Save template. Templates can be used before you have finished stock.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local t=list[i]
        local y=row(i,first,t.out,A.amount(t.fee).."    /    Restock below   "..(t.min or "Off"))
        local shared=A.s.catalogue[t.id]
        V.btn(364,y+12,99,"Use",function() V.edit(true,t,true) end)
        V.btn(471,y+12,117,"Manage",function() V.sub("Template",{t=t}) end)
        V.btn(596,y+12,140,shared and "Unpublish" or "Publish",function()
            local ok,why=F.share(t)
            if ok then A.refresh() else V.say(why) end
        end,shared)
    end
    footer() V.btn(150,369,180,"Catalogues",go("Catalogue"))
end
pages.Template=function(d)
    local t=d.t
    V.returnButton(d)
    V.header("Manage template",A.showItem(t.out).."    /    "..A.amount(t.fee))
    V.text(0,60,727,86,A.list(t.mats),"aqua")
    V.text(0,167,718,29,"Remind me when finished stock falls below","gold")
    V.input(0,207,173,d.min or tostring(t.min or 0),function(v) d.min=v end,nil,5)
    V.text(187,207,543,30,"Use 0 to turn reminders off. Only tradable bag items count.","dim")
    V.btn(118,369,172,d.confirm and "Confirm delete" or "Delete template",function()
        if not d.confirm then d.confirm=true A.refresh() return end
        if A.s.catalogue[t.id] then F.share(t) end
        for i,v in ipairs(A.db.templates) do if v==t then table.remove(A.db.templates,i) break end end
        A.s.lowStock[t.id]=nil V.restore(d)
    end)
    V.btn(521,369,225,"Save reminder",function()
        local n=tonumber(d.min or t.min or 0)
        if not A.int(n,0,99999) then V.say("Use a whole number from 0 to 99999.") return end
        t.min=n>0 and n or nil A.s.lowStock[t.id]=nil A.restockCheck() V.restore(d)
    end,true)
end
pages.Catalogue=function()
    V.header("Crafting catalogues","Services on Realm. Use a service as a starting point for a public buy order.")
    V.btn(547,0,199,"My templates",go("Templates"))
    local list={}
    for _,o in pairs(A.s.services) do list[#list+1]=o end
    table.sort(list,function(a,b) return a.seller==b.seller and a.fee<b.fee or a.seller<b.seller end)
    if #list==0 then empty("No crafters advertising yet","Other AetherExchange 4.0+ players can share services here. Publish one from My templates or browse ready stock in Browse.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local o=list[i]
        local y=row(i,first,o.out,o.seller)
        V.text(367,y+4,218,24,A.amount(o.fee),"gold")
        V.small(367,y+29,210,#o.mats.." materials")
        V.btn(593,y+12,141,"View service",function() V.sub("Service",{o=o}) end)
    end
    footer()
end
pages.Service=function(d)
    local o=d.o
    V.returnButton(d)
    if A.s.services[A.ref(o)]~=o or o.expires<=A.now() then V.header("Service unavailable") return end
    V.header("Crafting service",o.seller.."    /    "..A.showItem(o.out).."    /    "..A.amount(o.fee))
    V.text(0,63,735,124,A.list(o.mats),"aqua")
    V.text(0,244,730,83,"This crafter advertises the service. A public buy order invites quotes from any connected crafter. Review the terms before posting.","dim")
    V.btn(122,369,175,"Seller profile",function() V.profile(o.seller) end)
    V.btn(490,369,256,"Draft Realm order",function()
        if A.s.services[A.ref(o)]~=o or o.expires<=A.now() then A.refresh() return end
        V.go("Edit",{order=true,tab="Requests",seller=A.me(),out=o.out.key,quantity=tostring(o.out.qty),
            fee=A.amount(o.fee),mats=A.copy(o.mats),mat="",n="1"})
    end,true)
end
pages.Plan=function(d)
    local o=d.o
    V.returnButton(d) terms(o)
    V.text(0,190,320,28,"Repeat every (days)","gold")
    V.input(0,226,136,d.days or "7",function(v) d.days=v end,nil,2)
    V.btn(153,226,198,d.auto and "Auto-post enabled" or "Reminder only",function() d.auto=not d.auto A.refresh() end,d.auto)
    V.text(0,275,730,77,d.auto and ("Automatically post the same "..scope(o).." order when due while online. This shares the terms again. No quote or trade is accepted automatically.") or
        "Receive a private reminder every 1 to 90 days. You choose when to post. Click Reminder only to enable automatic posting.","dim")
    V.btn(503,369,243,d.auto and "Save auto-post plan" or "Save plan",function()
        local p,why=F.plan(o,tonumber(d.days or 7),d.auto)
        if p then V.go("Supply") else V.say(why) end
    end,true)
end
pages.Supply=function(d)
    V.header("Recurring supply plans","Create a plan from one of your buy orders. Posting starts the next interval.")
    local list=A.db.supply
    if #list==0 then empty("No scheduled orders","Choose New order, publish it, then open it under My orders and select Supply plan.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local p=list[i]
        local left=math.ceil((p.due-A.now())/86400)
        local y=row(i,first,p.out,scope(p).."    /    "..A.amount(p.fee).."    /    Every "..p.days.."d")
        V.small(364,y+5,123,p.auto and "Auto-post" or "Reminder","gold")
        V.small(364,y+28,123,left>0 and ("Due in "..left.."d") or "Due now")
        V.btn(490,y+12,116,d.post==p and "Confirm" or "Post now",function()
            if d.post~=p then d.post=p d.del=nil A.refresh() return end
            local o,why=F.reorder(p)
            if o then openOrder(o) else d.post=nil A.refresh() V.say(why) end
        end)
        V.btn(615,y+12,121,d.del==p and "Confirm" or "Remove",function()
            if d.del~=p then d.del=p d.post=nil A.refresh() return end
            for j,v in ipairs(list) do if v==p then table.remove(list,j) break end end
            d.del=nil A.refresh()
        end)
    end
    footer() V.btn(150,369,179,"My orders",function() V.go("Board",{mine=true,tab="Requests"}) end)
end
