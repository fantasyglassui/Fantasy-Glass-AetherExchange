-- Listings travel only on their chosen routes. Requests, names of buyers
-- and hold confirmations travel only between the two participants.
local _,A=...
local N,V=A.net,A.V
local R=N.realm
local function same(a,b) return a and b and a:lower()==b:lower() end
local function equal(a,b)
    if a.checked~=b.checked or a.expires~=b.expires or a.fee~=b.fee or
        a.out.key~=b.out.key or a.out.qty~=b.out.qty or #a.mats~=#b.mats then return false end
    for i,m in ipairs(a.mats) do
        if m.key~=b.mats[i].key or m.qty~=b.mats[i].qty then return false end
    end
    return true
end
local function busy()
    return A.s.pin or A.s.pending or (A.trade and A.trade.open) or (TradeFrame and TradeFrame:IsShown())
end
-- A quiet, short-lived notice outside the exchange. It never opens a
-- window, changes focus, or appears over the native trade controls.
function A.popup(text)
    if A.trade.open or A.call(InCombatLockdown) then return end
    if A.window and A.window:IsShown() then
        A.s.notice=text N.dirty=true
        return
    end
    if N.bellAt and N.bellAt+4>A.now() then return end
    if not N.bell then
        local f=A.panel(nil,374,59,true)
        f:SetPoint("TOP",UIParent,"TOP",0,-96)
        local icon=A.at(f:CreateTexture(nil,"ARTWORK"),f,10,10,38,38)
        icon:SetTexture(A.art)
        A.label(f,58,3,307,25,"AetherExchange    /    /aex","gold","GameFontNormal")
        f.body=A.label(f,58,25,308,29,"","text")
        N.bell=f
    end
    N.bellAt=A.now()
    N.bell.body:SetText(text)
    N.bell:Show()
end
local function note(s)
    N.dirty=true
    if s then
        A.s.notice=s
        if A.window and A.window:IsShown() then V.say(s,"aqua") end
    end
end
local function find(id)
    for _,o in ipairs(A.s.localOffers) do if o.id==id then return o end end
end
function N.incoming()
    local n=0
    for _,list in pairs(A.s.waiting) do
        for _,entry in ipairs(list) do if entry.ticket then n=n+1 end end
    end
    return n
end
local function ctl(kind,id,rev,ticket)
    return table.concat({kind,id,rev,ticket}," ")
end
local ended={}
local function requestKey(who,id,rev,ticket)
    return table.concat({who:lower(),id,rev,ticket},"/")
end
local function remember(who,id,rev,ticket)
    local n=0
    for _ in pairs(ended) do n=n+1 end
    if n<512 then ended[requestKey(who,id,rev,ticket)]=A.now()+90 end
end
local function answer(entry,o,kind)
    if entry.ticket then N.direct(entry.name,ctl(kind,o.id,entry.rev,entry.ticket)) end
end
local function finishRequest(status)
    local p=N.pending
    if not p then return end
    p.o.progress=status
    N.pending=nil
    note(status)
end
function N.cancel()
    local p=N.pending
    if p then
        N.direct(p.o.seller,ctl("C",p.o.id,p.o.rev,p.ticket))
        finishRequest("Request cancelled.")
    end
end
function N.decline(o,entry)
    local list=A.s.waiting[o.id] or {}
    for i,v in ipairs(list) do
        if v==entry then
            if v.ticket then remember(v.name,o.id,v.rev,v.ticket) end
            answer(v,o,"N") table.remove(list,i) N.dirty=true return true
        end
    end
end
local function sendListing(o,ch,now)
    if ch=="REALM" then return end
    local route=o.route
    if not route or not route[ch] or o.status~="Available" or not A.available(o,now) then return end
    if (o.last[ch] or 0)+10>now then return end
    if ch=="GUILD" and not N.guild() or ch~="WHISPER" and ch~="GUILD" and ch~=N.group() then return end
    local rev=o.rev
    if N.send(ch,o.recipient,A.pack(o),false,function()
        return o.rev==rev and o.status=="Available" and A.available(o,A.now())
    end) then o.last[ch]=now end
end
function N.defaultAudience()
    if not N.active() then return "Private" end
    if R.enabled() then return "Realm" end
    if N.guild() and N.group() then return "Guild + group" end
    return N.guild() and "Guild" or N.group() and "Group" or "One player"
end
function N.list(o,scope,player)
    local route={}
    if scope~="Private" then
        if not N.active() then return nil,"Messaging unavailable. Use Private or check Settings." end
        if scope=="Realm" then
            if not R.enabled() then return nil,"Turn on Realm in Settings or choose another audience." end
            route.REALM=true player=nil
        elseif scope=="One player" then
            player=A.partner(player)
            if not player or same(player,A.me()) then return nil,"Select another player or enter their name." end
            if not N.tryAgain(player) then return nil,"That player was unavailable. Try again in a few seconds." end
            route.WHISPER=true
        else
            player=nil
            if scope=="Guild + group" or scope=="Guild" then
                if not N.guild() then return nil,"Join a guild or choose another audience." end
                route.GUILD=true
            end
            if scope=="Guild + group" or scope=="Group" then
                local g=N.group()
                if not g then return nil,"Join a party or raid, or choose another audience." end
                route[g]=true
            end
            if not next(route) then return nil,"Choose who should see this item." end
        end
        local total=0
        for _,v in ipairs(A.s.localOffers) do if v.route then total=total+1 end end
        if total>=12 then return nil,"Withdraw a listing first. You can share twelve lots at once." end
    end
    if o.status~="Draft" and o.status~="Needs review" then return nil,"Check this listing again." end
    if A.s.pending and A.s.pending.source==o then return nil,"Record the last outcome in Orders before listing again." end
    local now=A.now()
    local ok,why=A.publish(o,A.bags(),now)
    if not ok then return nil,why end
    o.audience=scope
    if scope~="Private" then
        o.guild7=nil o.route=route o.recipient=player o.last={}
        if route.REALM then R.changed() R.refresh(now) end
        for ch in pairs(route) do sendListing(o,ch,now) end
    end
    return true
end
function A.endListing(o,winner)
    for _,entry in ipairs(A.s.waiting[o.id] or {}) do
        if entry.name~=winner then answer(entry,o,"N") end
    end
    local close="X "..o.id.." "..o.rev
    for ch in pairs(o.route or {}) do
        if ch=="REALM" then R.changed() else N.send(ch,o.recipient,close,true) end
    end
    if o.ticket and o.buyer then N.direct(o.buyer,close) end
    o.route=nil o.last=nil o.delivered=nil o.recipient=nil o.ticket=nil o.ack=nil o.sent=nil o.start=nil o.audience=nil
    N.dirty=true
end
local function ask(p,now)
    local o=p.o
    if N.direct(o.seller,"R "..p.ticket.." "..A.pack(o),function() return N.pending==p end) then
        p.sent=now
        return true
    end
end
function N.request(o)
    local now=A.now()
    if not N.active() then return nil,"Check market availability in Settings." end
    if busy() or N.pending then return nil,"Finish your current request or trade first." end
    if o.status~="Available" or not o.live or A.s.inbox[A.ref(o)]~=o or not A.available(o,now)
        or o.lease<=now then return nil,"Listing changed. Refresh the market." end
    if A.capacity(o,A.bags(),false)=="Does not fit one trade" then return nil,"This will not fit in one trade." end
    if not N.tryAgain(o.seller) then return nil,"That seller was unavailable. Try again in a few seconds." end
    local p={o=o,ticket=A.newID(),start=now}
    for id,post in pairs(A.s.posts) do
        if A.commissions.match(post,o) then p.order=id break end
    end
    N.pending=p
    if not ask(p,now) then N.pending=nil return nil,"Can't queue this request. Try again." end
    A.request(o)
    o.progress="Waiting for receipt"
    note("Request queued. Waiting for the seller's add-on.")
    return true
end
local function sendHold(o,now)
    local ticket=o.ticket
    if N.direct(o.buyer,"H "..ticket.." "..A.pack(o),function()
        return o.ticket==ticket and o.status=="Held" and A.available(o,A.now())
    end) then o.sent=now end
end
function N.approve(o,entry)
    if entry.ticket and (busy() or N.pending or not N.active()) then
        return nil,"Finish the current deal and check market availability first."
    end
    local now=A.now()
    local found=false
    for _,v in ipairs(A.s.waiting[o.id] or {}) do if v==entry then found=true end end
    if not found or (entry.at and entry.at+65<=now) then return nil,"Request expired or withdrawn." end
    local ok,err=A.hold(o,entry.name,entry.rev,now,A.bags())
    if not ok then return nil,err end
    if entry.ticket then
        o.ticket=entry.ticket o.start=now
        local pin,why=A.pin(o,true,A.bags())
        if not pin then A.release(o) return nil,why end
        pin.guild7=o.guild7 o.guild7=nil
        A.plus.track(pin,entry.ticket)
        sendHold(o,now)
        A.jobs4.handoff(o,true)
    end
    return true
end
local function erase(o,why)
    if A.s.pin and A.s.pin.source==o then A.unpin(why) end
    if A.s.inbox[A.ref(o)]==o then A.s.inbox[A.ref(o)]=nil end
    o.status="Closed" o.progress=why
    N.dirty=true
end
-- A rejected whisper is terminal for this exchange. Do not send a cancel
-- to the rejected address or record a sale. Keep local drafts for review.
function N.unreachable(who)
    local k=who:lower()
    A.s.incoming7["R"..k]=nil A.s.incoming7["G"..k]=nil A.s.caps7[k]=nil
    for _,t in pairs(A.s.talks) do if t.who:lower()==k then t.endState="Unavailable" end end
    A.six.forget(k)
    A.jobs4.lost(who)
    R.disconnect(who)
    local involved=false
    if N.pending and same(who,N.pending.o.seller) then
        finishRequest("Seller unavailable. Request stopped.")
        involved=true
    end
    for _,o in pairs(A.s.inbox) do
        if o.live and same(o.seller,who) and (o.channel=="REALM" or o.channel=="WHISPER" or o.ticket) then
            if o.ticket then involved=true end
            erase(o,"Seller unavailable")
        end
    end
    for _,o in ipairs(A.s.localOffers) do
        local list=A.s.waiting[o.id] or {}
        for i=#list,1,-1 do
            if list[i].ticket and same(list[i].name,who) then
                table.remove(list,i)
                involved=true
            end
        end
        if same(o.recipient,who) or (o.ticket and same(o.buyer,who)) then
            A.release(o)
            involved=true
        end
    end
    N.dirty=true
    if involved then N.problem("Player unavailable. Delivery stopped. Check Orders and My stock.") end
end
function N.stop(pin)
    A.db.recovery6=nil
    A.plus.endHold(pin.source,"cancelled")
    if pin.selling and pin.source.ticket then A.release(pin.source)
    elseif pin.source.ticket and pin.source.live then
        N.direct(pin.partner,ctl("C",pin.terms.id,pin.terms.rev-1,pin.source.ticket))
        erase(pin.source,"Reservation released")
    else A.unpin() end
end
function A.closedLive(pin)
    if not pin.selling and pin.source.ticket then
        N.direct(pin.partner,ctl("C",pin.terms.id,pin.terms.rev-1,pin.source.ticket))
    end
end
local function sellerRequest(who,ticket,body,now)
    local id,rev=body:match("^L %S+ (%d+) (%d+) ")
    if not id then return end
    local o=find(tonumber(id))
    if not o then return end
    if o.ticket==ticket and same(o.buyer,who) and o.status=="Held" then
        if now-(o.sent or 0)>=3 then sendHold(o,now) end
        return
    end
    if not o.route or o.status~="Available" or not A.available(o,now) or A.pack(o)~=body or
        (o.recipient and not same(o.recipient,who)) then return end
    if o.route.REALM and not R.has(who) then return end
    local list=A.s.waiting[o.id] or {}
    for _,v in ipairs(list) do
        if same(v.name,who) then
            if v.ticket==ticket then
                if now-v.at>=2 then v.at=now answer(v,o,"Q") end
            end
            return
        end
    end
    if ended[requestKey(who,o.id,o.rev,ticket)] then
        N.direct(who,ctl("N",o.id,o.rev,ticket)) return
    end
    if not A.queue(o,who,tonumber(rev),now) then return end
    list=A.s.waiting[o.id]
    local v=list[#list]
    v.ticket=ticket v.at=now
    answer(v,o,"Q")
    A.notify("request","New buyer request. Open Orders.")
    note(who.." requested "..A.showItem(o.out)..". Open Orders to review.")
end
local function confirmHold(who,ticket,body,now)
    local pin=A.s.pin
    if pin and not pin.selling and pin.source.ticket==ticket and same(pin.partner,who)
        and A.pack(pin.terms)==body and A.available(pin.source,now) then
        pin.source.lease=now+55
        N.direct(who,ctl("K",pin.terms.id,pin.terms.rev,ticket))
        return
    end
    if pin and not pin.selling and pin.source.ticket==ticket and same(pin.partner,who) then
        erase(pin.source,"Conflicting reservation") note("Reservation changed. Check the listing again.") return
    end
    local p=N.pending
    if not p or p.ticket~=ticket or not same(p.o.seller,who) or busy() then return end
    local t=A.decode(body,now)
    if not t or t.mode~="H" or not A.mine(t) or not same(t.seller,who) or t.id~=p.o.id or
        t.rev~=p.o.rev+1 or not equal(p.o,t) or A.pack(t)~=body then return end
    if p.fill7 and not A.seven.active(p.fill7) then N.cancel() return end
    local o=A.import(body)
    if not o then return end
    local agreed=A.pin(o,false,A.bags())
    if not agreed then
        erase(o,"Cannot reserve") N.cancel() return
    end
    agreed.fill7=p.fill7
    A.plus.track(agreed,ticket)
    o.live=true o.ticket=ticket o.lease=now+55
    for i,v in ipairs(A.s.requests) do if v==p.o then A.s.requests[i]=o end end
    p.o.status="Superseded"
    if V.page=="Details" and V.data.o==p.o then V.data.o=o end
    N.pending=nil
    N.direct(who,ctl("K",o.id,o.rev,ticket))
    A.commissions.reserved(o,p.order)
    A.plus.hold(agreed,p.order)
    A.jobs4.handoff(p.o,false)
    A.notify("hold","Lot reserved. Check Orders.")
    note("Reserved with "..who..". The agreed terms are pinned in Orders.")
end
local delayed={}
local function readListing(who,ch,data,now,again)
    if A.plus.isBlocked(who) or ch=="WHISPER" and N.blocked(who) then return end
    local o,err=A.decode(data,now,who)
    if not o then
        if not again and err and err:find("not cached",1,true) and #delayed<32 then
            delayed[#delayed+1]={who,ch,data,now+3}
        end
        return
    end
    if ch=="REALM" and not R.expected(who,o.id,o.rev) then return end
    if o.mode~="A" or not same(o.seller,who) or A.pack(o)~=data then return end
    local k=A.ref(o)
    local seen=A.s.seen[k]
    if seen and seen.rev>=o.rev then
        if seen.rev~=o.rev or not seen.code then return end
        if seen.code~=data then
            local prior=A.s.inbox[k]
            if prior then erase(prior,"Conflicting listing") end
            seen.code=nil
            if N.pending and A.ref(N.pending.o)==k then N.cancel() end
            note("Listing conflict. Ask the seller to list again.")
            return
        end
        local existing=A.s.inbox[k]
        if existing then
            existing.lease=now+(ch=="REALM" and R.lease() or 105)
            if ch=="WHISPER" and (existing.reply or 0)+10<=now then
                N.direct(who,"D "..o.id.." "..o.rev) existing.reply=now
            end
            return
        end
        -- A missed heartbeat may age out a listing that is still current.
        A.s.seen[k]=nil
    end
    local n,total=0,0
    for _,r in pairs(A.s.inbox) do
        if same(r.seller,who) then n=n+1 end
        total=total+1
    end
    if not A.s.inbox[k] and (n>=24 or total>=800) then return end
    local imported=A.import(data)
    if not imported then return end
    imported.live=true imported.channel=ch imported.lease=now+(ch=="REALM" and R.lease() or 105)
    A.observed(imported)
    if ch=="WHISPER" then
        imported.reply=now N.direct(who,"D "..o.id.." "..o.rev)
        if not A.favourite(o) then A.notify("request","A seller sent you a direct listing.") end
    end
    if N.pending and A.ref(N.pending.o)==k then finishRequest("Listing changed. Review the new terms.") end
    note()
end
local function removed(who,id,rev,now)
    local k=who:lower().."/"..id
    local seen=A.s.seen[k]
    if seen and seen.rev>rev then return end
    if not seen then
        local count=0
        for _ in pairs(A.s.seen) do count=count+1 end
        if count>=1200 then return end
    end
    A.s.seen[k]={rev=rev,expires=now+905}
    local o=A.s.inbox[k]
    if o and o.rev<=rev then
        if A.s.pin and A.s.pin.source==o then A.db.recovery6=nil end
        A.plus.endHold(o,"cancelled") erase(o,"Listing closed")
    end
    -- Public removal of the old revision can arrive before the private hold.
    if N.pending and A.ref(N.pending.o)==k and N.pending.o.rev<rev then finishRequest("Reservation ended.") end
end
local function positive(s,max)
    return s and #s<=12 and A.int(tonumber(s),1,max or 999999999999)
end
N.realmRead=readListing
N.realmRemove=removed
function N.receive(who,ch,data,now)
    if A.plus.isBlocked(who) then return end
    if data:sub(1,1)=="U" then A.seven.receive(who,ch,data,now) return end
    if data:sub(1,1)=="W" then A.six.receive(who,ch,data,now) return end
    if data:sub(1,1)=="V" then A.plus.receive(who,ch,data,now) return end
    if data:sub(1,1)=="Y" then A.jobs4.receive(who,ch,data,now) return end
    if data:sub(1,1)=="Z" then R.receive(who,ch,data,now) return end
    if data=="B" and ch~="WHISPER" then
        if ch=="GUILD" then A.crafting.guildRequest(now) end
        for _,o in ipairs(A.s.localOffers) do sendListing(o,ch,now) end
        return
    end
    if data:sub(1,2)=="L " then readListing(who,ch,data,now) return end
    local id,rev=data:match("^X (%d+) (%d+)$")
    if positive(id) and positive(rev,99999999) then removed(who,tonumber(id),tonumber(rev),now) return end
    if ch~="WHISPER" then return end
    local did,dr=data:match("^D (%d+) (%d+)$")
    if positive(did) and positive(dr,99999999) then
        local o=find(tonumber(did))
        if o and same(o.recipient,who) and o.rev==tonumber(dr) and o.status=="Available" then
            if not o.delivered then note("Listing received by "..who..".") end
            o.delivered=now
        end
        return
    end
    local kind,num,body=data:match("^([RH]) (%d+) (L .+)$")
    if positive(num) then
        if kind=="R" then sellerRequest(who,tonumber(num),body,now)
        else confirmHold(who,tonumber(num),body,now) end
        return
    end
    local op,i,r,t=data:match("^([QKCN]) (%d+) (%d+) (%d+)$")
    if not positive(i) or not positive(r,99999999) or not positive(t) then return end
    i,r,t=tonumber(i),tonumber(r),tonumber(t)
    if op=="Q" or op=="N" then
        local p=N.pending
        if p and p.ticket==t and p.o.id==i and p.o.rev==r and same(p.o.seller,who) then
            if op=="N" then finishRequest("Request declined or listing changed.")
            else
                if not p.received then p.o.progress="Awaiting approval" note("Delivered. Waiting for seller approval.") end
                p.received=now
            end
        end
        return
    end
    local o=find(i)
    if not o then return end
    if op=="K" and o.ticket==t and o.rev==r and same(o.buyer,who) then
        if not o.ack then note("Buyer confirmed receipt. Open the normal trade to review.") end
        o.ack=now
    elseif op=="C" then
        if o.ticket==t and o.rev==r+1 and same(o.buyer,who) then
            A.db.recovery6=nil A.release(o) note("Buyer released the hold. Recheck your stock.")
        elseif o.rev==r then
            remember(who,i,r,t)
            local list=A.s.waiting[i] or {}
            for j,v in ipairs(list) do
                if v.ticket==t and same(v.name,who) then table.remove(list,j) note() break end
            end
        end
    end
end
function A.discover(force)
    if not N.active() then return end
    local now=A.now()
    if N.scan and now-N.scan<(force and 6 or 45) then return end
    N.scan=now
    R.refresh(now)
    if N.guild() then N.send("GUILD",nil,"B") end
    local g=N.group()
    if g then N.send(g,nil,"B") end
end
function N.pause()
    if not A.db.offline then
        if A.jobs4.busy() or next(A.s.catalogue) then return nil,"Close quotes and shared catalogues before pausing." end
        if A.commissions.active() or (A.plus.mine() and not A.plus.mine().closed) then return nil,"Close active orders and projects before pausing." end
        if N.pending or (A.s.pin and A.s.pin.source.ticket) then return nil,"Finish or cancel your current request first." end
        for _,o in ipairs(A.s.localOffers) do if o.route or o.ticket then return nil,"Withdraw live listings before pausing." end end
        for _,msg in ipairs(N.queue) do if msg.fast then return nil,"Finishing a market update. Try pausing again in a moment." end end
        for _,o in pairs(A.s.inbox) do if o.live then erase(o,"Market paused") end end
        R.reset() A.crafting.clearGuild()
        for _,r in ipairs(A.db.plans7) do if A.s.live7[r.id] then A.seven.pause(r) end end
        A.s.incoming7={} A.s.talks={}
        N.queue={} N.pieces={} delayed={}
    end
    A.db.offline=not A.db.offline
    if not A.db.offline then N.scan=nil A.discover() end
    return true
end
function N.step(now)
    A.commissions.tick(now)
    A.jobs4.tick(now)
    A.crafting.tick(now)
    A.plus.step(now)
    A.six.step(now)
    A.seven.step(now)
    if N.bell and N.bell:IsShown() and (now-N.bellAt>=7 or A.trade.open or A.window and A.window:IsShown() or A.call(InCombatLockdown)) then
        N.bell:Hide()
    end
    for k,t in pairs(ended) do if t<=now then ended[k]=nil end end
    if N.roster then
        N.roster=nil
        local scope=N.status()
        if scope~=N.scope then if N.scope then N.scan=nil end N.scope=scope N.dirty=true end
    end
    if N.active() then
        local ok=pcall(R.step,now)
        if not ok then
            R.state="Directory error"
            if not R.reported then R.reported=true N.problem("Realm discovery unavailable. Check Settings.") end
        end
        for i=#delayed,1,-1 do
            local d=delayed[i]
            if now>=d[4] then table.remove(delayed,i) readListing(d[1],d[2],d[3],now,true) end
        end
        if not N.scan and A.window and A.window:IsShown() and V.page=="Find gear" then A.discover() end
        local p=N.pending
        if p then
            if now>=p.o.expires or now>=p.start+180 or now>=(p.received or p.start)+(p.received and 60 or 24) then
                N.cancel() note("Request timed out. Check the market and try again.")
            elseif now-p.sent>=(p.received and 25 or 7) then ask(p,now) end
        end
        for _,o in ipairs(A.s.localOffers) do
            if o.route then
                for ch in pairs(o.route) do if now-(o.last[ch] or 0)>=48 then sendListing(o,ch,now) end end
            end
            if o.ticket then
                if now-(o.ack or o.start)>=55 then A.release(o,"expired") note("Buyer connection lost. Check stock before relisting.")
                elseif now-(o.sent or 0)>=(o.ack and 18 or 6) then sendHold(o,now) end
            end
            local list=A.s.waiting[o.id] or {}
            for j=#list,1,-1 do
                if list[j].at and now-list[j].at>=65 then table.remove(list,j) N.dirty=true end
            end
        end
    end
    if not N.dirty then return end
    N.dirty=false
    if not A.window or not A.window:IsShown() then return end
    if V.badge then V.badge() end
    if (A.livePages and A.livePages[V.page]) or V.page=="Home" or V.page=="Matches" or V.page=="Board" or V.page=="Commission" or V.page=="Profile"
        or V.page=="Favourites" or V.page=="Analytics" or V.page=="Notices"
        or V.page=="Find gear" or V.page=="Hold" or V.page=="Stock" or V.page=="My stock" or V.page=="Requests" or
        V.page=="Settings" or V.page=="Network" or V.page=="Details" or V.page=="Compare" then
        if V.fields then
            for _,field in ipairs(V.fields) do
                if field.HasFocus and field:HasFocus() then N.dirty=true return end
            end
        end
        A.refresh()
    end
end
