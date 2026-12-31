-- Realm sync. Each peer speaks only for their own character. The directory
-- does not store offers, identify buyers, or confer trust on a name.
local _,A=...
local N=A.net
local R=N.realm
local peers,order,offers={},{},{}
local cursor,cycle,beacons=0,0,{}
local version,summary,advertise
local function localPeer(name)
    local me=A.me()
    if not me or not A.person(name) or name:lower()==me:lower() then return false end
    return name:match("^[^-]+%-(.+)$"):lower()==me:match("^[^-]+%-(.+)$"):lower()
end
local function number(s,high)
    if type(s)=="string" and #s<=12 and s:match("^[1-9]%d*$") and A.int(tonumber(s),1,high or 999999999999) then
        return tonumber(s)
    end
end
-- Pick one initiator per pair, with a bounded fallback if only one
-- side can see the channel roster. Spread the work across both names.
local function initialDelay(key)
    local me=A.me():lower()
    local v=0
    for i=1,#key do v=v+key:byte(i) end
    for i=1,#me do v=v+me:byte(i) end
    if (R.rosterSize or 0)>130 then
        -- Different pairs become due in different seconds, preventing a burst
        -- of replies at the first few alphabetical names in a large directory.
        local seed=17
        local pair=me.."/"..key
        for i=1,#pair do seed=(seed*131+pair:byte(i))%16777213 end
        local jitter=(seed*7919%10007)/10007
        local n=math.min(500,R.rosterSize)
        if (me<key)==(v%2==0) then return math.floor(jitter*n*.48) end
        return math.ceil(n*(.57+jitter*.12))
    end
    if (me<key)==(v%2==0) then return 0 end
    return math.min(25,1+math.floor((R.rosterSize or 0)/3))
end
function R.candidate(name,now)
    if type(name)~="string" or #name>96 then return end
    name=A.partner(name)
    if not name or not localPeer(name) or N.blocked(name) then return end
    local key=name:lower()
    local p=peers[key]
    if not p then
        if #order>=2048 then return end
        p={name=name,key=key,ids={},pull={},answers={},due=now+initialDelay(key)}
        peers[key]=p order[#order+1]=p
    end
    -- A genuine gap in the roster permits a new handshake with a silent
    -- candidate. Explicitly rejected routes remain blocked in Transport.
    if p.found and now-p.found>80 and not p.seen then p.attempts=nil p.due=now end
    p.found=now
    return p
end
function R.disconnect(who)
    local k=who:lower()
    local p=peers[k]
    if not p then return end
    A.commissions.disconnect(k)
    peers[k]=nil
    for i=#order,1,-1 do
        if order[i]==p then table.remove(order,i) break end
    end
    N.dirty=true
end
local function ticket(now)
    cycle=cycle%9999+1
    return tostring(400000000000+(now%10000000)*10000+cycle)
end
local function send(p,msg,valid)
    if #N.queue>=64 then return false end
    return N.send("WHISPER",p.name,msg,false,function()
        return peers[p.key]==p and R.enabled() and (not valid or valid())
    end)
end
-- A 500-member roster needs more than two minutes for one sweep at
-- four packets/s. Scale idle contact only. Holds still use 55 seconds.
function R.delay()
    local n=R.rosterSize or 0
    return n>130 and math.min(360,math.ceil(n*.72)) or 0
end
function R.lease() return 105+R.delay() end
local function ready(p,now)
    if not p or not p.seen then return false end
    local ttl=p.modern and not A.db.regular and not next(p.ids) and not p.adUntil and not p.catUntil and 232 or 155
    return p.seen+ttl+R.delay()>now
end
function R.has(who)
    return R.enabled() and ready(peers[who:lower()],A.now())
end
function R.supportsQuotes(who)
    local p=peers[who:lower()]
    return R.has(who) and p.modern
end
function R.count()
    local now=A.now()
    local n,m=0,0
    for _,p in ipairs(order) do if ready(p,now) then n=n+1 end end
    for _,o in pairs(A.s.inbox) do
        if o.channel=="REALM" and o.status=="Available" and A.available(o,now) then m=m+1 end
    end
    return n,m
end
function R.compatibility()
    local out={}
    local now=A.now()
    for _,p in ipairs(order) do if ready(p,now) then
        local known=A.s.caps6[p.key]
        out[#out+1]={name=p.name,age=now-p.seen,kind=(p.v7 or A.s.caps7[p.key]) and "7.0" or known and now-known<300 and "6.0" or p.modern and "4+ quotes" or "Stock only"}
    end end
    return out
end
function R.status()
    if not R.enabled() then return "Realm off" end
    local n,m=R.count()
    return "Realm   /   "..n.." connected   /   "..m.." listing"..(m==1 and "" or "s")
end
local function permitted(o,now)
    return o and o.route and o.route.REALM and o.status=="Available" and A.available(o,now)
end
-- One version covers the full set of currently listed Realm lots. A missing
-- lot in a newer set retires its old revision even if a close was lost.
function R.changed() summary=nil A.commissions.cached=nil end
local function inventory(now)
    if not summary then
        local ids={}
        offers={}
        for _,o in ipairs(A.s.localOffers) do
            if permitted(o,now) then
                offers[o.id]=o
                ids[#ids+1]=o.id..":"..o.rev
            end
        end
        version=A.newID()
        table.sort(ids,function(a,b) return tonumber(a:match("^%d+"))<tonumber(b:match("^%d+")) end)
        summary=version.." "..(#ids>0 and table.concat(ids,",") or "-")
    end
    return summary
end
local function delta(old,raw)
    local changes={}
    for id,r in pairs(old) do
        if not offers[id] then changes[#changes+1]=id..":0" end
    end
    for id,o in pairs(offers) do
        if old[id]~=o.rev then changes[#changes+1]=id..":"..o.rev end
    end
    return "ZD "..raw.." "..version.." "..table.concat(changes,",")
end
local function publish(p,header,now)
    local payload=inventory(now)
    local serial=version
    local body=header..payload
    local compact
    if header=="ZS " and p.v7 and p.lastIDs and p.full7 and now-p.full7<180 then
        if p.sent==serial then body="Z7 "..serial compact=true
        else
            local d=delta(p.lastIDs,p.sent)
            if #d<#body and d:sub(-1)~=" " then body=d compact=true end
        end
    end
    if send(p,body,function() return summary==payload end) then
        if not compact then p.full7=now else N.stats.deltas=(N.stats.deltas or 0)+1 end
        if p.sent~=serial then
            p.lastIDs={}
            for id,o in pairs(offers) do p.lastIDs[id]=o.rev end
        end
        p.last=now p.sent=serial
        return true
    end
end
local function parse(raw)
    local ver,data=raw:match("^(%d+) ([%d:,%-]+)$")
    ver=number(ver)
    if not ver or #data>270 then return end
    local ids,n={},0
    if data~="-" then
        for piece in (data..","):gmatch("([^,]*),") do
            local i,r=piece:match("^(%d+):(%d+)$")
            i,r=number(i),number(r,99999999)
            if not i or not r or ids[i] or n>=12 then return end
            ids[i]=r n=n+1
        end
    end
    return ver,ids
end
function R.expected(who,id,rev)
    local p=peers[who:lower()]
    return R.enabled() and ready(p,A.now()) and p.ids[id]==rev
end
local function update(p,body,now)
    local serial,ids=parse(body)
    if not serial or (p.serial and (serial<p.serial or serial==p.serial and p.body~=body)) then return false end
    if not ready(p,now) then N.dirty=true p.fetchAfter=now+1 end
    p.seen=now p.attempts=nil
    for id,rev in pairs(p.ids) do
        if ids[id]~=rev then
            p.pull[id]=nil
            local o=A.s.inbox[p.key.."/"..id]
            if o and o.channel=="REALM" and o.rev==rev then
                N.realmRemove(p.name,id,rev,now)
            end
        end
    end
    p.serial=serial p.ids=ids p.body=body
    for id,rev in pairs(ids) do
        local o=A.s.inbox[p.key.."/"..id]
        if o and o.channel=="REALM" and o.rev==rev then
            o.lease=now+R.lease() p.pull[id]=nil
        end
    end
    return true
end
local function wanted(p,now)
    if p.fetchAfter and now<p.fetchAfter then return end
    for id,rev in pairs(p.ids) do
        local key=p.key.."/"..id
        local seen=A.s.seen[key]
        local o=A.s.inbox[key]
        if (not o or o.rev<rev) and (not seen or seen.rev<rev or (seen.rev==rev and seen.code))
            and (not p.pull[id] or now>=p.pull[id]+12) then
            if send(p,"ZG "..id.." "..rev,function() return p.ids[id]==rev end) then
                p.pull[id]=now return true
            end
        end
    end
end
local function hello(p,now)
    local challenge=ticket(now)
    if send(p,"ZH "..challenge) then
        p.challenge=challenge p.asked=now
        p.attempts=(p.attempts or 0)+1
        p.due=now+R.delay()+math.min(95,9*2^math.min(p.attempts-1,4))
        return true
    end
end
local function respond(who,ch,stamp,now)
    if not number(stamp) then return end
    local p=R.candidate(who,now)
    if not p or p.replyAt and now-p.replyAt<4 then return end
    p.attempts=nil
    p.modern=tonumber(stamp)>=400000000000 and tonumber(stamp)<500000000000
    if publish(p,"ZA "..stamp..(p.modern and " V4 " or " "),now) then
        p.reply=stamp p.replyAt=now
        if not ready(p,now) then p.due=now+10+R.delay() end
    end
end
function R.receive(who,ch,data,now)
    if not R.enabled() or not localPeer(who) or #data>4096 then return end
    local helloToken=data:match("^ZH (%d+)$")
    if helloToken then respond(who,ch,helloToken,now) return end
    if ch~="WHISPER" then return end
    local key=who:lower()
    local p=peers[key]
    local op,stamp,body=data:match("^Z([AC]) (%d+) (.+)$")
    if op=="A" then
        if not ((beacons[stamp] and now<beacons[stamp]) or
            (p and p.challenge==stamp and now-p.asked<40)) then return end
        local modern=body:sub(1,3)=="V4 "
        if modern then body=body:sub(4) end
        if not parse(body) then return end
        p=p or R.candidate(who,now)
        if not p or p.answered==stamp or not update(p,body,now) then return end
        p.modern=modern
        if p.challenge==stamp then N.stats.rtt=now-p.asked end
        p.answered=stamp p.challenge=nil p.due=now+92
        publish(p,"ZC "..stamp.." ",now)
        return
    elseif op=="C" then
        if not p or not stamp or stamp~=p.reply or now-p.replyAt>=40 then return end
        if update(p,body,now) then N.stats.rtt=now-p.replyAt p.reply=nil p.due=now+125 end
        return
    end
    if not ready(p,now) then return end
    if data:match("^Z[TUV] ") then A.crafting.receive(p,data,now,send) return end
    if data:match("^Z[BIO] ") then A.commissions.receive(p,data,now,send) return end
    if data=="ZF" then
        if not p.repair or now-p.repair>=12 then p.repair=now p.full7=nil p.sent=nil end
        return
    end
    if data=="ZJ 7" then p.v7=true A.s.caps7[p.key]=now N.dirty=true return end
    local serial=data:match("^Z7 (%d+)$")
    local base,ver,changes=data:match("^ZD (%d+) (%d+) ([%d:,]+)$")
    if serial or base then
        if serial and number(serial)==p.serial and p.body then update(p,p.body,now) return end
        if base and number(base)==p.serial and number(ver) and number(ver)>p.serial and #changes<=500 then
            local ids=A.copy(p.ids)
            local seen={}
            for piece in (changes..","):gmatch("([^,]*),") do
                local i,r=piece:match("^(%d+):(%d+)$")
                i,r=number(i),r=="0" and 0 or number(r,99999999)
                if not i or not r or seen[i] then return end
                seen[i]=true ids[i]=r>0 and r or nil
            end
            local items={}
            for _,i in ipairs(A.keys(ids)) do items[#items+1]=i..":"..ids[i] end
            if #items<=12 and update(p,ver.." "..(#items>0 and table.concat(items,",") or "-"),now) then return end
        end
        if not p.fix or now-p.fix>=12 then send(p,"ZF") p.fix=now end
        return
    end
    local changed=data:match("^ZS (.+)$")
    if changed then update(p,changed,now) return end
    local i,r=data:match("^ZG (%d+) (%d+)$")
    if i then
        i,r=number(i),number(r,99999999)
        local o=offers[i]
        local last=p.answers[i]
        if not permitted(o,now) or o.rev~=r or (last and last.rev==r and last.at+6>now) then return end
        if send(p,"ZL "..A.pack(o),function() return permitted(o,A.now()) and o.rev==r end) then
            p.hot=now+60 p.answers[i]={rev=r,at=now}
        end
        return
    end
    local record=data:match("^ZL (L .+)$")
    if not record then return end
    i,r=record:match("^L %S+ (%d+) (%d+) ")
    i,r=number(i),number(r,99999999)
    if not i or not r or p.ids[i]~=r or not p.pull[i] then return end
    N.realmRead(who,"REALM",record,now)
    if p.modern and not p.capSent then p.capSent=send(p,"ZJ 7") end
end
-- Small introductions can also find same-realm players with a shared
-- guild or group when the directory is split. Never forward anyone's stock.
local function announce(now)
    local token=ticket(now)
    local sent
    if N.guild() then sent=N.send("GUILD",nil,"ZH "..token) end
    local group=N.group()
    if group then sent=N.send(group,nil,"ZH "..token) or sent end
    if sent then beacons[token]=now+40 end
    advertise=now+120
end
function R.refresh(now)
    if not R.enabled() then return end
    R.nextScan=now
    if not advertise or now>=advertise-75 then
        if not R.refreshAt or now>=R.refreshAt+30 then advertise=now end
    end
    R.refreshAt=now
    for _,p in ipairs(order) do
        if not ready(p,now) and p.asked and now-p.asked>=15 then p.due=now end
    end
end
local function service(p,now)
    if ready(p,now) then
        if (p.sent~=version or (next(offers) and now-(p.last or 0)>=45+R.delay()*.62)) then
            return publish(p,"ZS ",now)
        end
        if wanted(p,now) then return true end
        if A.commissions.publish(p,now,next(offers)~=nil,send) then return true end
        if A.crafting.publish(p,now,send) then return true end
        if A.seven.publish(p,now,send) then return true end
        if A.six.publish(p,now,send) then return true end
        if A.plus.sendManifest(p,now,send) then return true end
        -- Confirmed peers can renew with a single unchanged summary. Only
        -- a missed renewal needs another three-message handshake.
        local quiet=p.modern and not next(p.ids) and not p.adUntil and not p.catUntil
        if not A.db.regular and now-p.seen<(quiet and 210 or 138)+R.delay() then
            local idle=quiet and not next(offers) and not A.commissions.active(true) and not next(A.s.catalogue)
            if now-(p.last or 0)>=(idle and 188 or 112)+R.delay()*.75 then return publish(p,"ZS ",now) end
            return
        end
    end
    -- Limit completely silent roster entries even when the client cannot
    -- expose a usable system error. Discovery can resume from an inbound hello.
    if (p.attempts or 0)<2 and p.due<=now and now-math.max(p.found,p.seen or 0)<170 then
        return hello(p,now)
    end
end
function R.step(now)
    if not R.enabled() then return end
    R.scan(now)
    if R.locked() then return end
    inventory(now)
    for token,expires in pairs(beacons) do if now>=expires then beacons[token]=nil end end
    if not advertise or now>=advertise then announce(now) end
    if not R.cleanup or R.cleanup<=now then
        R.cleanup=now+10
        for i=#order,1,-1 do
            local p=order[i]
            if p.seen and not ready(p,now) then
                p.seen=nil A.commissions.disconnect(p.key)
            elseif p.adUntil and p.adUntil<=now then
                p.adUntil=nil p.advertised=nil A.commissions.disconnect(p.key,true)
            end
            if p.catUntil and p.catUntil<=now then p.catUntil=nil p.cat=nil A.crafting.clearServices(p.key) end
            if not p.seen and p.found+180<now then
                peers[p.key]=nil table.remove(order,i)
            end
        end
    end
    local sent=0
    if N.congested and now<N.congested and #N.queue>3 then return end
    -- Reserve one slot for the active side of an exchange. The normal
    -- round-robin always keeps a slot for discovery and quiet participants.
    if #N.queue>=10 then return end
    if not A.db.regular and #N.queue<10 and R.delay()==0 then
        for _=1,#order do
            R.priority=(R.priority or 0)%#order+1
            local p=order[R.priority]
            if (next(p.ids) or (p.hot or 0)>now or A.db.sellers[p.key] or
                (p.advertised and next(p.advertised))) and service(p,now) then sent=1 break end
        end
    end
    for _=1,math.min(#order,64) do
        if #N.queue>=10 or sent>=2 then break end
        cursor=cursor%#order+1
        local p=order[cursor]
        if service(p,now) then sent=sent+1 end
    end
end
function R.reset()
    R.leave()
    for index,f in pairs(A.s.incoming7) do if not f.guild then A.s.incoming7[index]=nil end end
    for _,r in ipairs(A.db.plans7) do if not r.guild and A.s.live7[r.id] then A.seven.pause(r) end end
    A.commissions.reset()
    peers={} order={} beacons={} offers={}
    advertise=nil summary=nil R.refreshAt=nil
    for i=#N.queue,1,-1 do if N.queue[i].realm then table.remove(N.queue,i) end end
    for k,o in pairs(A.s.inbox) do
        if o.channel=="REALM" then
            o.status="Closed" o.progress="Realm sharing off"
            A.s.inbox[k]=nil
        end
    end
    N.dirty=true
end
function R.toggle()
    if A.db.offline then return nil,"Resume the market first." end
    if not A.db.realmOff then
        if A.jobs4.busy() or next(A.s.catalogue) then return nil,"Close quotes and shared catalogues first." end
        if A.commissions.active(true) or (A.plus.mine() and not A.plus.mine().guild and not A.plus.mine().closed) then return nil,"Close your crafting orders and projects first." end
        if N.pending and N.pending.o.channel=="REALM" then return nil,"Cancel your current request first." end
        for _,o in ipairs(A.s.localOffers) do
            if o.route and o.route.REALM then return nil,"Withdraw your Realm listings first." end
        end
        A.db.realmOff=true R.reset()
    else
        A.db.realmOff=nil R.refresh(A.now())
    end
    return true
end
