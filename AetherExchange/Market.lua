local _,A=...
local function state()
    return {localOffers={},inbox={},requests={},waiting={},seen={},prices={}}
end
function A.init(db)
    A.db=db
    A.s=state()
    if A.initExchange then A.initExchange(db) end
    if type(db.history)~="table" then db.history={} end
    if type(db.drafts)~="table" then db.drafts={} end
    if db.keepHistory==nil then db.keepHistory=true end
    for _,d in ipairs(db.drafts) do
        local o=A.copy(d)
        if type(o)=="table" and type(o.out)=="table" and type(o.mats)=="table" and A.int(o.id,1,999999999999) then
            o.status="Needs review"
            A.s.localOffers[#A.s.localOffers+1]=o
        end
    end
end
local function draft(o)
    return {id=o.id,rev=o.rev,seller=o.seller,out=A.copy(o.out),mats=A.copy(o.mats),fee=o.fee,recipe=o.recipe}
end
function A.saveDrafts()
    local list={}
    for _,o in ipairs(A.s.localOffers) do
        if o.status~="Completed" and o.status~="Withdrawn" then list[#list+1]=draft(o) end
    end
    A.db.drafts=list
end
function A.newID()
    local n=math.max(A.now(),(A.db.lastID or 0)+1)
    A.db.lastID=n
    return n
end
local function cancel(o,reason)
    local s=A.s
    if s.pin and s.pin.source==o then
        s.pin=nil
        s.notice=reason
        if A.invalidate then A.invalidate(reason) end
    end
end
function A.unpin(reason)
    if A.s.pin then cancel(A.s.pin.source,reason or "Terms unpinned.") end
end
local function revise(o,status,winner)
    if A.endListing then A.endListing(o,winner) end
    cancel(o,"Terms changed. Confirm again.")
    o.rev=o.rev+1
    o.status=status
    o.buyer=nil o.untilTime=nil o.mode=nil
    A.s.waiting[o.id]=nil
    A.saveDrafts()
end
function A.available(o,now)
    return o.expires and now<o.expires and (not o.lease or now<o.lease) and (o.status=="Available" or
        (o.status=="Held" and o.untilTime and now<o.untilTime))
end
local function count(o,bags)
    if not bags then return nil end
    return bags[o.out.key] and bags[o.out.key].count or 0
end
function A.tick(now,bags,bagEvent)
    local s=A.s
    local changed=false
    for _,o in ipairs(s.localOffers) do
        if o.status=="Held" or o.status=="Available" then
            if now>=o.expires then
                if A.plus then A.plus.endHold(o,"expired") end
                local audience=o.status=="Available" and o.audience
                local recipient=o.recipient
                revise(o,"Withdrawn")
                if audience then o.expired={scope=audience,player=recipient} end
                changed=true
            elseif (o.untilTime and now>=o.untilTime) or (bagEvent and count(o,bags)~=o.stock) then
                if A.plus and o.untilTime and now>=o.untilTime then A.plus.endHold(o,"expired") end
                revise(o,"Needs review") changed=true
            end
        end
    end
    for k,o in pairs(s.inbox) do
        if not A.available(o,now) or (o.lease and now>=o.lease) then
            if A.plus then A.plus.endHold(o,"expired") end
            cancel(o,"Listing expired. Refresh the market.")
            o.status="Expired" o.progress=nil
            s.inbox[k]=nil changed=true
        end
    end
    for k,v in pairs(s.seen) do if v.expires<=now then s.seen[k]=nil end end
    return changed
end
function A.save(o,old)
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    if o.seller~=A.me() then return nil,"Could not read your full character name." end
    if old and old.status=="Held" then return nil,"Release the hold before changing the offer." end
    if old and old.rev~=o.rev then return nil,"Stock changed. Open the draft again." end
    local list=A.s.localOffers
    if not old and #list>=100 then return nil,"Remove an old draft first." end
    local d=draft(o)
    if old then
        revise(old,"Draft")
        old.out,old.mats,old.fee,old.recipe,old.seller=d.out,d.mats,d.fee,d.recipe,d.seller
        old.expires=nil old.checked=nil
        d=old
    else
        d.id=A.newID() d.rev=1 d.status="Draft"
        table.insert(list,1,d)
    end
    A.saveDrafts()
    return d
end
function A.publish(o,bags,now)
    A.tick(now,bags,true)
    if o.status=="Held" then return nil,"Already held." end
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    if o.seller~=A.me() then return nil,"Save a fresh draft for this character." end
    local n=count(o,bags)
    if not n or n<o.out.qty then return nil,"Not enough unlocked, unbound items in your bags." end
    for _,other in ipairs(A.s.localOffers) do
        if other~=o and other.out.key==o.out.key and A.available(other,now) then
            return nil,"Withdraw the other listing for this variant first."
        end
    end
    local fit=A.capacity(o,bags,true)
    if fit~="Fits by stack count" then return nil,fit end
    revise(o,"Available")
    o.stock=n o.mode="A" o.checked=now o.expires=now+900
    return true
end
function A.withdraw(o)
    revise(o,"Withdrawn")
    o.mode="W"
end
function A.release(o,reason)
    if A.plus then A.plus.endHold(o,reason or "cancelled") end
    revise(o,"Needs review")
end
function A.remove(o)
    for i,d in ipairs(A.s.localOffers) do
        if d==o and d.status~="Held" and d.status~="Available" then
            cancel(o,"Draft removed.")
            table.remove(A.s.localOffers,i)
            A.saveDrafts()
            return true
        end
    end
end
function A.queue(o,buyer,rev,now)
    if not A.person(buyer) or buyer:lower()==o.seller:lower() then return nil,"Use the buyer's Character-Realm." end
    if A.plus and A.plus.isBlocked(buyer) then return nil,"Player blocked." end
    if rev~=o.rev or o.status~="Available" or not A.available(o,now) then return nil,"Listing unavailable or revision changed." end
    local list=A.s.waiting[o.id] or {}
    for _,entry in ipairs(list) do if entry.name:lower()==buyer:lower() then return nil,"Already on this list." end end
    if #list>=24 then return nil,"The request list is full." end
    list[#list+1]={name=buyer,rev=rev}
    A.s.waiting[o.id]=list
    return true
end
function A.hold(o,buyer,rev,now,bags)
    A.tick(now,bags,true)
    if o.status~="Available" or o.rev~=rev or not A.available(o,now) then return nil,"Stock or terms changed. No new hold." end
    for _,entry in ipairs(A.s.waiting[o.id] or {}) do
        if entry.rev==rev and entry.name==buyer then
            revise(o,"Held",buyer)
            o.mode="H" o.buyer=buyer
            o.untilTime=math.min(now+300,o.expires)
            return true
        end
    end
    return nil,"Add the buyer before choosing a hold."
end
function A.preview(raw)
    local now=A.now()
    local o,err=A.decode(raw,now)
    if not o then return nil,err end
    if A.me() and o.seller:lower()==A.me():lower() then return nil,"Use My stock for your own listings." end
    local old=A.s.seen[A.ref(o)]
    if old then
        if old.rev>o.rev then return nil,"Stale revision. Ask for fresh terms." end
        if old.rev==o.rev then
            return nil,old.code==A.pack(o) and "Already received." or "Conflicting terms for this revision."
        end
    end
    return o
end
function A.import(raw)
    local o,err=A.preview(raw)
    if not o then return nil,err end
    local s=A.s
    local k=A.ref(o)
    local old=s.inbox[k]
    if old then
        cancel(old,"New revision. Recheck the terms.")
        old.status="Superseded" old.progress=nil
        s.inbox[k]=nil
    end
    s.seen[k]={rev=o.rev,expires=math.max(o.expires,s.seen[k] and s.seen[k].expires or 0),code=A.pack(o)}
    o.status=({A="Available",W="Withdrawn",H="Held"})[o.mode]
    if o.mode~="W" then s.inbox[k]=o end
    return o
end
function A.mine(o)
    return o.buyer and A.me() and o.buyer:lower()==A.me():lower()
end
function A.search(query)
    local list,rank={},{}
    local q=A.trim(query)
    local key=A.key(q)
    for _,o in pairs(A.s.inbox) do
        if A.available(o,A.now()) and (o.status=="Available" or A.mine(o)) then
            local label=A.title(o.out):lower()
            local exact=o.out.key==key or label==q:lower()
            local sameID=key and o.out.key:match("^%d+")==key:match("^%d+")
            if exact or sameID or label:find(q:lower(),1,true) or o.seller:lower():find(q:lower(),1,true) then
                list[#list+1]=o
                rank[o]=exact and 1 or 2
            end
        end
    end
    table.sort(list,function(a,b)
        if rank[a]~=rank[b] then return rank[a]<rank[b] end
        if a.out.key==b.out.key and a.fee~=b.fee then return a.fee<b.fee end
        if a.out.key~=b.out.key then return a.out.key<b.out.key end
        if a.checked~=b.checked then return a.checked>b.checked end
        return A.ref(a)<A.ref(b)
    end)
    return list
end
function A.private(o,old)
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    if old and old.live then old=nil end
    if old then cancel(old,"Counteroffer. Confirm again.") old.status="Superseded" end
    local d=draft(o)
    d.id=old and old.id or A.newID()
    d.rev=old and old.rev+1 or 1
    d.status="Private"
    if old and A.s.inbox[A.ref(old)]==old then A.s.inbox[A.ref(old)]=nil end
    return d
end
function A.request(o)
    for _,r in ipairs(A.s.requests) do if r==o then return end end
    table.insert(A.s.requests,1,o)
end
function A.pin(o,selling,bags)
    if A.plus and A.plus.isBlocked(selling and o.buyer or o.seller) then return nil,"Player blocked." end
    if A.s.pending then return nil,"Review the previous outcome in Requests before pinning." end
    local now=A.now()
    A.tick(now,bags,selling)
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    if o.status~="Private" and not A.available(o,now) then return nil,"Offer closed. Confirm fresh terms." end
    if selling and o.status~="Held" then return nil,"Choose the buyer and confirm the hold first." end
    if not selling and o.status=="Held" and not A.mine(o) then return nil,"Held for another buyer." end
    local fit=A.capacity(o,bags,selling)
    if fit=="Does not fit one trade" then return nil,fit..". Do not split the handover." end
    A.unpin("Replaced by new terms.")
    A.s.pin={source=o,terms=A.copy(o),selling=selling,manual=o.status=="Private" or fit~="Fits by stack count",
        partner=selling and o.buyer or o.seller}
    return A.s.pin
end
-- No completion is inferred from TRADE_CLOSED, acceptance flags or bag changes.
function A.closeReview(pin)
    if not pin then return end
    if A.db then A.db.recovery6=nil end
    A.unpin("Closed without a verified result.")
    local o=pin.source
    if A.closedLive then A.closedLive(pin) end
    if pin.selling and o.status=="Held" and o.rev==pin.terms.rev then revise(o,"Needs review") end
    if not pin.selling and o.status~="Superseded" then
        if A.s.inbox[A.ref(o)]==o then A.s.inbox[A.ref(o)]=nil end
        o.status="Needs review"
    end
    pin.afterRev=o.rev
    A.s.pending=pin
end
function A.outcome(result)
    local s=A.s
    local p=s.pending
    if not p or (result~="Completed" and result~="Cancelled" and result~="Unresolved") then return end
    s.pending=nil
    local o,t=p.source,p.terms
    if result=="Completed" then
        if o.rev==p.afterRev and o.status=="Needs review" then
            if p.selling then revise(o,"Completed") else o.status="Completed" end
        end
        if p.selling then s.restock=t end
    end
    if A.db.keepHistory then
        local label=result=="Unresolved" and result or ((p.selling and "Sale" or "Purchase").." / "..result.." (self-reported)")
        table.insert(A.db.history,1,{date=A.now(),item=t.out.key,quantity=t.out.qty,fee=t.fee,outcome=label})
        if A.recordFees then A.recordFees(p,result) A.account() end
        while #A.db.history>100 do table.remove(A.db.history) end
    end
    if A.plus then A.plus.outcome(p,result) end
end
function A.income()
    if A.db.earnings then return A.db.earnings.total end
    local total=0
    for _,h in ipairs(A.db.history) do
        if h.outcome=="Sale / Completed (self-reported)" then total=total+h.fee end
    end
    return total
end
