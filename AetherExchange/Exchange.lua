-- Per-character preferences, local observations and cost calculations.
local _,A=...
local N=A.net
A.jobs={"Unspecified","Alchemy","Blacksmithing","Cooking","Enchanting","Engineering","First Aid","Fishing",
    "Herbalism","Leatherworking","Mining","Skinning","Tailoring","Jewelcrafting","Inscription","Other"}
A.specialties={"General","Armour","Weapons","Bags","Consumables","Reagents","Tools","Accessories","Gathering","Custom work"}
A.kinds={"All categories","Weapons","Armour","Consumables","Materials","Bags","Recipes","Other"}
A.rarity={"Any quality","Poor","Common","Uncommon","Rare","Epic","Legendary","Artifact","Heirloom"}
local kinds={[2]=2,[4]=3,[0]=4,[7]=5,[5]=5,[1]=6,[9]=7}
local function stamp(t) return math.floor(t/86400) end
local function ledger(e,day,fee)
    e.total=e.total+fee
    e.days[day]=(e.days[day] or 0)+fee
end
function A.initExchange(db)
    for _,key in ipairs({"watch","sellers","quotes","alerts","profile"}) do
        if type(db[key])~="table" then db[key]={} end
    end
    local p=db.profile
    for i=1,3 do
        if not A.int(p[i],1,i==3 and #A.specialties or #A.jobs) then p[i]=1 end
    end
    if not A.int(db.zoom,75,120) then db.zoom=100 end
    if type(db.earnings)~="table" or type(db.earnings.days)~="table" then
        db.earnings={days={},total=0}
        for _,h in ipairs(type(db.history)=="table" and db.history or {}) do
            if h.outcome=="Sale / Completed (self-reported)" and type(h.date)=="number" and A.int(h.fee,0,A.MAX) then
                ledger(db.earnings,stamp(h.date),h.fee)
            end
        end
    end
    local s=A.s
    s.materials={} s.profiles={} s.orders={} s.posts={} s.observed={}
    s.notices={} s.filters={} s.sequence=0
    A.initFour(db,s)
end
function A.clearLedger()
    if A.s.shop6 and A.s.shop6.claim>0 then A.six.closeShop() end
    AetherExchangeMerchantDigest=nil
    for _,r in ipairs(A.db.plans7) do r.credits={} end
    A.seven.mark(true)
    A.db.history={} A.db.earnings={total=0,days={}}
    A.db.records={} A.db.expenses={} A.db.recovery6=nil A.s.confirmations={}
    A.db.receipts={} A.db.trading={initialized=true,bought=0,sold=0,spent=0} A.account()
end
function A.recordFees(p,result)
    A.receipt(p,result)
    if p.selling and result=="Completed" then
        local day=stamp(A.now())
        local e=A.db.earnings
        ledger(e,day,p.terms.fee)
        for d in pairs(e.days) do if d<day-30 then e.days[d]=nil end end
    end
end
function A.totals()
    local day=stamp(A.now())
    local e=A.db.earnings
    local week=0
    for i=0,6 do week=week+(e.days[day-i] or 0) end
    return e.days[day] or 0,week,e.total
end
function A.keys(t)
    local list={}
    for k in pairs(t) do list[#list+1]=k end
    table.sort(list)
    return list
end
function A.favourite(o)
    return A.db.watch[o.out.key] or A.db.sellers[o.seller:lower()]
end
function A.notify(kind,text)
    local db=A.db
    if db.alerts[kind]==false then return end
    local list=A.s.notices
    A.plus.sound(kind)
    A.badgeEvent(kind)
    table.insert(list,1,{time=A.now(),text=text,kind=kind})
    if #list>30 then table.remove(list) end
    if (kind~="stock" or db.alerts.stock) and A.popup then A.popup(text) end
end
function A.observed(o)
    local s=A.s
    local now=A.now()
    local id=A.ref(o).."/"..o.rev
    s.sequence=s.sequence+1 o.sequence=s.sequence
    if s.observed[id] then return end
    s.observed[id]=o.expires
    for k,expires in pairs(s.observed) do if now>=expires then s.observed[k]=nil end end
    -- No seller name, private price or buyer details in saved observations.
    if o.channel~="WHISPER" and not A.db.noQuotes and A.seven.sample(o,now) then
        local log=A.db.quotes
        if #o.mats==0 then
            for _,r in ipairs(log) do
                if r.key==o.out.key and now-r.at<604800 and not r.mats then
                    o.cheaper=o.fee/o.out.qty<r.fee/r.qty
                    break
                end
            end
        end
        table.insert(log,1,{key=o.out.key,qty=o.out.qty,fee=o.fee,at=now,realm=o.channel=="REALM",mats=#o.mats>0})
        if #log>600 then table.remove(log) end
    end
    if A.db.limits[o.out.key] then A.plus.totalAlert(o) return end
    local threshold=A.db.targets[o.out.key]
    if threshold then
        if o.fee>threshold then return end
        A.six.priceHit(o,o.fee)
        A.notify("price","Price alert   /   "..A.showItem(o.out).."   /   "..A.amount(o.fee))
        return
    end
    local hot=A.favourite(o)
    A.notify(hot and "favourite" or "stock",(hot and "Favourite" or "New listing").."   /   "..A.showItem(o.out).."   /   "..A.amount(o.fee))
end
function A.facts(who)
    if not who then return {} end
    if A.me()==who then return A.db.profile end
    return A.s.profiles[who:lower()] or {}
end
function A.filtered(query)
    local list=A.search(query or "")
    local f=A.s.filters
    local out={}
    for _,o in ipairs(list) do
        local info=A.resolve(o.out.key) or {}
        local p=A.facts(o.seller)
        local job=f.job or 1
        if (not f.min or o.fee>=f.min) and (not f.max or o.fee<=f.max)
          and ((f.quality or 1)==1 or info.quality==f.quality-2)
          and ((f.kind or 1)==1 or (kinds[info.classID] or 8)==f.kind)
          and (job==1 or p[1]==job or p[2]==job)
          and (not f.saved or A.favourite(o))
          and ((f.mats or 1)==1 or (f.mats==2 and #o.mats==0) or (f.mats==3 and #o.mats>0)) then
            local match=not f.reagent
            for _,m in ipairs(o.mats) do
                if f.reagent and (m.key==f.reagent or (not A.key(f.reagent) and A.title(m):lower():find(f.reagent,1,true))) then match=true end
            end
            if match then out[#out+1]=o end
        end
    end
    if f.sort==2 then table.sort(out,function(x,y) return x.fee<y.fee end)
    elseif f.sort==3 then table.sort(out,function(x,y) return (x.sequence or 0)>(y.sequence or 0) end)
    elseif f.sort==4 then table.sort(out,function(x,y) return x.fee/x.out.qty<y.fee/y.out.qty end) end
    return A.rank(out)
end
function A.basket(id,o)
    if A.s.materials[id] then A.s.materials[id]=nil return "Removed from materials." end
    if not o or #o.mats==0 then return "This lot has no required materials." end
    if #A.keys(A.s.materials)>=50 then return "Remove an order before adding another." end
    A.s.materials[id]={out=A.copy(o.out),mats=A.copy(o.mats),rev=o.rev}
    return "Added this lot to Materials. Counts update from your bags."
end
function A.combined()
    local totals,rows={},{}
    for _,o in pairs(A.s.materials) do
        for _,m in ipairs(o.mats) do totals[m.key]=(totals[m.key] or 0)+m.qty end
    end
    for _,key in ipairs(A.keys(totals)) do rows[#rows+1]={key=key,qty=totals[key]} end
    return A.plan(rows,A.bags())
end
-- Prices in copper. Skip totals when even one component is unknown.
function A.value(rows,prices)
    local result=0
    for _,r in ipairs(rows) do
        local n=prices[r.key]
        if not A.int(n,0,A.MAX) or n>math.floor((9007199254740991-result)/r.qty) then return end
        result=result+n*r.qty
    end
    return result
end
function A.cost(o,prices,cost)
    local mats=A.value(o.mats,prices)
    local ah=A.value({o.out},prices)
    local total=mats and mats<=9007199254740991-o.fee and mats+o.fee or nil
    return {mats=mats,ah=ah,total=total,savings=ah and total and ah-total,
        profit=cost and total and total-cost}
end
function A.relist(o)
    local prior=o.expired
    if not prior or o.status~="Withdrawn" then return nil,"Open this lot and review it first." end
    if prior.scope=="Realm" and not N.realm.enabled() then return nil,"Enable Realm before relisting." end
    o.status="Needs review"
    local ok,err=N.list(o,prior.scope,prior.player)
    if not ok then o.status="Withdrawn" return nil,err end
    o.expired=nil
    return true
end
function A.batch(selected,scope)
    local keys=A.keys(selected)
    if #keys==0 or #keys>12 then return nil,"Select between one and twelve lots." end
    if scope~="Realm" and scope~="Guild" and scope~="Group" then return nil,"Select Realm, Guild or Group." end
    if not N.active() or (scope=="Realm" and not N.realm.enabled()) or (scope=="Guild" and not N.guild())
        or (scope=="Group" and not N.group()) then return nil,"This audience is unavailable." end
    local bags=A.bags()
    if not bags then return nil,"Cannot read bags. Check them and retry." end
    local active=0
    local rows={}
    for _,o in ipairs(A.s.localOffers) do
        if o.route then active=active+1 end
        if selected[o.out.key] and A.available(o,A.now()) then return nil,"Already listed. Check "..A.title(o.out).."." end
    end
    if active+#keys>12 or #A.s.localOffers+#keys>100 then return nil,"Your stock list is full. Select fewer items." end
    for _,k in ipairs(keys) do
        local d=selected[k]
        local out,why=A.row(k,tonumber(d.qty))
        if not out then return nil,why end
        if not bags[k] or bags[k].count<out.qty then return nil,"Check bag quantity for "..A.title(out).."." end
        local o={out=out,mats={},seller=A.me(),fee=A.money(d.fee)}
        local ok,err=A.valid(o)
        if not ok then return nil,err end
        if A.capacity(o,bags,true)~="Fits by stack count" then return nil,"Check stack capacity before listing." end
        rows[#rows+1]=o
    end
    local added={}
    for _,row in ipairs(rows) do
        local o,err=A.save(row)
        if o then added[#added+1]=o end
        local ok
        if o then ok,err=N.list(o,scope) end
        if not ok then
            for _,v in ipairs(added) do if v.route then A.withdraw(v) end A.remove(v) end
            return nil,err
        end
    end
    return #added
end
