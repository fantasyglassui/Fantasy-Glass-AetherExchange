local _,A=...
local N=A.net
local P={}
A.plus=P
function P.init(db,s)
    for _,k in ipairs({"shopping","recent","trust","blocked","limits","records","supplies","expenses"}) do
        if type(db[k])~="table" then db[k]={} end
    end
    for _,k in ipairs({"cart","confirmations","matches","alerts5","projects","closedProjects"}) do s[k]={} end
    s.wishes={}
    A.six.init(db,s)
    if not db.exportRealm then AetherExchangeDigest=nil end
end
function P.recent(query)
    local v=A.trim(query)
    if v=="" then return end
    v=A.key(v) or v:gsub("[|%c]","")
    if #v>90 then return end
    local list=A.db.recent
    for i=#list,1,-1 do if list[i]:lower()==v:lower() then table.remove(list,i) end end
    table.insert(list,1,v)
    if #list>10 then table.remove(list) end
end
function P.lot(o)
    if not o or not o.live or o.status~="Available" or not A.available(o,A.now()) or N.blocked(o.seller)
        or A.s.inbox[A.ref(o)]~=o then return end
    return true
end
function P.get(entry)
    local o=A.s.inbox[entry.ref]
    if P.lot(o) and entry.rev==o.rev and entry.raw==A.pack(o) then return o end
end
function P.entry(o)
    return {ref=A.ref(o),out=A.copy(o.out),seller=o.seller,fee=o.fee,rev=o.rev,raw=A.pack(o),mats=A.copy(o.mats)}
end
function P.add(o)
    if not P.lot(o) then return nil,"Listing changed. Refresh the market." end
    local list=A.s.cart
    for _,v in ipairs(list) do
        if v.ref==A.ref(o) then return nil,"Remove the previous lot from the cart first." end
    end
    if #list>=32 then return nil,"Your cart holds up to 32 lots." end
    list[#list+1]=P.entry(o)
    return true
end
function P.cartStats(list)
    local fees,valid,requirements,stale=0,0,{},0
    for _,e in ipairs(list) do
        local o=P.get(e)
        if o then
            valid=valid+1 fees=fees+o.fee
            for _,m in ipairs(o.mats) do requirements[m.key]=(requirements[m.key] or 0)+m.qty end
        else stale=stale+1 end
    end
    local rows={}
    for _,key in ipairs(A.keys(requirements)) do rows[#rows+1]={key=key,qty=requirements[key]} end
    local cost=A.valuation(rows)
    return {fees=fees,total=cost and fees+cost,stale=stale,valid=valid,plan=A.plan(rows,A.bags()),rows=rows}
end
function P.want(list,row)
    for _,r in ipairs(list) do
        if r.key==row.key then
            if r.qty+row.qty>99999 then return nil,"Maximum quantity is 99999." end
            r.qty=r.qty+row.qty return true
        end
    end
    if #list>=32 then return nil,"Use up to 32 different items." end
    list[#list+1]={key=row.key,qty=row.qty}
    return true
end
function P.saveList(name,rows)
    name=A.trim(name):gsub("[|%c]","")
    if name=="" or #rows==0 then return nil,"Enter a name and at least one item." end
    if #A.db.shopping>=20 then return nil,"Remove a saved list first." end
    for _,v in ipairs(A.db.shopping) do if v.name:lower()==name:lower() then return nil,"Choose a unique list name." end end
    table.insert(A.db.shopping,1,{name=name,rows=A.copy(rows)})
    return true
end
-- Exact whole-lot subset search. Each reachable quantity retains its cheapest path.
-- Cap work, not correctness: callers see an explicit limit instead of a guessed minimum.
local function optimize(rows,existing,mode,allowed,budget)
    local byKey,cache,skip={},{},{}
    for _,e in ipairs(existing or {}) do skip[e.ref]=true end
    for _,r in ipairs(rows) do byKey[r.key]={} end
    for _,o in ipairs(A.search("")) do
        local group=byKey[o.out.key]
        if group and P.lot(o) and not skip[A.ref(o)] and (not allowed or allowed[o.seller]) then
            local v=A.valuation(o.mats,cache)
            if v and v<=9007199254740991-o.fee then group[#group+1]={o=o,cost=o.fee+v}
            else group.unknown=true end
        end
    end
    local result={entries={},missing={},unknown=false,cost=0}
    for _,r in ipairs(rows) do
        local group=byKey[r.key]
        local dp,keys={[0]={cost=0,n=0,qty=0}},{0}
        if group.unknown then result.unknown=true end
        for _,v in ipairs(group) do
            table.sort(keys)
            for i=#keys,1,-1 do
                budget.n=budget.n+1
                if budget.n>160000 then return nil,"Too many combinations. Reduce quantities or split the list." end
                local prev=dp[keys[i]]
                local qty=prev.qty+v.o.out.qty
                local k=math.min(r.qty,qty)
                local cost=prev.cost+v.cost
                local old=dp[k]
                local better=not old or cost<old.cost or cost==old.cost and
                    (qty<old.qty or qty==old.qty and prev.n+1<old.n)
                if mode==2 and old and prev.n+1~=old.n then better=prev.n+1<old.n end
                if keys[i]<r.qty and better then
                    if not old then keys[#keys+1]=k end
                    dp[k]={cost=cost,prev=prev,o=v.o,n=prev.n+1,qty=qty}
                end
            end
        end
        local best=dp[r.qty]
        if not best then result.missing[#result.missing+1]=r
        else
            if result.cost>9007199254740991-best.cost then return nil,"Total outside the supported range." end
            result.cost=result.cost+best.cost
            while best.o do
                result.entries[#result.entries+1]=P.entry(best.o)
                best=best.prev
            end
        end
    end
    if #result.entries>32 then return nil,"Split the list into smaller purchases. A cart holds 32 lots." end
    return result
end
-- Exact minimum number of sellers for all coverable item types. Bound subset and lot work.
function P.optimize(rows,existing,mode)
    local budget={n=0}
    local all,err=optimize(rows,existing,mode,nil,budget)
    if not all or mode~=3 then return all,err end
    local needed,sellers,skip={},{},{}
    for _,r in ipairs(rows) do needed[r.key]=true end
    for _,r in ipairs(all.missing) do needed[r.key]=nil end
    if not next(needed) then return all end
    for _,e in ipairs(existing or {}) do skip[e.ref]=true end
    for _,v in ipairs(A.search("")) do
        if needed[v.out.key] and P.lot(v) and not skip[A.ref(v)] and A.valuation(v.mats) then sellers[v.seller]=true end
    end
    local names=A.keys(sellers)
    if #names>12 then return nil,"Over 12 eligible sellers. Split the list or choose lowest cost." end
    local best,problem
    local chosen={}
    local function pick(i,n)
        if problem then return end
        if n==0 then
            local candidate,why=optimize(rows,existing,1,chosen,budget)
            if not candidate then problem=why return end
            if #candidate.missing==#all.missing and (not best or candidate.cost<best.cost) then best=candidate end
            return
        end
        for j=i,#names-n+1 do
            chosen[names[j]]=true pick(j+1,n-1) chosen[names[j]]=nil
        end
    end
    for n=1,#names do
        pick(1,n)
        if problem then return nil,problem end
        if best then best.unknown=all.unknown return best end
    end
    return all
end
function P.totalAlert(o)
    local cap=A.db.limits[o.out.key]
    if not cap or not P.lot(o) then return end
    local v=A.valuation(o.mats)
    if not v then return end
    local k=A.ref(o)
    local total=o.fee+v
    local old=A.s.alerts5[k]
    A.s.alerts5[k]={total=total,expires=o.expires}
    if total<=cap and (not old or total<old.total) then
        A.six.priceHit(o,total)
        A.notify("price","Total cost   /   "..A.showItem(o.out).."   /   "..A.amount(total))
    end
end
function P.match()
    local items=A.search("")
    local out,seen={},{}
    local bags
    local function add(o,label,lot,kind)
        local key=kind.."/"..A.ref(o).."/"..(lot and A.ref(lot).."/"..lot.rev or "")
        out[#out+1]={order=o,label=label,lot=lot,key=key}
        seen[key]=true
        if not A.s.matches[key] then
            A.notify("matches",label.."   /   "..A.showItem(o.out))
        end
    end
    for _,order in pairs(A.s.posts) do
        for _,o in ipairs(items) do
            if P.lot(o) and A.commissions.match(order,o) then add(order,"Stock for your order",o,"buy") end
        end
    end
    for _,o in pairs(A.s.orders) do
        if o.lease>A.now() and o.expires>A.now() then
            bags=bags or A.bags()
            local b=bags and bags[o.out.key]
            if b and b.count>=o.out.qty then add(o,"In your bags",nil,"sell")
            elseif A.s.known[o.out.key] or A.db.supplies[o.out.key] then add(o,"Recipe known",nil,"craft") end
        end
    end
    table.sort(out,function(a,b)
        if a.order.out.key~=b.order.out.key then return a.order.out.key<b.order.out.key end
        if a.lot and b.lot and a.lot.fee~=b.lot.fee then return a.lot.fee<b.lot.fee end
        return a.key<b.key
    end)
    A.s.matches=seen A.s.suggestions=out
    return out
end
-- Retain only fixed-yield, single-choice schematics. Never call a craft or purchase API.
function P.learn(key,yield,rows,job)
    if not A.key(key) or not A.int(yield,1,99999) or #rows<1 or #rows>12 then return end
    local inputs={}
    for _,r in ipairs(rows) do
        if not A.key(r.key) or not A.int(r.qty,1,99999) then return end
        inputs[#inputs+1]={key=r.key,qty=r.qty}
    end
    A.db.supplies[key]={yield=yield,rows=inputs,job=job or "Craft"}
end
function P.chain(out,bags)
    local stock,remaining,stages,path,totals={},{},{},{},{}
    if not bags or bags.unknown then return nil,"Cannot read bags. Check materials manually." end
    for k,v in pairs(bags) do if type(v)=="table" then stock[k]=v.count end end
    local steps=0
    local function need(key,n,depth)
        steps=steps+1
        if depth>12 or steps>500 or path[key] or not A.int(n,1,99999999) then return false end
        local used=depth==0 and 0 or math.min(n,stock[key] or 0)
        stock[key]=(stock[key] or 0)-used n=n-used
        if n==0 then return true end
        local recipe=A.db.supplies[key]
        if not recipe then
            totals[key]=(totals[key] or 0)+n
            return true
        end
        path[key]=true
        local times=math.ceil(n/recipe.yield)
        for _,r in ipairs(recipe.rows) do if not need(r.key,times*r.qty,depth+1) then return false end end
        path[key]=nil
        stock[key]=stock[key]+times*recipe.yield-n
        stages[#stages+1]={key=key,qty=times*recipe.yield,times=times,job=recipe.job}
        return true
    end
    if not A.db.supplies[out.key] then return nil,"Scan the profession that makes this item first." end
    if not need(out.key,out.qty,0) then return nil,"Circular or oversized chain. Check the recipe manually." end
    for _,k in ipairs(A.keys(totals)) do remaining[#remaining+1]={key=k,qty=totals[k]} end
    return {stages=stages,buy=remaining,cost=A.valuation(remaining)}
end
