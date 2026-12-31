local _,A=...
local V,N,C=A.V,A.net,A.commissions
local pages=V.pages
function V.newOrder(guild)
    V.go("Edit",{guild=guild==true,order=true,tab="Requests",seller=A.me(),out="",quantity="1",fee="0",mats={},mat="",n="1"})
end
local function board(mine)
    V.go("Board",{mine=mine,tab="Requests"})
end
local function matching(post)
    local matches={}
    for _,o in ipairs(A.search(post.out.key)) do
        if o.status=="Available" and C.match(post,o) then matches[#matches+1]=o end
    end
    table.sort(matches,function(x,y) return x.fee<y.fee end)
    return matches
end
pages.Board=function(d)
    local list={}
    local q=A.trim(d.query):lower()
    for _,o in pairs(d.mine and A.s.posts or A.s.orders) do
        if (d.mine or not o.guild) and o.expires>A.now() and (q=="" or o.out.key==A.key(q) or A.title(o.out):lower():find(q,1,true)
            or o.seller:lower():find(q,1,true)) then list[#list+1]=o end
    end
    table.sort(list,function(x,y) return x.checked>y.checked end)
    V.header("Crafting orders")
    V.btn(282,0,145,"Realm orders",function() board(false) end,not d.mine)
    V.btn(435,0,145,"My orders",function() board(true) end,d.mine)
    V.btn(588,0,158,"New order",V.newOrder,true)
    local function filter() V.offset=1 A.refresh() end
    V.input(0,46,321,d.query,function(t) d.query=t end,filter)
    V.btn(330,46,94,"Search",filter)
    V.btn(436,46,144,"Guild orders",function() V.go("Guild") end)
    V.btn(588,46,158,"Quotes & queue",function() V.go("Queue") end)
    if #list==0 then
        V.inset(0,103,746,211,"aqua")
        V.image(2,32,145,118)
        V.text(177,146,546,32,d.mine and "No matching orders" or "No matching requests from buyers","gold","GameFontNormalLarge")
        V.text(177,189,536,74,N.realm.enabled() and
            "Use New order to request an item. Crafters can offer finished stock directly to you. Check My orders to see matching offers."
            or "Enable Realm in Network to post and receive orders.","dim")
    end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local o=list[i]
        local y=92+(i-first)*53
        V.bar(0,y,746,50,i%2==1 and "base" or "deep")
        V.icon(6,y+5,o.out,40)
        V.text(55,y,291,25,A.showItem(o.out))
        V.small(55,y+24,287,d.mine and ((o.guild and "Guild   /   " or "")..#matching(o).." matching offers") or o.seller,"aqua")
        V.text(354,y,231,24,A.amount(o.fee),"gold")
        V.timer(354,y+23,230,o)
        V.btn(600,y+10,134,"View order",function() V.go("Commission",{o=o,mine=d.mine,tab="Requests"}) end)
    end
    V.btn(0,369,151,"Reservations",function() V.go("Requests") end)
    V.btn(160,369,136,"Materials",function() V.materials("Requests") end)
end
pages.Commission=function(d)
    local o=d.o
    if o.auction then
        d.prior="Rounds6"
        return pages.Auction6(d)
    end
    local active=(d.mine and A.s.posts[o.id]==o or not d.mine and A.s.orders[A.ref(o)]==o)
        and o.expires>A.now() and (d.mine or o.lease>A.now())
    local function back() board(d.mine) end
    V.btn(0,369,109,"Back",back)
    if not active then V.header("Order closed","Return to the board for current orders.") return end
    V.inset(0,0,746,78,"gold")
    V.icon(12,12,o.out,53)
    V.text(78,7,421,31,A.showItem(o.out),"gold","GameFontNormalLarge")
    V.small(78,41,410,"Buyer    /    "..o.seller,"aqua")
    V.text(505,6,227,31,"Up to "..A.amount(o.fee))
    V.timer(505,41,231,o)
    V.small(0,90,720,"MATERIALS PROVIDED BY THE BUYER AT HANDOVER","gold")
    local plan=A.plan(o.mats,A.bags())
    if #o.mats==0 then V.text(0,131,746,34,"Fee only. No materials from the buyer.","dim") end
    local first,last=V.pager(608,253,#o.mats,4)
    for i=first,last do
        local l=plan.lines[i]
        local y=113+(i-first)*34
        V.icon(0,y,l.row,30) V.text(39,y,446,30,A.showItem(l.row))
        V.text(502,y,230,30,"Missing in bags    "..(l.missing or "?"),l.missing==0 and "aqua" or "dim")
    end
    if #o.mats>0 then V.materialButton(o,0,252,204,"order") end
    V.btn(215,252,157,"Price check",function() V.pricing(o,not d.mine) end)
    if d.mine or o.guild or N.realm.supportsQuotes(o.seller) then
        V.btn(383,252,190,d.mine and "Supply plan" or "Send quote",function() V.sub(d.mine and "Plan" or "Quote",{o=o}) end)
    else V.small(383,258,201,"Buyer accepts stock only") end
    V.btn(318,369,184,"Quotes & queue",function() V.go("Queue",{order=o}) end)
    if d.mine then
        local matches=matching(o)
        V.text(0,291,732,60,#matches.." matching offers. Check the seller and terms before requesting a trade. An accepted match closes this order.","dim")
        V.btn(120,369,188,d.confirm and "Confirm close" or "Close order",function()
            if not d.confirm then d.confirm=true A.refresh() return end
            C.close(o) board(true)
        end)
        if #matches>0 then
            V.btn(516,369,230,"Review matches",function() V.go("Matches",{tab="Requests",o=o}) end,true)
        end
    else
        V.text(0,290,729,62,"Send a quote to reserve a craft, or offer a finished item at the stated fee. Keep the item until you agree on a single trade.","dim")
        V.btn(516,369,230,"Offer finished item",function()
            local lot,why=C.respond(o)
            if not lot then V.say(why) return end
            V.stockView(lot) V.say("Direct offer listed. Wait for a buyer request before reserving.","aqua")
        end,true)
    end
end
pages.Matches=function(d)
    V.btn(0,369,110,"Back",function() board(true) end)
    if A.s.posts[d.o.id]~=d.o then V.header("Order closed") return end
    local list=matching(d.o)
    V.header("Matching stock","Matching quantity and materials within your budget. Available offers include direct replies.")
    local first,last=V.pager(608,369,#list,5)
    if #list==0 then V.text(0,92,733,38,"No remaining matching stock.","dim") end
    for i=first,last do
        local o=list[i]
        local y=72+55*(i-first)
        V.bar(0,y,746,50,"base")
        V.text(10,y,310,50,o.seller)
        V.text(326,y,180,50,A.amount(o.fee),"gold")
        V.small(498,y+15,107,o.channel=="WHISPER" and "Direct" or "Market","aqua")
        V.btn(610,y+10,124,"Review",function() V.showOffer(o,"Requests") end)
    end
end
function V.materialButton(o,x,y,w,prefix)
    local id=(prefix or "lot").."/"..A.ref(o).."/"..o.rev
    V.btn(x,y,w,A.s.materials[id] and "Remove from list" or "Add to materials",function()
        local msg=A.basket(id,o)
        A.refresh() V.say(msg,"aqua")
    end)
end
function V.materials(back)
    V.go("Materials",{tab=back,back=back})
end
pages.Materials=function(d)
    local keys=A.keys(A.s.materials)
    V.header("Material shopping list","Totals combine saved lots before subtracting your bag counts. These checklists last for this session.")
    V.btn(456,0,137,"Shopping list",function() d.lots=nil V.offset=1 A.refresh() end,not d.lots)
    V.btn(601,0,145,"Saved lots ("..#keys..")",function() d.lots=true V.offset=1 A.refresh() end,d.lots)
    if #keys==0 then
        V.text(0,122,730,60,"Open an offer or crafting order and choose Add to materials. You can combine several lists even before you reserve a lot.","dim")
    elseif d.lots then
        local first,last=V.pager(608,369,#keys,5)
        for i=first,last do
            local key=keys[i]
            local lot=A.s.materials[key]
            local y=70+(i-first)*54
            V.bar(0,y,746,51,"base")
            V.icon(8,y+6,lot.out,38)
            V.text(55,y,454,50,A.showItem(lot.out))
            V.small(510,y+16,115,#lot.mats.." materials")
            V.btn(627,y+10,110,"Remove",function() A.s.materials[key]=nil A.refresh() end)
        end
    else
        local plan=A.combined()
        V.small(0,68,360,"MATERIAL","gold") V.small(360,68,126,"TOTAL","gold")
        V.small(483,68,116,"IN BAGS","gold") V.small(605,68,125,"TO BUY","gold")
        local first,last=V.pager(608,369,#plan.lines,6)
        for i=first,last do
            local l=plan.lines[i]
            local y=92+(i-first)*43
            V.bar(0,y,746,40,"base")
            V.icon(4,y+3,l.row,34)
            V.text(48,y,304,40,A.title(l.row))
            V.text(360,y,112,40,l.row.qty)
            V.text(483,y,114,40,l.have or "?")
            V.text(606,y,125,40,l.missing or "?",l.missing==0 and "aqua" or "gold")
        end
    end
    V.back(d.back)
    V.btn(422,369,165,A.floating and "Hide list" or "Float list",function() A.toggleFloat() A.refresh() end)
    V.btn(120,369,145,"Refresh bags",function() A.refresh() end)
    if #keys>0 then
        V.btn(275,369,137,d.clear and "Confirm clear" or "Clear list",function()
            if not d.clear then d.clear=true A.refresh() return end
            A.s.materials={} d.clear=nil A.refresh()
        end)
    end
end
pages.Batch=function(d)
    local bags=A.bags()
    local selected=d.selected
    local keys={}
    local q=A.trim(d.query):lower()
    local n=#A.keys(selected)
    V.header(d.review and "Review bulk listings" or "Select items from bags")
    local function search() V.offset=1 A.refresh() end
    if not d.review then
        V.input(337,0,296,d.query,function(v) d.query=v end,search)
        V.btn(641,0,105,"Search",search)
    end
    V.small(0,41,744,"FEE ONLY    /    "..n.." SELECTED    /    ONE LOT PER ITEM VARIANT    /    VERIFY TRADABILITY","aqua")
    for _,key in ipairs(A.keys(d.review and selected or bags or {})) do
        if key~="unknown" and (d.review or q=="" or key==A.key(q) or A.title({key=key}):lower():find(q,1,true)) then keys[#keys+1]=key end
    end
    if not d.review then
        local first,last=V.pager(608,332,#keys,12)
        if #keys==0 then V.text(0,121,715,48,"No eligible items found. Check your bags and search.","dim") end
        for i=first,last do
            local key=keys[i]
            local row=bags[key]
            local col=(i-first)%3
            local x=col*252
            local y=67+math.floor((i-first)/3)*65
            local mark=selected[key]
            V.inset(x,y,241,60,mark and "gold" or "aqua")
            V.icon(x+7,y+10,row,40)
            V.small(x+54,y+4,180,A.title(row),"text")
            V.small(x+54,y+30,75,row.count.." in bags")
            V.btn(x+130,y+26,104,mark and "Selected" or "Select",function()
                if not mark and n>=12 then V.say("Select at most twelve items.") return end
                selected[key]=not mark and {qty="1",fee=""} or nil
                A.refresh()
            end,mark,26)
        end
        V.back("My stock")
        V.btn(520,369,226,"Set quantities and fees",function()
            if n<1 then V.say("Select an item first.") return end
            d.review=true d.scope=1 search()
        end,true)
    else
        V.small(0,65,410,"ITEM AND AVAILABLE COUNT","gold")
        V.small(419,65,99,"QUANTITY","gold") V.small(531,65,203,"LOT FEE   /   0 OR 25g","gold")
        local first,last=V.pager(608,331,#keys,5)
        for i=first,last do
            local key=keys[i]
            local row=selected[key]
            local y=87+(i-first)*47
            V.bar(0,y,746,44,"base")
            V.icon(7,y+4,{key=key},36)
            V.text(51,y,350,44,A.title({key=key}).."   /   "..(bags and bags[key] and bags[key].count or 0))
            V.input(419,y+7,95,row.qty,function(v) row.qty=v end,nil,5)
            V.input(531,y+7,207,row.fee,function(v) row.fee=v end,nil,25)
        end
        local scopes={"Realm","Guild","Group"}
        V.small(0,331,578,"Check each selected lot before publishing. All quantities are checked again.")
        V.btn(0,369,122,"Back to bags",function() d.review=nil search() end)
        V.btn(136,369,239,"Audience   /   "..scopes[d.scope],function() d.scope=d.scope%3+1 A.refresh() end)
        V.btn(516,369,230,"List selected ("..n..")",function()
            local count,why=A.batch(selected,scopes[d.scope])
            if not count then V.say(why) return end
            V.go("My stock") V.say(count.." lots listed on "..scopes[d.scope]..".","aqua")
        end,true)
    end
end
