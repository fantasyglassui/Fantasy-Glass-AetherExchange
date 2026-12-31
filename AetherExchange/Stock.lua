local _,A=...
local V=A.V
local pages=V.pages
local N=A.net
function V.stockView(o) V.go("Stock",{tab="My stock",o=o}) end
pages["My stock"]=function()
    V.header("Ready stock","Check your stock before listing. Review buyers in Orders.")
    V.btn(274,0,139,"My profile",function() V.profile(A.me(),true) end)
    V.btn(421,0,149,"Bulk listings",function() V.go("Batch",{tab="My stock",selected={}}) end)
    V.btn(579,0,167,"New listing",function() V.edit(true) end,true)
    local list=A.s.localOffers
    if #list==0 then
        V.inset(0,81,746,245,"gold")
        V.image(3,25,120,155)
        V.text(212,105,505,45,"Sell a finished item","gold","GameFontNormalLarge")
        V.text(212,154,500,72,"Pick the item, add your materials and fee, then review a private draft. You can hold the item for one buyer for up to five minutes.")
        V.btn(212,251,203,"Choose from bags",function() V.edit(true,nil,nil,true) end,true,34)
    end
    local first,last=V.pager(608,372,#list,5)
    for i=first,last do
        local o=list[i]
        local y=66+58*(i-first)
        V.bar(0,y,746,55,i%2==0 and "base" or "deep")
        V.icon(8,y+8,o.out,39)
        V.text(56,y+3,301,25,A.showItem(o.out))
        V.small(56,y+29,340,(o.recipe and "Recipe #"..o.recipe or "Custom").."    /    "..A.amount(o.fee))
        if o.expired then
            V.btn(410,y+12,213,"Relist  /  "..o.expired.scope,function()
                local ok,why=A.relist(o)
                A.refresh()
                V.say(ok and "Stock checked and relisted for 15 minutes." or why,ok and "aqua" or "alert")
            end,true)
        else V.text(402,y+3,231,25,o.status,o.status=="Needs review" and "alert" or "aqua") end
        if A.available(o,A.now()) then V.timer(402,y+28,228,o) end
        V.btn(634,y+12,103,"Manage",function() V.stockView(o) end)
    end
end
pages.Stock=function(d)
    local o=d.o
    V.details(o,true)
    local live=A.available(o,A.now())
    local held=o.status=="Held"
    local closed=o.status=="Completed" or o.status=="Withdrawn"
    local note=held and ("Held for "..o.buyer..(o.ticket and (o.ack and ". Buyer received the terms." or ". Awaiting buyer receipt.") or ". Check the terms together."))
        or live and o.route and o.route.REALM and (N.realm.status().."     /     "..#(A.s.waiting[o.id] or {}).." requests for this lot")
        or live and ("Audience   /   "..(o.recipient or o.audience or "Private")..(o.recipient and (o.delivered and " (received)" or " (awaiting receipt)") or "").."     /     "..#(A.s.waiting[o.id] or {}).." buyer requests")
        or closed and "Closed. Verify a new finished item before listing again."
        or "Check the fee, materials and tradability before listing for 15 minutes."
    V.text(0,279,746,44,note,"dim")
    V.back("My stock")
    V.btn(375,369,133,"Profit check",function() V.pricing(o,true) end)
    if not held then
        V.btn(120,369,126,closed and "Make another" or "Edit terms",function() V.edit(true,o,closed) end)
    end
    if live then
        V.btn(0,328,110,"Withdraw",function()
            if not d.withdraw then d.withdraw=true V.say("Press Withdraw again to end this listing and any hold.") return end
            A.withdraw(o) V.stockView(o)
        end)
        if held then
            V.btn(119,328,152,"Release hold",function() A.release(o) V.stockView(o) end)
            if o.ticket then V.btn(533,369,213,"View reservation",function() V.go("Requests") end,true)
            else V.btn(533,369,213,"Pin seller terms",function() V.pin(o,true) end,true) end
        else
            V.btn(533,369,213,"Choose a buyer",function() V.go("Hold",{tab=d.tab,o=o,rev=o.rev}) end,true)
        end
    else
        V.btn(256,369,109,"Remove",function()
            if not d.remove then d.remove=true V.say("Press Remove again to delete this private draft.") return end
            A.remove(o) V.go("My stock")
        end)
        if not closed then
            d.scope=d.scope or N.defaultAudience()
            V.btn(0,328,235,"Audience   /   "..d.scope,function()
                V.go("Audience",{o=o,tab="My stock",stock=d,scope=d.scope,name=d.name})
            end)
            if d.scope=="One player" then
                V.text(250,328,475,30,d.name or "Choose a player before sharing.","aqua")
            elseif d.scope=="Realm" then
                V.text(250,328,490,30,"Share with connected players across your realm.","aqua")
            end
            V.btn(516,369,230,d.scope=="Private" and "Keep local only" or "List item",function()
                if d.scope=="One player" and A.trim(d.name)=="" then
                    V.go("Audience",{o=o,tab="My stock",stock=d,scope=d.scope}) return
                end
                local ok,err=N.list(o,d.scope,d.name)
                if not ok then V.say(err) return end
                V.stockView(o)
                if o.route and o.route.REALM and N.realm.count()==0 then
                    V.say("Listed for 15 minutes. Waiting for other Realm players to connect.","gold") return
                end
                V.say(o.route and "Listed for 15 minutes. Requests appear as buyers respond." or
                    "Local only. Add a buyer manually when ready.","aqua")
            end,true)
        end
    end
end
pages.Audience=function(d)
    V.header("Who should see this item?",N.realm.enabled() and "Realm is the default. Change the audience here before publishing." or "Realm is off. To enable it, open Network in Settings.")
    local scopes={"Realm","Guild + group","Guild","Group","One player","Private"}
    for i,scope in ipairs(scopes) do
        V.btn((i-1)*125,80,120,scope,function() d.scope=scope A.refresh() end,d.scope==scope)
    end
    V.inset(0,137,746,171,"aqua")
    V.image(1,20,163,109)
    if d.scope=="One player" then
        V.text(154,151,555,30,"Send directly to a player","gold","GameFontNormalLarge")
        V.input(154,191,351,d.name,function(value) d.name=value end,nil,96)
        V.btn(516,191,190,"Use target",function() V.useTarget(d,"name") end)
        V.text(154,232,555,56,"Use the character name for your realm, or Character-Realm. Check the spelling before listing.","dim")
    else
        local text={Realm="Share with online AetherExchange 2.1+ users on your realm, even outside your guild and group. Requests and holds stay between the two players.",
            ["Guild + group"]="Show this lot to your guild and your party or raid.",
            Guild="Only your guild receives this listing.",
            Group="Only your party or raid receives this listing.",
            Private="Keep this lot on this character. Enter a buyer yourself and use a local checklist."}
        V.text(154,161,560,37,d.scope,"gold","GameFontNormalLarge")
        V.text(154,203,560,72,text[d.scope],"text")
    end
    V.btn(0,369,146,"Back",function() V.go("Stock",d.stock) end)
    V.btn(516,369,230,"Use audience",function()
        if d.scope=="One player" and not A.partner(d.name) then V.say("Enter the player name or use your target.") return end
        d.stock.scope=d.scope d.stock.name=d.name V.go("Stock",d.stock)
    end,true)
end
pages.Hold=function(d)
    local o=d.o
    V.header("Choose one buyer","Live requests appear below. You can also add a player manually. Holds last up to five minutes.")
    if not A.available(o,A.now()) or o.rev~=d.rev then
        V.say("Listing changed. Check it again.") V.back("My stock") return
    end
    local function add()
        local ok,err=A.queue(o,A.partner(d.name),d.rev,A.now())
        if not ok then V.say(err) return end
        d.name="" A.refresh()
    end
    V.small(0,60,512,"BUYER     /     CHARACTER-REALM","gold")
    V.input(0,81,389,d.name,function(t) d.name=t end,add,96)
    V.btn(400,81,132,"Use target",function() V.useTarget(d,"name") end)
    V.btn(544,81,152,"Add buyer",add)
    V.timer(0,117,273,o)
    local list=A.s.waiting[o.id] or {}
    local first,last=V.pager(608,370,#list,5)
    for i=first,last do
        local entry=list[i]
        local y=143+44*(i-first)
        V.bar(0,y,746,40,"base")
        V.text(10,y,370,40,entry.name..(entry.ticket and "   /   Live" or "   /   Manual"))
        if entry.ticket then V.btn(396,y+5,114,"Decline",function() N.decline(o,entry) A.refresh() end) end
        V.btn(520,y+5,219,d.confirm==entry and "Confirm this hold" or "Choose",function()
            if d.confirm~=entry then d.confirm=entry A.refresh() return end
            local ok,err=N.approve(o,entry)
            if not ok then V.say(err) return end
            V.stockView(o)
            V.say("Held for "..entry.name..(entry.ticket and ". Waiting for buyer receipt." or ". Confirm the agreed terms together."),"aqua")
        end,true)
    end
    V.btn(0,369,120,"Back",function() V.stockView(o) end)
end
