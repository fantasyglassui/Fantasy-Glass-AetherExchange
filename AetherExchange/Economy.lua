-- Local book-keeping. No account records, seller notes or settings go on the wire.
local _,A=...
local N=A.net
function A.initFour(db,s)
    for _,k in ipairs({"targets","templates","supply","notes","receipts","trading","demand"}) do
        if type(db[k])~="table" then db[k]={} end
    end
    if not db.trading.initialized then
        local t={initialized=true,bought=0,sold=0,spent=0}
        for _,h in ipairs(db.history or {}) do
            if h.outcome=="Sale / Completed (self-reported)" then t.sold=t.sold+1 end
            if h.outcome=="Purchase / Completed (self-reported)" then
                t.bought=t.bought+1 t.spent=t.spent+h.fee
            end
        end
        db.trading=t
    end
    for _,k in ipairs({"contracts","ended","catalogue","services","guildClosed","known","lowStock","sampled"}) do s[k]={} end
    s.unread=0
    if type(AetherExchangeAccount)~="table" then AetherExchangeAccount={} end
    A.plus.init(db,s)
    A.account()
end
function A.account()
    local who=A.me()
    local db=A.db
    if not who or not db or not db.trading then return end
    if db.noAccount then AetherExchangeAccount[who]=nil return end
    local t=db.trading
    AetherExchangeAccount[who]={earned=db.earnings.total,sold=t.sold or 0,bought=t.bought or 0,spent=t.spent or 0}
end
function A.receipt(p,result)
    if result~="Completed" then return end
    local t,o=A.db.trading,p.terms
    if p.selling then t.sold=(t.sold or 0)+1
    else t.bought=(t.bought or 0)+1 t.spent=(t.spent or 0)+o.fee end
    local list=A.db.receipts
    table.insert(list,1,{at=A.now(),ticket=p.ticket6,warning6=p.warning6,project=p.project,guild=p.group6,sold=p.selling==true,partner=p.partner,out=A.copy(o.out),
        mats=A.copy(o.mats or {}),fee=o.fee,id=o.id,rev=o.rev})
    if #list>100 then table.remove(list) end
end
function A.logDemand(o)
    if A.db.noQuotes or o.guild then return end
    local id=A.ref(o)
    if A.s.sampled[id] then return end
    A.s.sampled[id]=o.expires
    local list=A.db.demand
    table.insert(list,1,{key=o.out.key,qty=o.out.qty,fee=o.fee,at=A.now()})
    if #list>600 then table.remove(list) end
end
function A.unit(key)
    local manual=A.s.prices[key]
    if manual~=nil then return manual end
    return A.estimate(key)
end
function A.valuation(rows,cache)
    local prices=cache or {}
    for _,row in ipairs(rows) do
        if prices[row.key]==nil then prices[row.key]=A.unit(row.key) or false end
    end
    return A.value(rows,prices)
end
function A.deal(o,bags,money,cache)
    local fit,b=A.capacity(o,bags,false)
    local ready=fit=="Fits by stack count" and not b.short and A.int(money,0,9007199254740991)
        and money>=o.fee and o.status=="Available" and A.available(o,A.now())
    local v=A.valuation(o.mats,cache)
    local total=v and v<=9007199254740991-o.fee and v+o.fee or nil
    return ready==true,total
end
function A.rank(list,comparing)
    if #list==0 then return list end
    local bags=A.bags()
    local money=A.call(GetMoney)
    if issecretvalue and issecretvalue(money) then money=nil end
    local ranked,low,cache,seen={},{},{},{}
    for _,o in ipairs(list) do
        local key=o.seller:lower().."/"..o.out.key
        o.duplicate6=seen[key]~=nil
        if seen[key] then seen[key].duplicate6=true else seen[key]=o end
        o.ready,o.total=A.deal(o,bags,money,cache)
        if comparing or not A.s.filters.ready or o.ready then
            ranked[#ranked+1]=o
            if o.total then
                local each=o.total/o.out.qty
                local v=low[o.out.key] or {count=0,min=each}
                v.count=v.count+1 v.min=math.min(v.min,each)
                low[o.out.key]=v
            end
        end
    end
    for _,o in ipairs(ranked) do
        local v=low[o.out.key]
        o.best=v and v.count>=2 and o.total and o.total/o.out.qty==v.min
    end
    if not comparing and A.s.filters.best then
        table.sort(ranked,function(x,y)
            if x.out.key~=y.out.key then return x.out.key<y.out.key end
            if x.total==nil or y.total==nil then return x.total~=nil end
            return x.total/x.out.qty<y.total/y.out.qty
        end)
    end
    return ranked
end
function A.marketStats()
    local by={}
    local function group(r)
        local v=by[r.key] or {key=r.key,asks=0,units=0,wanted=0,requests=0}
        by[r.key]=v return v
    end
    for _,r in ipairs(A.db.quotes) do
        if r.at>A.now()-7*86400 then
            local v=group(r)
            v.asks=v.asks+1 v.units=v.units+r.qty
            if not r.mats then
                v.latest=v.latest or r.fee/r.qty
                v.first=r.fee/r.qty
                v.samples=(v.samples or 0)+1
            end
        end
    end
    for _,r in ipairs(A.db.demand) do
        if r.at>A.now()-7*86400 then
            local v=group(r)
            v.wanted=v.wanted+r.qty v.requests=v.requests+1
        end
    end
    local out={}
    for _,v in pairs(by) do out[#out+1]=v end
    table.sort(out,function(a,b)
        if a.wanted==b.wanted then return a.asks>b.asks end
        return a.wanted>b.wanted
    end)
    return out
end
function A.suggest(o,cost,credit)
    local seen={}
    for _,r in ipairs(A.db.quotes) do
        if r.key==o.out.key and not r.mats and r.at>=A.now()-7*86400 then
            seen[#seen+1]=r.fee/r.qty
        end
    end
    table.sort(seen)
    local n=#seen
    local median=n>0 and (seen[math.floor((n+1)/2)]+seen[math.ceil((n+1)/2)])/2 or nil
    local floor=cost and credit and math.max(0,math.ceil(cost/10)+cost-credit)
    local market=median and credit and math.max(0,math.floor(median*o.out.qty-credit+.5))
    local fee=market and math.max(market,floor or 0) or floor
    if fee and fee>A.MAX then fee=nil end
    return fee,n,market,floor
end
function A.badgeEvent(kind)
    if kind=="stock" and not A.db.alerts.stock then return end
    if A.window and A.window:IsShown() then return end
    A.s.unread=math.min(99,(A.s.unread or 0)+1)
    A.updateBadge()
end
function A.updateBadge()
    local b=A.launcher
    if not b then return end
    if not A.badgeFrame and A.s.unread>0 and not A.db.noBadge then
        local f=A.box(b,0,0,15,14,"deep")
        f:ClearAllPoints() f:SetPoint("TOPRIGHT",b,"TOPRIGHT",2,2)
        f.label=A.label(f,0,0,15,14,"","gold","GameFontNormalSmall")
        f.label:SetJustifyH("CENTER")
        A.badgeFrame=f
    end
    local f=A.badgeFrame
    if not f then return end
    if A.db.noBadge or A.s.unread==0 then f:Hide()
    else f.label:SetText(A.s.unread>9 and "9+" or tostring(A.s.unread)) f:Show() end
end
function A.template(o)
    if #A.db.templates>=40 then return nil,"Remove a template first." end
    if not A.valid(o) then return nil,"Check the item and materials first." end
    local t={out=A.copy(o.out),mats=A.copy(o.mats),fee=o.fee,id=A.newID(),recipe=o.recipe}
    table.insert(A.db.templates,1,t)
    return t
end
function A.restockCheck()
    local bags
    for _,t in ipairs(A.db.templates) do
        if t.min then
            bags=bags or A.bags()
            if not bags or bags.unknown then return end
            local have=bags[t.out.key] and bags[t.out.key].count or 0
            if have<t.min then
                if not A.s.lowStock[t.id] then A.notify("restock","Restock   /   "..A.title(t.out).."   /   "..have.." of "..t.min) end
                A.s.lowStock[t.id]=true
            else A.s.lowStock[t.id]=nil end
        end
    end
end
local events=CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("PLAYER_MONEY")
events:SetScript("OnEvent",function(_,event)
    if not A.s then return end
    if event=="PLAYER_LOGIN" then A.account() A.updateBadge() end
    if event~="PLAYER_MONEY" then A.restockCheck() end
    N.dirty=true
end)
