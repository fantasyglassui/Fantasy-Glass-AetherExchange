local _,A=...
local V,X,P=A.V,A.six,A.plus
local pages,link,money=V.pages,P.link,X.money
pages.Deals6=function()
    local list=X.deals()
    V.header("Deal finder","Estimated savings on each whole lot including materials. Check Auctionator, manual and historical prices.")
    link(578,0,168,"Browse","Find gear")
    if #list==0 then P.empty("No priced savings","Add local unit estimates, use Auctionator or collect three fee-only price observations for an item.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local t=list[i]
        local y=P.row(i,first,t.o.out,t.kind.."   /   "..t.o.seller)
        V.text(353,y,218,26,"Save   "..money(t.save),t.risk and "alert" or "green")
        V.small(353,y+26,219,"7d unit median   "..money(t.mid))
        V.btn(580,y+10,154,"Review",function()
            if P.lot(t.o) then V.showOffer(t.o,"Find gear","Deals6") else A.refresh() end
        end)
    end
    link(0,369,135,"Home","Home") link(147,369,182,"Price trends","Graph6")
    V.say("Deal is 10% below reference or better. High is 10% above. Extreme values carry a warning.","dim")
end
pages.Graph6=function(d)
    local row=A.db.quotes[1]
    d.key=d.key or row and row.key
    local n=d.days or 7
    V.text(0,0,210,32,"Price trends","gold","GameFontNormalLarge")
    local function find()
        local key=A.key(d.query)
        if not key then
            for _,r in ipairs(A.db.quotes) do
                if A.title(r):lower():find(A.trim(d.query):lower(),1,true) then key=r.key break end
            end
        end
        if not key then V.say("Enter an item link, ID or observed name.") return end
        d.key=key d.selected=nil A.refresh()
    end
    V.input(218,0,270,d.query,function(t) d.query=t end,find)
    V.btn(495,0,105,"Search",find)
    V.btn(610,0,136,n.." days",function() d.days=n==7 and 30 or 7 d.selected=nil A.refresh() end)
    if d.prior then V.returnButton(d) else link(0,369,113,"Home","Home") end
    if not d.key then P.empty("No observations","Search by item ID to see historical asking prices.") return end
    local b=X.history(d.key,n)
    V.icon(1,48,{key=d.key},44)
    V.text(57,48,365,42,A.title({key=d.key}),"gold")
    V.small(432,57,306,b.n.." observations   /   Median "..money(b.mid),"aqua")
    V.inset(0,103,746,208,"aqua")
    local step=716/n
    for i=1,n do
        local x,w=math.floor(14+(i-1)*step),math.floor(step)-3
        local p=b.points[i]
        if p then
            local h=math.max(3,math.floor(151*p.price/b.max))
            V.line(x,270-h,w,h,d.selected==i and "gold" or "aqua",.88)
            if n==7 then V.center(x,270-h,w,math.min(23,h),money(p.price),"ink","GameFontNormalSmall") end
            V.choice(x,114,w,182,function() d.selected=i A.refresh() end)
        end
        if n==7 or i%5==0 or i==1 then V.center(x-4,277,w+8,19,i==n and "0" or "-"..(n-i),"dim","GameFontNormalSmall") end
    end
    local p=b.points[d.selected]
    local change=b.first and b.last-b.first
    V.text(0,314,739,46,p and ((n-d.selected).." days ago   /   Median per unit "..money(p.price).."    /    "..p.count.." samples") or
        ("Change   "..money(change).."    /    Click a bar for its daily median. Blank days have no data."),"aqua")
    V.btn(133,369,183,"Recent quotes",function() V.prices(d.key) end)
    V.btn(529,369,217,"Find current lots",function() P.browse(d.key) end,true)
    V.say("UTC days. Local observations of fee-only asks across visible audiences. No inferred sales.","dim")
end
pages.Crafts6=function(d)
    local all,why=X.crafts()
    V.header("Craft advisor","One batch per recipe. Ready recipes rank first by estimated profit. Unknown inputs stay unpriced.")
    link(571,0,175,"Scan recipes","Recipes")
    local list={}
    for _,v in ipairs(all or {}) do if not d.ready or not v.plan.short then list[#list+1]=v end end
    if #list==0 then P.empty("No eligible recipes",why or "Open your own profession and scan learned fixed-yield recipes. Check for missing materials.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local v=list[i]
        local y=P.row(i,first,v.out,v.job.."   /   "..(v.plan.short and "Missing materials" or "Materials ready"))
        V.text(349,y+2,218,25,"Profit   "..money(v.profit),v.profit and v.profit<0 and "alert" or "gold")
        V.small(349,y+28,220,v.want.." wanted   /   "..v.stock.." listed")
        V.btn(577,y+10,156,"Breakdown",function() V.sub("Batch6",{v=v}) end)
    end
    link(0,369,121,"Home","Home")
    V.btn(135,369,204,d.ready and "Show all recipes" or "Materials ready",function() d.ready=not d.ready V.offset=1 A.refresh() end,d.ready)
    link(355,369,195,"Realm economy","Economy6")
end
pages.Batch6=function(d)
    local v=d.v
    V.header(A.showItem(v.out),v.job.."   /   Output reference   "..v.source.."    /    "..v.want.." units requested in seven days")
    P.card(0,62,240,"INPUT COST",money(v.cost))
    P.card(253,62,240,"EXPECTED SALE",money(v.price))
    P.card(506,62,240,"ESTIMATED PROFIT",money(v.profit),"gold")
    V.text(0,149,739,32,"Suggested whole lot    "..money(v.fee).."    /    Higher of reference or cost plus 10%","gold")
    local first,last=V.pager(608,369,#v.plan.lines,4)
    for i=first,last do
        local l=v.plan.lines[i]
        local y=186+(i-first)*43
        V.icon(2,y,l.row,35)
        V.text(45,y,330,37,A.showItem(l.row))
        V.text(380,y,210,37,"Have "..(l.have or "?").."    /    Short "..(l.missing or "?"),l.missing==0 and "aqua" or "alert")
        V.btn(594,y+3,144,"Find material",function() P.browse(l.row.key) end)
    end
    V.returnButton(d)
    V.btn(114,369,168,"Supply chain",function() V.go("Chain",{item=v.out.key,qty=tostring(v.out.qty)}) end)
    if v.fee then V.btn(294,369,251,"Draft finished stock",function()
        V.edit(true,{out=v.out,mats={},fee=v.fee},true)
    end,true) end
    V.say("Costs include owned inputs at estimated value. Actual fees, demand and sale prices can differ.","dim")
end
pages.Restock6=function()
    V.header("Sales & restock","Target the last seven days of recorded sales. Check bag counts and upcoming orders before producing more.")
    local list=X.restock()
    if #list==0 then P.empty("No recorded shortfalls","Requires readable bags and sale receipts. Use templates for fixed restock targets.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local t=list[i]
        local y=P.row(i,first,{key=t.key,qty=t.need},t.sold.." sold   /   "..t.have.." in bags")
        V.text(354,y,180,51,"Restock "..t.need,"gold")
        V.btn(548,y+11,185,"Plan production",function() V.go("Chain",{item=t.key,qty=tostring(t.need)}) end)
    end
    link(0,369,175,"My storefront","MyShop6") link(185,369,187,"Craft advisor","Crafts6")
end
local measures={{"My trades","done"},{"Requested","want"},{"Rising","up"},{"Falling","down"},{"Supply gap","gap"}}
pages.Economy6=function(d)
    local by,hours=X.pulse()
    V.header("Realm economy","Seven days of local observations. Trade counts use your own receipts. Supply counts current public stock.")
    link(567,0,179,"Craft advisor","Crafts6")
    local key=d.key or "want"
    for i,m in ipairs(measures) do V.btn((i-1)*150,57,144,m[1],function() d.key=m[2] V.offset=1 A.refresh() end,m[2]==key) end
    local list={}
    for _,r in pairs(by) do
        if key=="up" or key=="down" then
            local b=X.history(r.key,7)
            if b.first then r.up=b.last-b.first r.down=-r.up end
        end
        r.gap=r.want-r.stock
        if r[key] and r[key]>0 then list[#list+1]=r end
    end
    table.sort(list,function(a,b) return a[key]>b[key] end)
    if #list==0 then P.empty("No observations for this view","Data builds as you see fresh Realm asks and orders or record your own trades.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=99+(i-first)*52
        V.bar(0,y,746,49,"base") V.icon(6,y+4,r,39)
        V.text(56,y,270,48,A.title(r))
        V.text(333,y,217,48,(key=="up" or key=="down") and money(r.up) or r[key].." units","gold")
        V.btn(555,y+9,178,"Price trends",function() V.sub("Graph6",{key=r.key}) end)
    end
    link(0,369,116,"Home","Home") link(128,369,199,"Activity by hour","Hours6")
    link(341,369,218,"Profession gaps","Gaps6")
    V.say("Supply gap compares observed requests to available units. One request may already be filled.","dim")
end
pages.Hours6=function(d)
    local _,hours=X.pulse()
    V.header("Realm activity by hour","Public listings and orders seen by this character in the last seven days. All hours in UTC.")
    local high=1
    for _,n in ipairs(hours) do high=math.max(high,n) end
    for i,n in ipairs(hours) do
        local x=(i-1)*31
        local h=math.max(1,math.floor(210*n/high))
        V.line(x,296-h,26,h,d.i==i and "gold" or "aqua")
        V.center(x,297,27,24,tostring(i-1),"dim","GameFontNormalSmall")
        V.choice(x,74,26,246,function() d.i=i A.refresh() end)
    end
    V.text(0,325,732,28,d.i and string.format("%02d:00 UTC    /    %d observations",d.i-1,hours[d.i]) or "Select an hour to see its count.","gold")
    link(0,369,183,"Realm economy","Economy6")
end
pages.Gaps6=function()
    local groups={}
    for k,r in pairs(X.pulse()) do
        local recipe=A.db.supplies[k]
        if recipe and r.want>r.stock then
            local t=groups[recipe.job] or {job=recipe.job,gap=0,n=0}
            groups[t.job]=t t.n=t.n+1 t.gap=t.gap+r.want-r.stock
        end
    end
    local list={}
    for _,t in pairs(groups) do list[#list+1]=t end
    table.sort(list,function(a,b) return a.gap>b.gap end)
    V.header("Profession gaps","Scanned recipes only. Compares seven days of observed demand with current Realm stock.")
    if #list==0 then P.empty("No known gaps","Scan your professions to connect recipes with observed demand.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i] local y=63+(i-first)*58
        V.bar(0,y,746,55,"base")
        V.text(10,y,326,53,r.job,"aqua")
        V.text(348,y,380,53,r.n.." products    /    "..r.gap.." more units requested","gold")
    end
    link(0,369,184,"Realm economy","Economy6") link(201,369,166,"Scan recipes","Recipes")
end
