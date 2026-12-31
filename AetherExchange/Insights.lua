local _,A=...
local V=A.V
local pages=V.pages
local function signed(n)
    if not n then return "Unknown" end
    return (n<0 and "-" or "")..A.amount(math.abs(n))
end
local function fmtDate(at)
    if date then return date("%d %b",at) end
    return math.floor((A.now()-at)/86400).."d ago"
end
local function chart(points,x,y,w,h)
    V.inset(x,y,w,h,"aqua")
    local top=1
    for _,v in ipairs(points) do top=math.max(top,v.amount) end
    for i=1,3 do V.line(x+15,y+14+math.floor((h-50)*i/4),w-30,1,"border",.38) end
    local step=math.floor((w-30)/math.max(#points,1))
    for i,v in ipairs(points) do
        local col=x+15+(i-1)*step
        local bh=math.max(1,math.floor((h-68)*v.amount/top))
        local bar=math.min(54,step-16)
        local left=col+math.floor((step-bar)/2)
        V.line(left,y+h-35-bh,bar,bh,i==#points and "gold" or "aqua",.76)
        V.center(col,y+h-57-bh,step,20,A.amount(v.amount),"text","GameFontNormalSmall")
        V.center(col,y+h-31,step,20,v.label,"dim","GameFontNormalSmall")
        V.hoverChart(v,col,y+3,step,h-6)
    end
end
local function tile(x,y,w,label,value,key)
    V.inset(x,y,w,77,key or "gold")
    V.center(x+7,y+9,w-14,23,label,"dim","GameFontNormalSmall")
    V.center(x+5,y+31,w-10,34,value,key or "gold","GameFontNormalLarge")
end
pages.Analytics=function()
    V.header("Trading dashboard")
    V.btn(265,0,152,"Market report",function() V.go("Reports") end)
    V.btn(427,0,155,"Sale history",function() V.go("History",{tab="Analytics"}) end)
    V.btn(592,0,154,"Price history",function() V.prices() end,true)
    local today,week,total=A.totals()
    tile(0,49,240,"TODAY",A.amount(today),"aqua")
    tile(253,49,240,"LAST 7 DAYS",A.amount(week),"aqua")
    tile(506,49,240,"LIFETIME",A.amount(total))
    V.text(0,134,742,27,"Daily sale fees    /    UTC","gold","GameFontNormal")
    local day=math.floor(A.now()/86400)
    local points={}
    for i=6,0,-1 do
        local d=day-i
        points[#points+1]={amount=A.db.earnings.days[d] or 0,label=i==0 and "Today" or i.."d ago"}
    end
    chart(points,0,167,746,170)
    V.text(0,345,517,56,A.db.keepHistory and "Recorded fees since tracking began or was last cleared. Material values are excluded." or
        "History paused. New trades will not update your earnings.","dim")
    V.btn(530,366,216,"Profit calculator",function() V.pricing(nil,true) end)
end
function V.prices(key)
    V.go("Trends",{tab="Analytics",key=key or (A.db.quotes[1] and A.db.quotes[1].key),prior=V.page,values=V.data})
end
pages.Trends=function(d)
    local log=A.db.quotes
    local keys,seen={},{}
    for _,r in ipairs(log) do if not seen[r.key] then keys[#keys+1]=r.key seen[r.key]=#keys end end
    V.header("Advertised fees")
    local function lookup()
        local key=A.key(d.query)
        if not key then
            local q=A.trim(d.query):lower()
            for _,k in ipairs(keys) do if A.title({key=k}):lower():find(q,1,true) then key=k break end end
        end
        if not key then V.say("Enter an item link, ID or observed item name.") return end
        d.key=key d.mats=nil A.refresh()
    end
    V.input(276,0,282,d.query,function(t) d.query=t end,lookup)
    V.btn(566,0,90,"Search",lookup)
    V.btn(665,0,81,"Next",function()
        if #keys>0 then d.key=keys[(seen[d.key] or 0)%#keys+1] d.mats=nil d.query="" A.refresh() end
    end)
    V.btn(0,369,105,"Back",function() V.go(d.prior or "Analytics",d.values) end)
    if not d.key then
        V.text(0,85,727,54,"No prices observed yet. Public asking prices appear as other players list items.","dim")
        return
    end
    local points={}
    for _,r in ipairs(log) do
        if r.key==d.key then
            if d.mats==nil then d.mats=r.mats end
            if d.mats==r.mats then
                table.insert(points,1,{amount=math.floor(r.fee/r.qty+.5),detail="Lot    "..r.qty.." units    /    "..A.amount(r.fee).."    /    "..(r.mats and "Plus materials" or "Fee only"),label=fmtDate(r.at)})
                if #points==7 then break end
            end
        end
    end
    V.icon(1,45,{key=d.key},40)
    V.text(54,46,427,39,A.title({key=d.key}),"gold","GameFontNormalLarge")
    V.btn(502,50,244,d.mats and "With materials" or "Fee only",function() d.mats=not d.mats A.refresh() end)
    if #points>0 then
        local low,high=points[1].amount,0
        for _,v in ipairs(points) do low=math.min(low,v.amount) high=math.max(high,v.amount) end
        V.text(0,93,743,29,"Low   "..A.amount(low).."      /      High   "..A.amount(high).."      /      Latest   "..A.amount(points[#points].amount),"aqua")
        chart(points,0,130,746,165)
    else V.text(0,136,736,42,"No observations in this category. Switch between fee-only and material listings.","dim") end
    V.text(0,301,742,57,"Up to seven recent advertised fees per unit, rounded to copper. Material quantities can differ. These are asking prices. Check actual costs before trading.","dim")
    V.btn(363,369,191,"7 / 30 day trends",function() V.sub("Graph6",{key=d.key}) end)
    V.btn(566,369,180,"Find current lots",function() V.query=d.key A.s.filters={} V.go("Find gear") end,true)
end
local function recalculate(d)
    local prices={}
    for _,r in ipairs(d.rows) do
        local val=d.inputs[r.key]
        if A.trim(val)~="" then
            local n=A.money(val)
            if not n then V.say("Use a valid unit price such as 4g 10s or 0.") return end
            prices[r.key]=n
        end
    end
    local fee=A.money(d.fee)
    if not fee then V.say("Enter a valid lot fee or 0.") return end
    local cost=A.money(d.cost)
    if not cost and A.trim(d.cost)~="" then V.say("Enter the total crafting cost in gold, silver or copper.") return end
    if not cost and d.recipe then cost=A.value(d.recipe,prices) end
    local o={fee=fee,out=d.o.out,mats=d.o.mats}
    for _,row in ipairs(d.rows) do
        if row.source=="Manual" then A.s.prices[row.key]=prices[row.key] end
    end
    d.valuesUsed=prices d.result=A.cost(o,prices,cost) d.result.cost=cost d.stale=nil
    return true
end
function V.pricing(o,seller)
    local d={o=o,prior=V.page,values=V.data,tab=V.data.tab or V.page,seller=seller,cost="",inputs={},rows={}}
    if not o then d.fee="" d.cost="" d.refund="" V.go("Pricing",d) return end
    d.fee=A.amount(o.fee)
    d.recipe=A.recipe(o.out)
    local indexed={}
    local function add(r,role)
        local row=indexed[r.key]
        if row then row.role=row.role.."   /   "..role return end
        row={key=r.key,role=role} indexed[r.key]=row d.rows[#d.rows+1]=row
        local estimate=A.estimate(r.key)
        local price=A.s.prices[r.key] or estimate
        d.inputs[r.key]=price and A.amount(price) or ""
        row.source=A.s.prices[r.key] and "Manual" or estimate and "Auctionator" or "Enter value"
    end
    add(o.out,"Output x"..o.out.qty)
    for _,m in ipairs(o.mats) do add(m,"Buyer x"..m.qty) end
    for _,m in ipairs(d.recipe or {}) do add(m,"Recipe x"..m.qty) end
    recalculate(d)
    V.go("Pricing",d)
end
pages.Pricing=function(d)
    local function edit(k)
        return function(t) d[k]=t d.stale=true end
    end
    V.btn(0,369,105,"Back",function() V.go(d.prior,d.values) end)
    if not d.o then
        V.header("Profit calculator","Enter the total values for a single lot. Include all crafting expenses and use 0 for no reimbursement.")
        for i,pair in ipairs({{"Lot fee","fee"},{"Materials returned","refund"},{"Production cost","cost"}}) do
            local x=(i-1)*253
            V.small(x,88,232,pair[1],"gold")
            V.input(x,112,239,d[pair[2]],edit(pair[2]))
        end
        V.text(0,168,742,55,"Estimated profit adds the fee and the value of materials received, then subtracts your costs. Use 5g, 40s or 1c.","dim")
        tile(113,243,250,"ESTIMATED PROFIT",signed(d.profit),"aqua")
        tile(382,243,250,"PROFIT MARGIN",V.margin(d.profit,d.revenue))
        V.btn(525,369,221,"Calculate",function()
            local fee,credit,cost=A.money(d.fee),A.money(d.refund),A.money(d.cost)
            if not fee or not credit or not cost then V.say("Enter all three amounts. Use 0 for none.") return end
            d.revenue=fee+credit d.profit=d.revenue-cost A.refresh()
        end,true)
        return
    end
    local r=d.result or {}
    V.small(0,0,392,"UNIT VALUES    /    "..A.title(d.o.out),"gold")
    V.small(425,0,150,"LOT FEE","gold") V.small(586,0,158,"TOTAL CRAFT COST","gold")
    V.text(0,19,416,39,d.recipe and "Blank cost uses the open recipe. Edit unit prices below." or "Enter your total crafting cost to estimate profit.","dim")
    V.input(425,21,149,d.fee,edit("fee"))
    V.input(586,21,160,d.cost,edit("cost"))
    local first,last=V.pager(608,225,#d.rows,4)
    for i=first,last do
        local row=d.rows[i]
        local y=64+40*(i-first)
        V.bar(0,y,746,38,"base")
        V.icon(4,y+4,row,30)
        V.text(41,y,212,38,A.title(row))
        V.small(257,y+10,207,row.role)
        V.small(471,y+10,109,row.source,"aqua")
        V.input(585,y+4,156,d.inputs[row.key],function(v) d.inputs[row.key]=v row.source="Manual" d.stale=true end)
    end
    V.small(0,228,590,"Buyer materials   "..signed(r.mats).."    /    Craft cost   "..signed(r.cost))
    tile(0,254,177,"MARKET COST",signed(r.total),"aqua")
    tile(189,254,177,"AUCTION VALUE",signed(r.ah))
    tile(378,254,177,"SAVINGS",signed(r.savings),"aqua")
    tile(567,254,179,"SELLER PROFIT",signed(r.profit))
    V.small(0,338,742,"Estimates include buyer materials. Negative savings mean the auction is cheaper. Recalculate after edits.")
    V.btn(114,369,170,"Price history",function() V.prices(d.o.out.key) end)
    V.btn(295,369,242,"Fee advice & margin",function() if recalculate(d) then V.sub("Advice") end end)
    V.btn(548,369,198,"Recalculate",function() if recalculate(d) then A.refresh() end end,true)
end
