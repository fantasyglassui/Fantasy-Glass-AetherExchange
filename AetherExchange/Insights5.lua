local _,A=...
local P,V=A.plus,A.V
local pages=V.pages
local function signed(n) return n and ((n<0 and "-" or "")..A.amount(math.abs(n))) or "Unknown" end
pages.Business=function()
    local t=P.ledger()
    V.header("Personal business","Based on your last 100 recorded completions and the overhead entries kept here.")
    P.card(0,62,240,"SALE FEES",signed(t.earned),"gold")
    P.card(253,62,240,"PURCHASE FEES",signed(t.spent))
    P.card(506,62,240,"NET FEE CASH FLOW",signed(t.earned-t.spent))
    P.card(0,156,240,"PRODUCTION COSTS",signed(t.cost))
    P.card(253,156,240,"MATERIALS RETURNED",signed(t.credit))
    P.card(506,156,240,"OVERHEAD",signed(t.overhead))
    V.inset(0,251,746,100,"gold")
    V.text(16,261,414,35,t.unpriced>0 and "Partial profit" or "Recorded profit","gold","GameFontNormalLarge")
    V.text(451,261,277,35,signed(t.profit),t.profit<0 and "alert" or "aqua","GameFontNormalLarge")
    V.text(16,301,714,39,t.priced.." costed sales    /    "..t.unpriced.." missing costs. Profit uses costed fees plus returns, less costs and overhead.","dim")
    P.footer()
    P.link(146,369,154,"Overhead","Expenses")
    P.link(312,369,159,"My characters","Account")
    P.link(485,369,261,"Receipts & production costs","Receipts",true)
    V.say("Purchase fees affect cash flow. Include purchases used for a sale in its production cost exactly once.","dim")
end
pages.SaleCosts=function(d)
    local r=d.r
    V.header("Record sale costs",A.showItem(r.out).."     /     Fee    "..A.amount(r.fee))
    V.text(0,67,742,56,"Enter the actual cost of producing the lot and the value of materials received from the buyer. Use 0 for none.","dim")
    V.small(0,144,342,"PRODUCTION COST","gold") V.small(375,144,346,"MATERIALS RECEIVED","gold")
    V.input(0,170,360,d.cost or r.cost and A.amount(r.cost),function(t) d.cost=t end)
    V.input(375,170,368,d.credit or r.credit and A.amount(r.credit) or #r.mats==0 and "0",function(t) d.credit=t end)
    V.text(0,230,730,94,A.list(r.mats),"aqua")
    V.returnButton(d)
    V.btn(541,369,205,"Save costs",function()
        local cost,credit=A.money(V.fields[1]:GetText()),A.money(V.fields[2]:GetText())
        if not cost or not credit then V.say("Enter both values, for example 3g or 0.") return end
        r.cost=cost r.credit=credit V.go("Business")
    end,true)
end
pages.Expenses=function(d)
    local list=A.db.expenses
    local cats={"Other","Materials","Transport","Repairs","Fees","Services"}
    V.btn(525,0,221,"Category   /   "..cats[d.cat or 1],function() d.cat=(d.cat or 1)%#cats+1 A.refresh() end)
    V.header("Other expenses","Add costs outside individual receipts. Remove an entry to exclude it from the dashboard.")
    V.input(0,60,330,d.label,function(t) d.label=t end,nil,38)
    V.input(343,60,205,d.amount,function(t) d.amount=t end,nil,24)
    V.btn(560,60,186,"Add expense",function()
        local amount=A.money(d.amount)
        local label=A.trim(d.label):gsub("[|%c]","")
        if not amount or amount==0 or label=="" then V.say("Enter a description and amount, for example 10g.") return end
        if #list>=100 then V.say("Remove an expense first.") return end
        table.insert(list,1,{label=label,amount=amount,at=A.now(),category=cats[d.cat or 1]}) V.go("Expenses")
    end,true)
    V.small(0,96,328,"DESCRIPTION","gold") V.small(343,96,212,"AMOUNT","gold")
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local e=list[i]
        local y=119+(i-first)*48
        V.bar(0,y,746,45,"base")
        V.text(11,y,326,45,(e.category or "Other").." / "..e.label) V.text(344,y,194,45,A.amount(e.amount),"gold")
        V.btn(558,y+7,179,d.del==e and "Confirm remove" or "Remove",function()
            if d.del==e then table.remove(list,i) d.del=nil else d.del=e end A.refresh()
        end)
    end
    V.back("Business")
end
pages.Chain=function(d)
    V.header("Supply chain","Plan extra output using scanned recipes and available bags. Scan each profession you use.")
    V.small(0,56,272,"OUTPUT LINK OR ID","gold") V.small(283,56,76,"QUANTITY","gold")
    V.drop(V.input(0,76,272,d.item,function(t) d.item=t d.result=nil end),function(v) d.item=v d.result=nil end)
    V.input(283,76,72,d.qty or "1",function(v) d.qty=v d.result=nil end,nil,5)
    V.btn(364,76,143,"Scan recipes",function()
        local n,err=A.crafting.scan() d.result=nil A.refresh() V.say(n and n.." outputs read." or err,n and "aqua" or "alert")
    end)
    V.btn(515,76,231,"Plan production",function()
        local r,err=A.row(d.item,tonumber(d.qty or 1))
        if not r then V.say(err) return end
        d.result,err=P.chain(r,A.bags()) V.offset=1 A.refresh()
        if err then V.say(err) end
    end,true)
    P.footer()
    V.btn(147,369,156,d.confirm and "Confirm clear" or "Clear recipes",function()
        if not d.confirm then d.confirm=true A.refresh() return end
        A.db.supplies={} A.s.known={} V.go("Chain")
    end)
    local r=d.result
    if not r then
        P.empty(#A.keys(A.db.supplies).." recipes available","Open each profession and scan it. Fixed recipes are saved locally. Unscanned ingredients appear as items to source. Use IDs or item links.")
        return
    end
    local list={}
    for _,v in ipairs(r.buy) do list[#list+1]=v end
    for _,v in ipairs(r.stages) do list[#list+1]=v end
    V.small(0,116,742,"SOURCE COST   "..signed(r.cost).."    /    "..#r.buy.." INPUTS TO BUY    /    "..#r.stages.." CRAFTING STEPS","gold")
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local row=list[i]
        local y=139+(i-first)*44
        V.bar(0,y,746,41,"base") V.icon(5,y+4,row,33)
        V.text(47,y,322,41,A.showItem(row))
        V.text(373,y,337,41,row.times and (row.job.."   /   "..row.times.." crafts") or "Gather or buy",row.times and "gold" or "aqua")
    end
    if #r.buy>0 then V.btn(317,369,230,"Shop for inputs",function()
        if d.result~=r then V.say("Recalculate the plan first.") return end
        V.sub("PlanLots",{rows=r.buy})
    end,true) end
    V.say("Recalculate after bag changes. Check profession, reagent choices and yields before crafting.","dim")
end
function P.heat()
    local day=math.floor(A.now()/86400)
    local list,map,peak={},{},1
    for j,source in ipairs({A.db.quotes,A.db.demand}) do
        for _,r in ipairs(source) do
            local x=7+math.floor(r.at/86400)-day
            if x>=1 and x<=7 then
                local row=map[r.key]
                if not row then row={key=r.key,n=0} map[r.key]=row list[#list+1]=row end
                local c=row[x] or {stock=0,wanted=0,n=0}
                c.n=c.n+1 row.n=row.n+1 row[x]=c peak=math.max(peak,c.n)
                if j==1 then
                    c.stock=c.stock+r.qty
                    if not r.mats then c.low=math.min(c.low or math.huge,math.floor(r.fee/r.qty+.5)) end
                else c.wanted=c.wanted+r.qty end
            end
        end
    end
    table.sort(list,function(a,b) if a.n==b.n then return a.key<b.key end return a.n>b.n end)
    return list,peak
end
pages.Heat=function()
    V.header("Market heatmap","Seven UTC days. Brighter cells have more recorded offers and orders. Hover for units or click to inspect.")
    local list,peak=P.heat()
    if #list==0 then P.empty("No recent observations","Market data is collected locally while tracking is enabled.") end
    local first,last=V.pager(608,369,#list,6)
    for j=1,7 do V.center(246+(j-1)*71,60,68,21,j==7 and "Today" or (7-j).."d ago","gold","GameFontNormalSmall") end
    for i=first,last do
        local row=list[i]
        local y=87+(i-first)*45
        V.icon(0,y+3,row,33)
        V.text(42,y,195,39,A.title(row))
        for j=1,7 do
            local c=row[j]
            local x=246+(j-1)*71
            V.bar(x,y,68,39,"deep")
            if c then
                local intensity=.15+.56*math.sqrt(c.n/peak)
                V.line(x,y,68,39,c.wanted>c.stock and "gold" or "aqua",intensity)
                V.center(x,y,68,39,tostring(c.n),"text")
                local label=j==7 and "Today" or (7-j).." days ago"
                local b=V.choice(x,y,68,39,function() V.sub("HeatCell",{c=c,row=row,label=label}) end)
                b:SetScript("OnEnter",function(self)
                    GameTooltip:SetOwner(self,"ANCHOR_LEFT") GameTooltip:SetText(A.title(row).."   /   "..label)
                    GameTooltip:AddLine(c.stock.." offered   /   "..c.wanted.." wanted",.6,.95,.9,true)
                    GameTooltip:AddLine("Lowest fee-only unit ask   "..signed(c.low),1,.82,.46,true) GameTooltip:Show()
                end)
                b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
            else V.center(x,y,68,39,"-","dim") end
        end
    end
    P.footer() P.link(145,369,147,"Market report","Reports")
    V.small(308,375,281,"Gold marks higher demand than supply.")
end
pages.HeatCell=function(d)
    V.header(A.title(d.row),d.label.."   /   "..d.c.n.." observations, including listing revisions")
    P.card(0,98,240,"UNITS OFFERED",d.c.stock)
    P.card(253,98,240,"UNITS WANTED",d.c.wanted,"gold")
    P.card(506,98,240,"LOWEST FEE-ONLY ASK",signed(d.c.low))
    V.text(0,218,729,83,"These numbers reflect recorded local asks and orders. Use live listings to check availability and current prices.","dim")
    V.returnButton(d)
    V.btn(360,369,171,"Price history",function() V.prices(d.row.key) end)
    V.btn(544,369,202,"Find current lots",function() P.browse(d.row.key) end,true)
end
local slotMap={HEAD={1},NECK={2},SHOULDER={3},BODY={4},CHEST={5},ROBE={5},WAIST={6},LEGS={7},FEET={8},WRIST={9},
    HAND={10},FINGER={11,12},TRINKET={13,14},CLOAK={15},WEAPON={16,17},WEAPONMAINHAND={16},["2HWEAPON"]={16},
    WEAPONOFFHAND={17},SHIELD={17},HOLDABLE={17},RANGED={18},RANGEDRIGHT={18},THROWN={18},RELIC={18},TABARD={19}}
local function preview(info)
    if not A.model5 then
        A.model5=CreateFrame("DressUpModel",nil,V.root)
        A.model5:EnableMouse(false)
    end
    local f=A.model5
    A.at(f,V.root,6,54,238,293)
    f:Show() f:SetUnit("player") f:TryOn(info.link)
end
local function stats(link)
    local t=link and A.call((C_Item and C_Item.GetItemStats) or GetItemStats,link)
    if not t or type(t)~="table" or issecretvalue and issecretvalue(t) then return {} end
    local r={}
    for key,n in pairs(t) do
        if type(key)=="string" and not (issecretvalue and issecretvalue(n)) and type(n)=="number" then r[key]=n end
    end
    return r
end
pages.Equipment=function(d)
    V.header("Item preview & comparison")
    V.returnButton(d)
    local item=A.resolve(d.row.key)
    if not item then V.text(0,91,707,70,"Item data unavailable. Hover over the listing icon and retry.","dim") return end
    local slots=slotMap[(item.slot or ""):gsub("^INVTYPE_","")]
    local slot=slots and slots[d.hand or 1]
    local equipped=slot and A.call(GetInventoryItemLink,"player",slot)
    if issecretvalue and issecretvalue(equipped) then equipped=nil end
    local key=equipped and A.key(equipped)
    local info=key and A.resolve(key)
    V.inset(0,47,251,309,"aqua")
    if not slot or not pcall(preview,item) then
        if A.model5 then A.model5:Hide() end
        V.icon(63,101,d.row,125)
        V.center(10,258,231,60,"Inspect the item tooltip","dim")
    end
    V.icon(268,54,d.row,46)
    V.text(323,51,411,27,A.title(d.row),"gold")
    V.small(323,79,413,"OFFERED    /    ITEM LEVEL  "..(item.level or "?"))
    if info then V.icon(268,113,{key=key},46) end
    V.text(323,111,413,27,info and info.name or slot and "Empty or unreadable slot" or "No equipment slot","aqua")
    V.small(323,138,413,"EQUIPPED    /    ITEM LEVEL  "..(info and info.level or "?"))
    if slots and #slots>1 then V.btn(556,0,190,"Switch slot",function() d.hand=d.hand==2 and 1 or 2 A.refresh() end) end
    local a,b=stats(item.link),stats(equipped)
    local all={}
    for k in pairs(a) do all[k]=true end
    for k in pairs(b) do all[k]=true end
    local keys=A.keys(all)
    if #keys==0 then V.text(270,195,470,98,"Stat data unavailable. Check item effects, level requirements and equipped gear manually.","dim") end
    local first,last=V.pager(608,369,#keys,5)
    for i=first,last do
        local k=keys[i]
        local y=178+(i-first)*35
        local label=(type(_G[k])=="string" and _G[k] or k):gsub("[+%-]?%%d *",""):gsub("ITEM_MOD_",""):gsub("_SHORT",""):gsub("_"," ")
        V.text(269,y,251,32,label)
        V.text(524,y,111,32,(a[k] or 0).." / "..(b[k] or 0),"gold")
        local diff=next(a) and next(b) and (a[k] or 0)-(b[k] or 0)
        V.text(640,y,103,32,diff and string.format("%+g",diff) or "?",diff and diff<0 and "alert" or "aqua")
    end
    V.small(123,375,470,"Offered / equipped    /    change. Inspect both tooltips for special effects.")
end
