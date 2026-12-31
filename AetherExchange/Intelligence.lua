local _,A=...
local X,P,N=A.six,A.plus,A.net
local day=86400
function X.money(n)
    if not n then return "Unknown" end
    return (n<0 and "-" or "")..A.amount(math.floor(math.abs(n)+.5))
end
local function median(t)
    if #t==0 then return end
    table.sort(t)
    return math.floor((t[math.ceil(#t/2)]+t[math.floor(#t/2)+1])/2+.5)
end
function X.history(key,n)
    local today=math.floor(A.now()/day)
    local bins,all={},{}
    for i=1,n do bins[i]={} end
    for _,r in ipairs(A.db.quotes) do
        local i=math.floor(r.at/day)-today+n
        if bins[i] and r.key==key and not r.mats then
            local value=r.fee/r.qty
            table.insert(bins[i],value) all[#all+1]=value
        end
    end
    local b={n=#all,mid=median(all),max=1,points={}}
    for i,bin in ipairs(bins) do
        local v=median(bin)
        if v then
            b.first=b.first or v b.last=v b.max=math.max(b.max,v)
            b.points[i]={price=v,count=#bin,at=(today-n+i)*day}
        end
    end
    return b
end
function X.rating(o,cache)
    local key=o.out.key
    local h=cache and cache[key] or X.history(key,7)
    if cache then cache[key]=h end
    local ah=A.unit(key)
    local ref=ah or h.n>=3 and (h.points[7] or h.points[6]) and h.mid or nil
    local mats=A.valuation(o.mats)
    local total=mats and o.fee+mats
    local t={total=total,ah=ah,mid=h.mid,n=h.n,ref=ref,kind=ah and (A.s.prices[key]~=nil and "Manual" or "Auctionator") or "7d median"}
    if ref and ref>0 and total and ref*o.out.qty<=9007199254740991 then
        t.save=ref*o.out.qty-total
        t.ratio=total/(ref*o.out.qty)
        t.label=t.ratio<=.9 and "Deal" or t.ratio>=1.1 and "High" or "Fair"
        t.color=t.ratio<=.9 and "green" or t.ratio>=1.1 and "alert" or "gold"
        t.risk=t.ratio>=3 or t.ratio<=.15
    end
    return t
end
function X.deals()
    local list,cache={},{}
    for _,o in ipairs(A.search("")) do
        if P.lot(o) then
            local t=X.rating(o,cache)
            if t.save and t.save>0 then t.o=o list[#list+1]=t end
        end
    end
    table.sort(list,function(a,b) return a.save>b.save end)
    return list
end
function X.replacements(e)
    local list={}
    for _,o in ipairs(A.search(e.out.key)) do
        if P.lot(o) and o.out.key==e.out.key and o.out.qty>=e.out.qty then
            local used=false
            for _,r in ipairs(A.s.cart) do if r~=e and r.ref==A.ref(o) then used=true end end
            if not used then
                local t=X.rating(o)
                list[#list+1]={o=o,entry=P.entry(o),cost=t.total}
            end
        end
    end
    table.sort(list,function(a,b) return (a.cost or math.huge)<(b.cost or math.huge) end)
    return list
end
function X.remember(pin,ticket)
    if not ticket then return end
    pin.ticket6=ticket
    if not A.db.keepHistory then return end
    local t=pin.terms
    A.db.recovery6={partner=pin.partner,selling=pin.selling,untilTime=t.untilTime or t.expires,
        out=A.copy(t.out),fee=t.fee,mats=A.copy(t.mats),id=t.id,rev=t.rev,ticket=ticket}
end
function X.recoveries()
    local r=A.db.recovery6
    if not r or not A.db.keepHistory or A.now()>=r.untilTime or A.s.pin or A.s.pending or N.blocked(r.partner) then return end
    if r.selling then
        for _,o in ipairs(A.s.localOffers) do
            if o.id==r.id and o.status=="Needs review" and A.commissions.match(r,o) and o.fee==r.fee then return r,o end
        end
    else
        for _,o in ipairs(A.search(r.out.key)) do
            if P.lot(o) and o.seller==r.partner and A.commissions.match(r,o) and o.fee==r.fee then return r,o end
        end
    end
    return r
end
function X.pulse()
    local now=A.now()
    local map,hours={},{}
    for i=1,24 do hours[i]=0 end
    local function row(r)
        local t=map[r.key] or {key=r.key,want=0,stock=0,sold=0,done=0,asks=0}
        map[r.key]=t
        return t
    end
    for _,r in ipairs(A.db.quotes) do
        if r.realm and now-r.at<=7*day then
            local t=row(r) t.asks=t.asks+1
            local h=math.floor(r.at/3600)%24+1 hours[h]=hours[h]+1
        end
    end
    for _,r in ipairs(A.db.demand) do
        if now-r.at<=7*day then
            local t=row(r) t.want=t.want+r.qty
            local h=math.floor(r.at/3600)%24+1 hours[h]=hours[h]+1
        end
    end
    for _,o in ipairs(A.search("")) do
        if P.lot(o) and o.channel=="REALM" then local t=row(o.out) t.stock=t.stock+o.out.qty end
    end
    for _,r in ipairs(A.db.receipts) do
        if now-r.at<=7*day then
            local t=row(r.out) t.done=t.done+r.out.qty
            if r.sold then t.sold=t.sold+r.out.qty end
        end
    end
    return map,hours
end
function X.crafts()
    local bags=A.bags()
    if not bags or bags.unknown then return nil,"Cannot verify bags. Recheck your inventory." end
    local list,cache={},{}
    local by=X.pulse()
    for key,r in pairs(A.db.supplies) do
        local out={key=key,qty=r.yield}
        local plan=A.plan(r.rows,bags)
        local value=A.valuation(r.rows,cache)
        local price=A.unit(key)
        local h=X.history(key,7)
        local ref=price or (h.points[7] or h.points[6]) and h.mid
        local income=ref and ref*r.yield
        if income and income>9007199254740991 then income=nil end
        local rec=value and math.max(value+math.ceil(value/10),income or 0)
        local b=by[key] or {}
        list[#list+1]={out=out,job=r.job,plan=plan,rows=r.rows,cost=value,price=income,
            profit=income and value and income-value,fee=rec and rec<=A.MAX and rec or nil,
            want=b.want or 0,stock=b.stock or 0,source=price and (A.s.prices[key]~=nil and "Manual" or "Auctionator") or "7d median"}
    end
    table.sort(list,function(a,b)
        if a.plan.short~=b.plan.short then return not a.plan.short end
        if a.profit==b.profit then return a.want>b.want end
        return (a.profit or -math.huge)>(b.profit or -math.huge)
    end)
    return list
end
function X.restock()
    local list={}
    local bags=A.bags()
    if not bags or bags.unknown then return list end
    for k,r in pairs(X.pulse()) do
        local n=bags[k] and bags[k].count or 0
        if r.sold>n then r.have=n r.need=r.sold-n list[#list+1]=r end
    end
    table.sort(list,function(a,b) return a.need>b.need end)
    return list
end
function X.customers(guild)
    local by,list={},{}
    for _,r in ipairs(A.db.receipts) do
        if r.partner and (guild and not r.sold and r.project and r.guild==guild or not guild and r.sold) then
            local k=r.partner
            local t=by[k]
            if not t then
                t={who=k,n=0,units=0,fees=0,both=0,last=r.at} by[k]=t list[#list+1]=t
            end
            t.n=t.n+1 t.units=t.units+r.out.qty t.fees=t.fees+r.fee
            if r.both then t.both=t.both+1 end
        end
    end
    table.sort(list,function(a,b) return a.n>b.n end)
    return list
end
function X.health()
    if not N.active() then return "Paused","dim" end
    if not N.realm.enabled() then return "Realm off","dim" end
    if N.congested and N.congested>A.now() or #N.queue>35 then return "Slowing down","alert" end
    local n=N.realm.count()
    if n==0 then return "Discovering","gold" end
    if #N.queue>0 then return n.." peers / syncing","gold" end
    return n.." connected","aqua"
end
