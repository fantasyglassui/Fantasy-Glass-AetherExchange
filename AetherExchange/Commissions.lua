-- Realm extension for buyer orders. Keep the 2.1 stock protocol unchanged.
-- Buyer-authored records never enter the stock inbox or authorize a trade.
local _,A=...
local N=A.net
local R=N.realm
local C={serial=0}
A.commissions=C
local function changed()
    C.serial=A.newID()
    C.cached=nil
    N.dirty=true
end
function C.active(realmOnly)
    for _,o in pairs(A.s.posts) do if not realmOnly or not o.guild then return true end end
    return false
end
function C.disconnect(key,boardOnly)
    A.s.profiles[key]=nil
    if not boardOnly then A.crafting.clearServices(key) end
    for ref,o in pairs(A.s.orders) do
        if not o.guild and o.seller:lower()==key then A.s.orders[ref]=nil end
    end
    N.dirty=true
end
function C.reset()
    for k,o in pairs(A.s.orders) do if not o.guild then A.s.orders[k]=nil end end
    A.s.profiles={} A.s.services={} C.cached=nil
end
function C.post(out,mats,fee,guild)
    if guild and (not N.active() or not N.guild()) then return nil,"Join a guild and enable the market first." end
    if not guild and not R.enabled() then return nil,"Enable Realm to post a crafting order." end
    for _,q in pairs(A.s.contracts) do
        if q.buying and q.reserved and q.o.out.key==out.key then return nil,"A craft is already reserved for this item." end
    end
    if #A.keys(A.s.posts)>=5 then return nil,"Close an order first. Five can be active." end
    for _,other in pairs(A.s.posts) do
        if other.out.key==out.key then return nil,"An order for this item is already open." end
    end
    local now=A.now()
    local o={out=A.copy(out),seller=A.me(),checked=now,expires=now+900,rev=1,mode="A",
        mats=A.copy(mats),fee=fee,id=A.newID()}
    local valid,why=A.valid(o)
    if not valid then return nil,why end
    if A.capacity(o,A.bags(),false)=="Does not fit one trade" then return nil,"Order is too large for one trade." end
    o.guild=guild or nil
    A.s.posts[o.id]=o
    if guild then
        if not A.crafting.sendGuild(o,now) then A.s.posts[o.id]=nil return nil,"Guild message was not queued." end
    else changed() R.refresh(now) end
    return o
end
function C.close(o,winner)
    if o and A.s.posts[o.id]==o then
        A.six.closed(o)
        A.plus.orderClosed(o,winner)
        A.jobs4.close(o,winner)
        A.s.posts[o.id]=nil
        if o.guild then
            if A.crafting.sameGuild(o) then N.send("GUILD",nil,"YW "..o.id,true,function() return A.crafting.sameGuild(o) end) end
            N.dirty=true
        else changed() end
    end
end
function C.match(o,offer)
    if o.out.key~=offer.out.key or o.out.qty~=offer.out.qty or offer.fee>o.fee or #o.mats~=#offer.mats then return false end
    local need={}
    for _,m in ipairs(o.mats) do need[m.key]=m.qty end
    for _,m in ipairs(offer.mats) do if need[m.key]~=m.qty then return false end end
    return true
end
function C.reserved(o,id)
    local post=id and A.s.posts[id]
    if post and C.match(post,o) then C.close(post) end
end
function C.respond(o)
    if o.auction then return nil,"Use Reverse auctions to submit a bid." end
    if not N.active() or (o.guild and not A.crafting.sameGuild(o)) or (not o.guild and not R.has(o.seller)) or A.s.orders[A.ref(o)]~=o or o.expires<=A.now() or o.lease<=A.now() then
        return nil,"Order unavailable. Refresh the board."
    end
    return C.fulfil(o,o.fee)
end
function C.fulfil(o,fee)
    local me=A.me()
    local d={seller=me,out=A.copy(o.out),mats=A.copy(o.mats),fee=fee}
    local bags=A.bags()
    if not bags or not bags[d.out.key] or bags[d.out.key].count<d.out.qty then
        return nil,"Finish crafting first. The item must be unlocked and tradable in your bags."
    end
    local v,err=A.save(d)
    if not v then return nil,err end
    local ok,why=N.list(v,"One player",o.seller)
    if not ok then A.remove(v) return nil,why end
    return v
end
function C.tick(now)
    for _,o in pairs(A.s.posts) do if o.expires<=now then C.close(o) end end
    for ref,o in pairs(A.s.orders) do
        if o.expires<=now or o.lease<=now then A.s.orders[ref]=nil N.dirty=true end
    end
end
function C.profileChanged() changed() end
local function bulletin(stock)
    if C.cached then return C.cached end
    local share=stock and A.db.profile.share
    local p=A.db.profile
    local profile=share and table.concat({p[1],p[2],p[3]},",") or "-"
    local public={}
    for id,o in pairs(A.s.posts) do if not o.guild and not o.auction then public[id]=true end end
    local ids=table.concat(A.keys(public),",")
    local body=profile.." "..(ids=="" and "-" or ids)
    if body~=C.cached then
        C.cached=body C.serial=A.newID()
    end
    return body
end
-- Only send an extension when the owner has information to share or clear.
function C.publish(p,now,hasStock,send)
    local body=bulletin(hasStock)
    if (body~="- -" or p.hadBoard) and (p.boardSent~=C.serial or now-(p.boardAt or 0)>=60) then
        local serial=C.serial
        if send(p,"ZB "..serial.." "..body,function()
            return C.serial==serial and C.cached==body
        end) then
            p.hadBoard=true p.boardSent=serial p.boardAt=now
            if body=="- -" then
                p.clears=(p.clears or 0)+1
                if p.clears>=2 then p.hadBoard=nil end
            else p.clears=nil end
            return true
        end
    end
    for id in pairs(p.advertised or {}) do
        if p.adUntil>now and not A.s.orders[p.key.."/"..id] and (not p.queries[id] or now>=p.queries[id]+14) then
            if send(p,"ZI "..id,function() return p.advertised and p.advertised[id]~=nil end) then
                p.queries[id]=now return true
            end
        end
    end
end
local function board(p,data,now)
    local serial,prof,ids=data:match("^ZB (%d+) ([%d,%-]+) ([%d,%-]+)$")
    serial=tonumber(serial)
    if not A.int(serial,1,999999999999) or #ids>64 or (p.serialB and (serial<p.serialB or
        serial==p.serialB and p.bodyB~=data)) then return end
    local profile
    if prof~="-" then
        local x,y,z=prof:match("^(%d+),(%d+),(%d+)$")
        x,y,z=tonumber(x),tonumber(y),tonumber(z)
        if not A.int(x,1,#A.jobs) or not A.int(y,1,#A.jobs) or not A.int(z,1,#A.specialties) then return end
        profile={x,y,z}
    end
    local seen,n={},0
    if ids~="-" then
        for raw in (ids..","):gmatch("([^,]*),") do
            local id=tonumber(raw)
            if not A.int(id,1,999999999999) or tostring(id)~=raw or seen[id] or n>=5 then return end
            seen[id]=true n=n+1
        end
    end
    for id in pairs(p.advertised or {}) do
        local key=p.key.."/"..id
        local o=A.s.orders[key]
        if not seen[id] then A.s.orders[key]=nil elseif o then o.lease=now+130 end
    end
    if p.serialB~=serial then N.dirty=true p.queries={} end
    p.seen=now p.serialB=serial p.bodyB=data p.advertised=seen p.adUntil=now+130
    A.s.profiles[p.key]=profile
end
function C.receive(p,data,now,send)
    if data:sub(1,3)=="ZB " then board(p,data,now) return end
    local id=tonumber(data:match("^ZI (%d+)$"))
    if id then
        local o=A.s.posts[id]
        if not o or o.guild or o.auction or o.expires<=now then return end
        p.boardReply=p.boardReply or {}
        if (p.boardReply[id] or 0)+6>now then return end
        if send(p,"ZO "..A.pack(o),function() return A.s.posts[id]==o and o.expires>A.now() end) then
            p.boardReply[id]=now
        end
        return
    end
    local raw=data:match("^ZO (L .+)$")
    if not raw or not p.advertised or now>=p.adUntil then return end
    id=tonumber(raw:match("^L %S+ (%d+) "))
    if not id or not p.advertised[id] or not p.queries[id] or A.s.orders[p.key.."/"..id] then return end
    local o=A.decode(raw,now,p.name)
    if not o or o.mode~="A" or o.rev~=1 or A.pack(o)~=raw or #A.keys(A.s.orders)>=400 then return end
    o.lease=p.adUntil
    A.s.orders[A.ref(o)]=o N.dirty=true
    A.logDemand(o)
    A.notify("order","Crafting order   /   "..A.showItem(o.out).."   /   "..A.amount(o.fee))
end
