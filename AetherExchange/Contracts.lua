-- Buyer-selected quotes are separate from the final, stock-backed trade.
local _,A=...
local N,C=A.net,A.commissions
local J={}
A.jobs4=J
local function ref(name,id,oid) return name:lower().."/"..id.."/"..oid end
local function change(q,stage)
    q.stage=stage q.since=A.now() q.last=nil N.dirty=true
end
local function active(q) return A.s.contracts[q.key]==q end
local function make(who,id,o,fee,buying)
    local key=ref(who,id,o.id)
    local q={key=key,id=id,other=who,o=o,fee=fee,buying=buying,untilTime=o.expires,seen=A.now()}
    change(q,buying and "Received" or "Offered")
    A.s.contracts[key]=q
    return q
end
local function wire(q,op)
    local msg=op.." "..q.id.." "..q.o.id.." "..q.fee
    if op=="YQ" then msg=msg.." "..A.pack(q.o) end
    local stage=q.stage
    if N.direct(q.other,msg,op~="YX" and function() return active(q) and q.stage==stage end or nil) then
        q.last=A.now() return true
    end
end
function J.busy() return next(A.s.contracts)~=nil end
function J.cancel(q,silent,handed)
    if not active(q) then return end
    if not handed and q.reserved then A.plus.event(q.other,q.timedOut and "expired" or "cancelled") end
    if not silent then wire(q,"YX") end
    A.s.contracts[q.key]=nil
    if q.buying and q.o.auction and not q.o.sealed then A.six.changed() end
    A.s.ended[q.key]=math.max(A.now()+120,q.o.expires)
    if q.o.pick==q.key then q.o.pick=nil end
    if not handed and q.lot and q.lot.status=="Available" and q.lot.rev==q.lotRevision then
        A.release(q.lot)
    end
    N.dirty=true
end
function J.lost(who)
    for _,q in pairs(A.s.contracts) do
        if q.other:lower()==who:lower() then J.cancel(q,true) end
    end
end
function J.close(o,winner)
    for _,q in pairs(A.s.contracts) do
        if q.o==o and q~=winner then J.cancel(q) end
    end
end
function J.submit(o,fee)
    if o.auction and A.now()>=o.auction then return nil,"Bidding closed." end
    if A.s.orders[A.ref(o)]~=o or o.expires<=A.now() or o.lease<=A.now()
        or not N.active() or (o.guild and not A.crafting.sameGuild(o)) or (not o.guild and not N.realm.has(o.seller)) then
        return nil,"Order closed or buyer unavailable."
    end
    if not o.guild and not N.realm.supportsQuotes(o.seller) then return nil,"Quotes require 4.0. Offer finished stock to this buyer instead." end
    if not A.int(fee,0,o.fee) then return nil,"Enter a fee within the buyer's budget." end
    if #A.keys(A.s.contracts)>=24 then return nil,"Close another quote first." end
    for _,q in pairs(A.s.contracts) do
        if not q.buying and A.ref(q.o)==A.ref(o) then return nil,"You already quoted this order." end
    end
    local q=make(o.seller,A.newID(),o,fee,false)
    if not wire(q,"YQ") then J.cancel(q,true) return nil,"Buyer unavailable." end
    return q
end
function J.choose(q)
    if q.o.auction and A.now()<q.o.auction then return nil,"Wait until bidding closes." end
    if (q.o.guild and not A.crafting.sameGuild(q.o)) or not active(q) or q.stage~="Received" or q.o.pick or q.o.expires<=A.now() or A.s.posts[q.o.id]~=q.o then
        return nil,"Order closed or a different quote is pending."
    end
    q.o.pick=q.key change(q,"Selecting")
    if not wire(q,"YA") then J.cancel(q,true) return nil,"Crafter unavailable." end
    return true
end
local function reserve(q)
    q.reserved=true q.untilTime=A.now()+900
    change(q,"Reserved")
    if q.buying then
        q.o.pick=nil
        C.close(q.o,q)
    end
    A.notify("hold","Craft reserved   /   "..A.showItem(q.o.out).."   /   "..A.amount(q.fee))
end
local function incoming(who,id,oid,fee,raw,now,key)
    local o=A.s.posts[oid]
    if not o or o.expires<=now or fee>o.fee or not raw or A.pack(o)~=raw or
        (o.guild and not A.crafting.sameGuild(o)) or (not o.guild and not N.realm.has(who)) then return end
    local prior=A.s.contracts[key]
    if prior then
        if prior.buying and prior.fee==fee and prior.stage=="Received" and (prior.last or 0)+3<=now then wire(prior,"YR") end
        return
    end
    if (o.auction and now>=o.auction) or o.pick or #A.keys(A.s.contracts)>=48 then return end
    for _,q in pairs(A.s.contracts) do if q.o==o and q.other:lower()==who:lower() then return end end
    local q=make(who,id,o,fee,true)
    if o.auction and not o.sealed then A.six.changed() end
    wire(q,"YR")
    A.notify("request","New quote   /   "..A.showItem(o.out).."   /   "..A.amount(fee))
end
function J.receive(who,ch,data,now)
    if ch=="GUILD" then A.crafting.receiveGuild(who,data,now) return end
    if ch~="WHISPER" then return end
    local op,id,oid,fee,rest=data:match("^(Y[A-Z]) (%d+) (%d+) (%d+)(.*)$")
    id,oid,fee=tonumber(id),tonumber(oid),tonumber(fee)
    if not A.int(id,1,999999999999) or not A.int(oid,1,999999999999) or not A.int(fee,0,A.MAX) then return end
    local key=ref(who,id,oid)
    if A.s.ended[key] then return end
    if op=="YQ" then incoming(who,id,oid,fee,rest:match("^ (L .+)$"),now,key) return end
    if rest~="" then return end
    local q=A.s.contracts[key]
    if op=="YX" and not q then
        if #A.keys(A.s.ended)<600 then A.s.ended[key]=now+900 end
        return
    end
    if not q or q.fee~=fee or q.untilTime<=now then return end
    if op=="YX" then J.cancel(q,true) A.notify("request","Crafting quote closed. Check the queue.") return end
    if op=="YR" and not q.buying and q.stage=="Offered" then
        q.received=true N.dirty=true
    elseif op=="YA" and q.o.auction and now<q.o.auction then return
    elseif op=="YA" and not q.buying and (q.stage=="Offered" or q.stage=="Confirming") then
        if q.stage=="Offered" then change(q,"Confirming") end
        if not q.last or now-q.last>=2 then wire(q,"YK") end
    elseif op=="YK" and q.buying and (q.reserved or (q.stage=="Selecting" and q.o.pick==q.key and A.s.posts[oid]==q.o)) then
        if not q.reserved then reserve(q) end
        wire(q,"YC")
    elseif op=="YC" and not q.buying and q.stage=="Confirming" then
        reserve(q) wire(q,"YH")
    elseif op=="YH" and q.reserved then
        q.connected=true
    else return end
    q.seen=now
end
function J.same(q,o,buying)
    if (buying and o.channel~="WHISPER") or q.buying~=buying or not q.reserved or o.fee~=q.fee or not C.match(q.o,o) then return false end
    local partner=buying and o.seller or o.buyer
    return partner and partner:lower()==q.other:lower()
end
function J.handoff(o,selling)
    for _,q in pairs(A.s.contracts) do
        if J.same(q,o,not selling) and (not selling or q.lot==o) then
            if not selling then A.plus.hold(A.s.pin,q.o.id) end
            J.cancel(q,true,true)
        end
    end
end
function J.offer(q)
    if not active(q) or q.buying or not q.reserved or q.untilTime<=A.now() or q.lot then return nil,"Check the reservation first." end
    local o,err=C.fulfil(q.o,q.fee)
    if not o then return nil,err end
    q.lot=o q.lotRevision=o.rev change(q,"Ready")
    wire(q,"YH")
    return o
end
function J.tick(now)
    local s=A.s
    for k,t in pairs(s.ended) do if t<=now then s.ended[k]=nil end end
    for _,q in pairs(s.contracts) do
        local elapsed=now-q.since
        local lost=(q.o.guild and not A.crafting.sameGuild(q.o)) or (not q.o.guild and not N.realm.enabled())
        if q.stage=="Offered" and not s.orders[A.ref(q.o)] then
            q.missingSince=q.missingSince or now
        else q.missingSince=nil end
        if lost or (q.missingSince and now-q.missingSince>=12) or now>=q.untilTime or (q.reserved and now-q.seen>=75) or
            (not q.reserved and q.stage~="Received" and not (q.stage=="Offered" and q.received) and elapsed>=32) then
            q.timedOut=true J.cancel(q,lost) A.notify("request","Quote or crafting reservation expired.")
        elseif q.reserved then
            if q.lot and (q.lot.rev~=q.lotRevision or q.lot.status~="Available") then J.cancel(q)
            elseif now-(q.last or 0)>=22 then wire(q,"YH") end
        elseif now-(q.last or 0)>=6 then
            if q.stage=="Selecting" then wire(q,"YA")
            elseif q.stage=="Confirming" then wire(q,"YK")
            elseif q.stage=="Offered" and not q.received then wire(q,"YQ") end
        end
    end
end
