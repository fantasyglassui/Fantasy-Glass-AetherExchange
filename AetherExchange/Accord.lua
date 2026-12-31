-- 7.x private exchanges. A proposal never changes a listing, requests a hold
-- or pins a trade. Seller publication and buyer reservation are distinct clicks.
local _,A=...
local N,X,P=A.net,A.six,A.plus
local Y={states={"On my way","Ready","Running late"},roles={"Buyer","Merchant","Crafter"}}
A.seven=Y
function Y.init(d,s)
    for _,k in ipairs({"plans7","bundles7","prefs7","packs7","goals7","suppliers7","catalog7"}) do
        if type(d[k])~="table" then d[k]={} end
    end
    s.talks={} s.incoming7={} s.live7={} s.snap7={} s.caps7={} s.reposts7={} s.meter7={}
    for _,k in ipairs({"Listing","Store","Auction","Supply","Weekly"}) do _G["AetherExchange"..k.."Digest"]=nil end
    s.next7=0
    if not Y.roles[d.prefs7.role] then d.prefs7.role=1 end
end
local function signal(msg)
    N.dirty=true A.notify("request",msg)
end
local function partner(who,id) return who:lower().."/"..id end
function Y.current(t)
    local o=t.base
    return not t.endState and o and o.rev==t.terms.rev and o.status=="Available" and A.available(o,A.now())
      and t.untilTime>A.now() and not N.blocked(t.who) and N.active() and
      (t.selling and o.route and (not o.recipient or o.recipient:lower()==t.who:lower())
      or not t.selling and P.lot(o))
end
local function compatible(base,v)
    return base and v and v.seller==base.seller and v.rev==base.rev and v.id==base.id
        and v.checked==base.checked and v.expires==base.expires and v.out.key==base.out.key
        and v.out.qty<=base.out.qty and v.mode=="A" and A.valid(v)
end
local function count(who)
    local n,all=0,0
    for _,t in pairs(A.s.talks) do
        if t.who:lower()==who:lower() and not t.endState then n=n+1 end
        all=all+1
    end
    return n<4 and all<60
end
function Y.offer(base,qty,fee,mats,t)
    local v={seller=base.seller,out={key=base.out.key,qty=qty},fee=fee,mats=A.copy(mats),
        rev=base.rev,id=base.id,mode="A",checked=base.checked,expires=base.expires}
    if not compatible(base,v) then return nil,"Check the quantity, fee and exact materials. Stay within this lot." end
    local now=A.now()
    if not t then
        if not P.lot(base) or not count(base.seller) then return nil,"Refresh this listing or finish a negotiation." end
        t={base=base,who=base.seller,id=A.newID(),terms=v,seq=0,untilTime=math.min(now+180,base.expires)}
    end
    if not Y.current(t) or t.base~=base or t.mine or t.accept or t.seq>=16 then return nil,"Proposal expired, changed or awaiting a reply." end
    local seq=t.seq+1
    if not N.direct(t.who,table.concat({"UO",t.id,seq,t.untilTime,A.pack(v)}," "),function()
        return Y.current(t) and t.seq==seq
    end) then return nil,"Could not queue terms." end
    t.terms=v t.seq=seq t.mine=true
    A.s.talks[partner(t.who,t.id)]=t
    return t
end
local function proposal(who,id,seq,expires,body,now)
    local k=partner(who,id)
    local t=A.s.talks[k]
    if not A.int(expires,now+1,now+183) or not A.int(seq,1,16) then return end
    local v=A.decode(body,now)
    if not v or A.pack(v)~=body then return end
    if not t then
        if seq~=1 or not count(who) or expires>v.expires then return end
        local base
        for _,o in ipairs(A.s.localOffers) do if o.id==v.id then base=o end end
        t={base=base,terms=v,id=id,who=who,seq=0,mine=true,selling=true,untilTime=expires}
    end
    if not t.mine or t.accept or seq~=t.seq+1 or expires~=t.untilTime or not compatible(t.base,v) or not Y.current(t) then return end
    t.terms=v t.seq=seq t.mine=false A.s.talks[k]=t
    signal(who.." proposed "..A.amount(v.fee).." for "..A.showItem(v.out)..". Open Negotiations.")
end
function Y.respond(t,yes)
    if not Y.current(t) or t.accept or yes and t.mine then return nil,"No open proposal to answer." end
    if not N.direct(t.who,table.concat({yes and "UA" or "UD",t.id,t.seq,A.pack(t.terms)}," ")) then return nil,"Reply could not be queued." end
    if yes then t.accept=true else t.endState="Declined" end
    return true
end
function Y.publishDeal(t)
    if not t.selling or not t.accept or not Y.current(t) then return nil,"Terms no longer available." end
    local bags,v=A.bags(),t.terms
    local item=bags and bags[v.out.key]
    if not item or item.count~=t.base.stock or item.count<v.out.qty or A.capacity(v,bags,true)~="Fits by stack count" then
        return nil,"Recheck your bags and trade capacity."
    end
    local o,why=A.save(v,t.base)
    if not o then return nil,why end
    local ok,msg=N.list(o,"One player",t.who)
    if not ok then return nil,msg end
    t.endState="Sent privately"
    return o
end
function Y.agreed(t)
    if not t.accept or t.selling then return end
    local o=A.s.inbox[A.ref(t.terms)]
    if o and P.lot(o) and o.channel=="WHISPER" and o.rev==t.terms.rev+2 then
        local v=A.copy(t.terms)
        v.rev=o.rev v.expires=o.expires v.checked=o.checked
        if A.pack(o)==A.pack(v) then return o end
    end
end
function Y.reference(pin)
    return pin and pin.ticket6 and (pin.terms.id.."-"..pin.terms.rev.."-"..pin.ticket6)
end
local function held(pin)
    return pin and pin==A.s.pin and Y.reference(pin) and A.available(pin.source,A.now()) and pin.source.status=="Held" and not A.trade.open
end
local function place(status,label,map,x,y)
    return A.int(status,1,3) and X.validText(label,42) and A.int(map,0,999999) and A.int(x,0,10000) and A.int(y,0,10000)
end
function Y.meet(pin,status,label,map,x,y)
    label=A.trim(label)
    if not held(pin) or not place(status,label,map,x,y) then return nil,"Check the hold, name, map ID and coordinates." end
    local seq=(pin.sent7 or 0)+1
    if seq>99 or pin.at7 and A.now()-pin.at7<2 then return nil,"Wait before changing your status." end
    if not N.direct(pin.partner,table.concat({"UM",Y.reference(pin),seq,status,map,x,y,label},"~"),function() return held(pin) end)
        then return nil,"Unable to send." end
    pin.sent7=seq pin.at7=A.now() pin.state7=status pin.place7={label=label,map=map,x=x,y=y}
    if status==2 and pin.other7==2 then signal("Both ready. Open the normal trade and review each side.") end
    return true
end
function Y.waypoint(loc)
    if loc and loc.map>0 and C_Map and UiMapPoint and C_Map.SetUserWaypoint and
        (not C_Map.CanSetUserWaypointOnMap or A.call(C_Map.CanSetUserWaypointOnMap,loc.map)) then
        local p=A.call(UiMapPoint.CreateFromCoordinates,loc.map,loc.x/10000,loc.y/10000)
        if p then
            local ok,result=pcall(C_Map.SetUserWaypoint,p)
            if ok and result~=false then return true end
        end
    end
    return nil,"Waypoint unavailable here. Use the displayed location."
end
function Y.receive(who,ch,data,now)
    if not N.active() or N.blocked(who) or #data>4096 then return end
    if data:sub(1,3)=="US " then return Y.readOrders(who,ch,data,now) end
    if ch~="WHISPER" then return end
    local ref,seq,status,map,x,y,label=data:match("^UM~([%d%-]+)~(%d+)~(%d+)~(%d+)~(%d+)~(%d+)~(.*)$")
    if ref then
        local pin=A.s.pin
        seq,status,map,x,y=tonumber(seq),tonumber(status),tonumber(map),tonumber(x),tonumber(y)
        if not held(pin) or pin.partner:lower()~=who:lower() or Y.reference(pin)~=ref or
            not A.int(seq,(pin.got7 or 0)+1,99) or not place(status,label,map,x,y) then return end
        pin.got7=seq pin.other7=status pin.there7={label=label,map=map,x=x,y=y}
        signal(status==2 and pin.state7==2 and "Both ready. Review the normal trade." or who.."   /   "..Y.states[status].."   "..label)
        return
    end
    local id,n,expires,body=data:match("^UO (%d+) (%d+) (%d+) (L .+)$")
    if id and A.int(tonumber(id),1,999999999999) then
        return proposal(who,tonumber(id),tonumber(n),tonumber(expires),body,now)
    end
    local op,i,r,terms=data:match("^U([AD]) (%d+) (%d+) (L .+)$")
    local t=i and A.s.talks[partner(who,i)]
    if t and Y.current(t) and not t.accept and t.seq==tonumber(r) and terms==A.pack(t.terms) and (t.mine or op=="D") then
        if op=="A" then t.accept=true signal(who.." agreed. Review the private lot.")
        else t.endState="Declined" signal(who.." declined.") end
    end
end
