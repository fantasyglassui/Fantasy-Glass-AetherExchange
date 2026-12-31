local _,A=...
local V,P,N=A.V,A.plus,A.net
local pages=V.pages
for _,k in ipairs({"Cart","Matches5","Projects","Project","Community","Heat","More","Business","ProofLog"}) do A.livePages[k]=true end
function P.link(x,y,w,label,page,primary)
    V.btn(x,y,w,label,function() V.go(page) end,primary)
end
function P.footer()
    P.link(0,369,134,"Market tools","More")
end
function P.empty(title,word)
    V.inset(0,122,746,162,"aqua") V.image(3,23,149,102)
    V.text(148,146,572,39,title,"gold","GameFontNormalLarge")
    V.text(148,185,566,72,word,"dim")
end
function P.row(i,start,row,desc,y0,h)
    local y=(y0 or 65)+(i-start)*(h or 58)
    V.bar(0,y,746,(h or 58)-3,i%2==0 and "deep" or "base")
    V.icon(7,y+5,row,40)
    V.colourItem(56,y+3,291,22,row)
    V.small(56,y+27,288,desc,"aqua")
    return y
end
function P.browse(key)
    V.query=key or "" A.s.filters={} V.go("Find gear")
end
function P.bar()
    P.link(0,369,98,"Cart ("..#A.s.cart..")","Cart")
    P.link(105,369,114,"Saved lists","Lists")
    P.link(226,369,98,"Recent","Recent")
    P.link(331,369,135,"Professions","Professions")
    P.link(473,369,117,"Matches","Matches5")
end
pages.More=function()
    V.header("Market tools","Shop across sellers, manage projects and review your trading history.")
    P.link(578,0,168,"Workbench","Tools")
    local grid={
        {"Shopping",{"Cart ("..#A.s.cart..")","Cart"},{"Shopping lists","Wishes"},{"Recent searches","Recent"},{"Professions","Professions"}},
        {"Crafting",{"Live matches","Matches5"},{"Projects & contracts","Projects"},{"Supply chain","Chain"},{"Order tracker","Tracker"}},
        {"Records",{"People & trust","Community"},{"Business","Business"},{"Market heatmap","Heat"},{"Discord schedule","Schedule"}}
    }
    for i,g in ipairs(grid) do
        local x=(i-1)*253
        V.inset(x,64,240,280,i==1 and "gold" or "aqua")
        V.image(i,x+13,74,49)
        V.text(x+73,81,159,38,g[1],"gold","GameFontNormalLarge")
        for j=2,5 do P.link(x+13,137+(j-2)*50,214,g[j][1],g[j][2],j==2 and i==1) end
    end
    P.link(0,369,112,"Home","Home")
    P.link(124,369,133,"Browse","Find gear")
    P.link(270,369,170,"Sounds & alerts","Sounds")
    P.link(561,369,185,"Trade history","ProofLog")
end
pages.Recent=function()
    V.header("Recent searches","Your ten most recent item or seller searches on this character.")
    local list=A.db.recent
    if #list==0 then P.empty("No recent searches","Search for a seller or item in Browse to save it here.") end
    local first,last=V.pager(608,369,#list,6)
    for i=first,last do
        local k=list[i]
        local y=63+(i-first)*49
        V.bar(0,y,746,46,"base")
        V.text(12,y,545,46,A.key(k) and A.title({key=k}) or k)
        V.btn(576,y+8,159,"Search again",function() P.recent(k) P.browse(k) end)
    end
    P.footer() V.btn(149,369,166,"Clear searches",function() A.db.recent={} A.refresh() end)
end
pages.Professions=function()
    local f=A.s.filters
    V.header("Profession tabs","Browse sellers by their shared professions. The two professions come from each seller's profile.")
    local list=A.search("")
    for i,name in ipairs(A.jobs) do
        local x,y=(i-1)%4*188,72+math.floor((i-1)/4)*68
        local count=0
        for _,o in ipairs(list) do
            local p=A.facts(o.seller)
            if i==1 or p[1]==i or p[2]==i then count=count+1 end
        end
        local idx=i
        V.btn(x,y,180,i==1 and "All professions" or name,function()
            A.s.filters={job=idx} V.query="" V.go("Find gear")
        end,i==(f.job or 1))
        V.center(x,y+31,180,22,count.." listings","dim","GameFontNormalSmall")
    end
    P.footer() P.link(149,369,142,"Browse","Find gear")
end
local function price(n) return n and A.amount(n) or "Unknown" end
pages.Cart=function(d)
    local list=A.s.cart
    local s=P.cartStats(list)
    V.header("Shopping cart")
    P.link(431,0,150,"Shopping lists","Wishes")
    P.link(591,0,155,"Market tools","More")
    V.text(0,33,746,28,"Fees  "..price(s.fees).."    /    With materials  "..price(s.total).."    /    "..s.valid.." live, "..s.stale.." changed","gold")
    if #list==0 then P.empty("Your cart is empty","Add a live lot from Review or ask the shopping assistant to find a combination of whole lots.") end
    local first,last=V.pager(608,370,#list,5)
    for i=first,last do
        local e=list[i]
        local o=P.get(e)
        local y=P.row(i,first,e.out,e.seller)
        V.text(348,y+1,156,26,price(e.fee),"gold")
        local alt=not o and A.six.replacements(e)[1]
        V.small(348,y+28,151,o and "Review one trade" or alt and ("Try "..alt.o.seller) or "Changed or held",o and "aqua" or "alert")
        V.btn(504,y+11,111,o and "Review" or alt and "Compare" or "Find again",function()
            if P.get(e) then V.showOffer(o,"Find gear","Cart")
            elseif alt then V.sub("Replace6",{preferred=e}) else P.browse(e.out.key) end
        end,o)
        V.btn(624,y+11,113,"Remove",function() table.remove(list,i) A.refresh() end)
    end
    P.link(0,369,103,"Browse","Find gear")
    V.btn(111,369,144,"Save as list",function()
        local rows={}
        for _,e in ipairs(list) do local ok,err=P.want(rows,e.out) if not ok then V.say(err) return end end
        if #rows==0 then V.say("Add a listing first.") return end
        V.sub("SaveList",{rows=rows})
    end)
    V.btn(265,369,158,"Check materials",function() V.sub("CartNeeds") end)
    V.btn(432,369,152,d.clear and "Confirm clear" or "Clear cart",function()
        if not d.clear then d.clear=true A.refresh() return end
        A.s.cart={} V.go("Cart")
    end)
    V.btn(592,369,154,"Alternatives",function() V.sub("Replace6") end)
    V.say("Only live lots count toward the totals. Each lot requires its own request, review and trade.","dim")
end
pages.CartNeeds=function(d)
    local s=P.cartStats(A.s.cart)
    V.header("Cart materials","Shared requirements count your bags once. Changed lots are excluded.")
    local list=s.plan.lines
    if #list==0 then P.empty("No materials required","Your current live lots have no material requirements.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local line=list[i]
        local y=P.row(i,first,line.row,"Have "..(line.have or "?").."    /    Short "..(line.missing or "?"))
        V.text(355,y,205,53,price(A.unit(line.row.key)).." each","gold")
        V.btn(580,y+11,150,"Find material",function() P.browse(line.row.key) end)
    end
    V.returnButton(d)
    V.btn(119,369,197,"Shop for shortages",function()
        local rows={}
        for _,l in ipairs(list) do
            if not l.missing then V.say("Cannot read bags. Check manually.") return end
            if l.missing>0 then rows[#rows+1]={key=l.row.key,qty=l.missing} end
        end
        if #rows==0 then V.say("You have all required materials.","aqua") return end
        V.sub("PlanLots",{rows=rows,append=true})
    end,true)
end
pages.Wishes=function(d)
    local rows=A.s.wishes
    V.header("Shopping assistant")
    P.link(570,0,176,"Saved lists","Lists")
    V.small(0,39,355,"ITEM LINK OR ID","gold") V.small(372,39,91,"QUANTITY","gold")
    local function add()
        local r,err=A.row(d.item,tonumber(d.qty or 1))
        if not r then V.say(err) return end
        local ok,why=P.want(rows,r)
        if not ok then V.say(why) return end
        d.item="" d.qty="1" V.offset=math.ceil(#rows/5) A.refresh()
    end
    V.drop(V.input(0,59,362,d.item,function(t) d.item=t end,add),function(t) d.item=t end)
    V.input(372,59,90,d.qty or "1",function(t) d.qty=t end,add,5)
    V.btn(471,59,127,"Add item",add)
    V.btn(607,59,139,"Save list",function() V.sub("SaveList",{rows=A.copy(rows)}) end)
    if #rows==0 then P.empty("Start a shopping list","Enter quantities or drop a bag item into the field. The assistant compares whole lots from different sellers, including material value.") end
    local first,last=V.pager(608,369,#rows,5)
    for i=first,last do
        local r=rows[i]
        local y=P.row(i,first,r,"Item  "..r.key,101,52)
        V.btn(362,y+9,97,"Browse",function() P.browse(r.key) end)
        V.btn(467,y+9,141,"Supply chain",function() V.go("Chain",{item=r.key,qty=tostring(r.qty)}) end)
        V.btn(617,y+9,119,"Remove",function() table.remove(rows,i) A.refresh() end)
    end
    P.footer()
    V.btn(145,369,105,"Clear",function() A.s.wishes={} V.go("Wishes") end)
    P.link(259,369,103,"Cart","Cart")
    V.btn(372,369,217,"Find cheapest lots",function()
        if #rows>0 then V.sub("PlanLots",{rows=A.copy(rows)}) else V.say("Add an item first.") end
    end,true)
end
pages.SaveList=function(d)
    V.header("Save shopping list","Save item variants and quantities. The assistant checks current prices when you use the list.")
    V.small(0,85,720,"LIST NAME","gold")
    V.input(0,109,735,d.name,function(v) d.name=v end,nil,40)
    V.text(0,165,735,132,A.list(d.rows),"dim")
    V.returnButton(d)
    V.btn(558,369,188,"Save list",function()
        local ok,err=P.saveList(d.name,d.rows)
        if not ok then V.say(err) else V.go("Lists") end
    end,true)
end
pages.Lists=function(d)
    V.header("Saved shopping lists","Saved locally for this character. Opening a list replaces the working shopping list.")
    local list=A.db.shopping
    if #list==0 then P.empty("No saved lists","Save a cart or create a list in the shopping assistant.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local l=list[i]
        local y=65+(i-first)*58
        V.bar(0,y,746,54,"base")
        V.text(11,y+2,316,26,l.name,"gold") V.small(11,y+28,315,#l.rows.." items")
        V.btn(335,y+12,101,"Open",function() A.s.wishes=A.copy(l.rows) V.go("Wishes") end)
        V.btn(444,y+12,164,"Find cheapest",function() V.sub("PlanLots",{rows=l.rows}) end)
        V.btn(616,y+12,119,d.del==l and "Confirm" or "Delete",function()
            if d.del~=l then d.del=l else table.remove(list,i) d.del=nil end A.refresh()
        end)
    end
    P.footer() P.link(145,369,191,"Shopping assistant","Wishes",true)
end
pages.PlanLots=function(d)
    if not d.result then d.result,d.err=P.optimize(d.rows,d.append and A.s.cart,d.mode) end
    local r=d.result
    V.returnButton(d)
    if not r then
        V.header("Cannot calculate",d.err)
        V.btn(525,0,221,"Try lowest cost",function() d.mode=1 d.confirm=nil A.refresh() end)
        return
    end
    local list=r.entries
    local sellers={}
    for _,e in ipairs(list) do sellers[e.seller]=true end
    V.header("Shopping route",#A.keys(sellers).." sellers    /    "..#list.." trades    /    Total including materials  "..price(r.cost))
    V.btn(347,0,209,({"Lowest cost","Fewest trades","Fewest sellers"})[d.mode or 1],function()
        d.mode=(d.mode or 1)%3+1 d.result=nil d.confirm=nil A.refresh()
    end)
    V.btn(566,0,180,"Recalculate",function() d.result=nil d.confirm=nil A.refresh() end)
    local first,last=V.pager(608,369,#list,4)
    for i=first,last do
        local e=list[i]
        local y=P.row(i,first,e.out,e.seller)
        local v=A.valuation(e.mats)
        V.text(357,y,216,53,v and price(e.fee+v) or "Unpriced","gold")
        V.btn(588,y+11,145,"Review",function()
            if P.get(e) then V.showOffer(P.get(e),"Find gear") else V.say("Recalculate after a listing changes.") end
        end)
    end
    V.text(0,299,742,58,#r.missing>0 and ("Cannot fully source    "..A.list(r.missing)) or
        r.unknown and "Lots with unknown material prices were excluded." or "All requested quantities covered. Review any extra units before buying.",
        (#r.missing>0 or r.unknown) and "alert" or "aqua")
    if #list>0 then
        V.btn(120,369,222,d.append and "Add to cart" or d.confirm and "Confirm replace" or "Use this cart",function()
            if #A.s.cart>0 and not d.append and not d.confirm then d.confirm=true A.refresh() V.say("Press again to replace your current cart.") return end
            local latest=P.cartStats(list)
            if latest.stale>0 or latest.total~=r.cost then
                d.result=nil d.confirm=nil A.refresh()
                V.say("Prices or listings changed. Review the new calculation.") return
            end
            local entries=d.append and A.copy(A.s.cart) or {}
            local used={}
            for _,e in ipairs(entries) do used[e.ref]=true end
            for _,e in ipairs(list) do
                if not P.get(e) or used[e.ref] or #entries>=32 then V.say("Check changed, duplicate or excess lots before continuing.") return end
                entries[#entries+1]=e
            end
            A.s.cart=entries V.go("Cart")
        end,true)
    end
end
