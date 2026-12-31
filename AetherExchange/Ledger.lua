local _,A=...
local P,N=A.plus,A.net
function P.isBlocked(who)
    return who and A.db and A.db.blocked and A.db.blocked[who:lower()]
end
function P.block(who)
    if not A.person(who) or who:lower()==(A.me() or ""):lower() then return nil,"Choose another player." end
    local key=who:lower()
    if P.isBlocked(who) then A.db.blocked[key]=nil N.dirty=true return true end
    local s=A.s
    if s.pin and s.pin.partner:lower()==key or A.trade.open then return nil,"Finish or release the current trade first." end
    A.db.blocked[key]=who A.db.trust[key]=nil A.db.sellers[key]=nil
    N.unreachable(who)
    for _,o in pairs(s.inbox) do
        if o.seller:lower()==key then o.status="Closed" s.inbox[A.ref(o)]=nil end
    end
    for _,collection in ipairs({s.projects,s.orders,s.services}) do
        for k,o in pairs(collection) do if o.seller:lower()==key then collection[k]=nil end end
    end
    for _,list in ipairs({s.requests,s.cart}) do
        for i=#list,1,-1 do if list[i].seller:lower()==key then table.remove(list,i) end end
    end
    for _,list in pairs(s.waiting) do
        for i=#list,1,-1 do if list[i].name:lower()==key then table.remove(list,i) end end
    end
    for i=#N.queue,1,-1 do
        local m=N.queue[i]
        if m.to and m.to:lower()==key then table.remove(N.queue,i) end
    end
    P.match() N.dirty=true return true
end
function P.trust(who)
    if not A.person(who) or P.isBlocked(who) or (A.me() or ""):lower()==who:lower() then return end
    local k=who:lower()
    A.db.trust[k]=not A.db.trust[k] and who or nil
    if A.db.trust[k] then A.db.sellers[k]=who end
end
function P.event(who,kind)
    if not A.db.keepHistory or not A.person(who) then return end
    local r=A.db.records
    local k=who:lower()
    local v=r[k] or {name=who,completed=0,both=0,cancelled=0,expired=0,unresolved=0}
    v[kind]=v[kind]+1 v.last=A.now() r[k]=v
end
function P.endHold(o,why)
    local p=A.s.pin
    if p and p.source==o and not p.ended and not A.trade.open then
        p.ended=true
        P.event(p.partner,why)
    end
end
-- A matching statement must be for the exact ticket, opposite side and complete held terms.
-- Neither statement is evidence from the server. Keep pending handshakes only in RAM.
local function key(who,ticket) return who:lower().."/"..ticket end
function P.track(pin,ticket)
    A.six.remember(pin,ticket)
    if not ticket or not A.db.keepHistory or A.db.noProof then return end
    local k=key(pin.partner,ticket)
    local p={key=k,who=pin.partner,role=pin.selling and "S" or "B",raw=A.pack(pin.terms),
        ticket=ticket,expires=A.now()+1200}
    A.s.confirmations[k]=p pin.proof=k
end
local function verify(p)
    if p.other and p.r and not p.r.both then
        p.r.both=true P.event(p.who,"both")
        A.notify("proof","Both players confirmed   /   "..A.showItem(p.r.out))
        N.dirty=true
    end
end
local function send(p)
    if p.sent and p.sent>=3 or p.ack or P.isBlocked(p.who) then return end
    p.sent=(p.sent or 0)+1 p.next=A.now()+9
    N.direct(p.who,"VC "..p.ticket.." "..p.role.." "..p.raw,function()
        return not p.ack and A.db.keepHistory and not A.db.noProof and A.s.confirmations[p.key]==p
    end)
end
function P.proof(who,data,now)
    if not A.db.keepHistory or A.db.noProof then return end
    local op,ticket,side,raw=data:match("^V([CK]) (%d+) ([BS]) (L .+)$")
    if not ticket or #ticket>12 then return end
    local p=A.s.confirmations[key(who,ticket)]
    if not p or p.expires<=now or p.raw~=raw then return end
    if op=="K" then
        if p.r and side==p.role then p.ack=true end
    elseif side~=p.role then
        p.other=true verify(p)
        if not p.replied or now-p.replied>=5 then
            p.replied=now N.direct(who,"VK "..ticket.." "..side.." "..raw)
        end
    end
end
function P.outcome(pin,result)
    A.db.recovery6=nil
    A.seven.outcome(pin,result)
    local p=A.s.confirmations[pin.proof]
    if result=="Completed" then
        if not pin.selling then
            for i=#A.s.cart,1,-1 do
                local e=A.s.cart[i]
                if e.ref==A.ref(pin.terms) and e.rev+1==pin.terms.rev then table.remove(A.s.cart,i) end
            end
        end
        P.event(pin.partner,"completed")
        if p and A.db.keepHistory and not A.db.noProof and p.expires>A.now() and not P.isBlocked(p.who) then
            p.r=A.db.receipts[1] verify(p) send(p)
        end
    else
        P.event(pin.partner,result=="Cancelled" and "cancelled" or "unresolved")
        if p then A.s.confirmations[p.key]=nil end
    end
    if pin.project then P.lineResult(pin.project,result) end
end
function P.ledger()
    local t={earned=0,spent=0,cost=0,credit=0,unpriced=0,profit=0,overhead=0,priced=0}
    for _,r in ipairs(A.db.receipts) do
        if r.sold then
            t.earned=t.earned+r.fee
            if r.cost~=nil and r.credit~=nil then
                t.priced=t.priced+1
                t.cost=t.cost+r.cost t.credit=t.credit+r.credit
                t.profit=t.profit+r.fee+r.credit-r.cost
            else t.unpriced=t.unpriced+1 end
        else t.spent=t.spent+r.fee end
    end
    for _,v in ipairs(A.db.expenses) do t.overhead=t.overhead+v.amount end
    t.profit=t.profit-t.overhead
    return t
end
function P.audioPath(file)
    if type(file)~="string" or #file>170 then return end
    file=file:gsub("/","\\")
    if file:find("[^%w%. _\\%-]") or file:find("..",1,true) or file:find("\\\\",1,true)
        or not file:match("^%w[%w_ %-]*\\%w") then return end
    if file:lower():match("%.ogg$") or file:lower():match("%.mp3$") then
        return "Interface\\AddOns\\"..file
    end
end
function P.play(n)
    if n==4 then
        local file=P.audioPath(A.db.audioFile)
        if file then return A.call(PlaySoundFile,file,"SFX") end
        return
    end
    if not n or n<1 or n>3 then return end
    local kit=SOUNDKIT or {}
    local id=({kit.IG_MAINMENU_OPTION_CHECKBOX_ON or 856,kit.IG_MAINMENU_OPEN or 850,kit.IG_QUEST_LIST_OPEN or 875})[n]
    A.call(PlaySound,id,"SFX")
end
function P.sound(kind)
    if not A.db.sound or A.db.sound==0 or (kind=="stock" and not A.db.alerts.stock)
        or A.trade.open or A.call(InCombatLockdown) then return end
    if A.now()<(A.s.nextSound or 0) then return end
    A.s.nextSound=A.now()+4 P.play(A.db.sound)
end
function P.step(now)
    local s=A.s
    if (s.nextPlus or 0)>now then return end
    s.nextPlus=now+1
    for k,p in pairs(s.confirmations) do
        if p.expires<=now or not A.db.keepHistory or A.db.noProof then s.confirmations[k]=nil
        elseif p.r and now>=(p.next or 0) then send(p) end
    end
    P.projectsTick(now)
    if A.db.exportRealm and now>=(s.nextDigest or 0) then s.nextDigest=now+45 A.call(P.export) end
    if A.V.page=="Tracker" and A.window and A.window:IsShown() then A.refresh() end
    if P.updateTracker and A.tracking then P.updateTracker() end
    if now>=(s.nextMatch or 0) then
        s.nextMatch=now+4
        if next(s.orders) or next(s.posts) or next(s.matches) then P.match() end
        if next(A.db.limits) then
            local keys={}
            for _,o in pairs(s.inbox) do if A.db.limits[o.out.key] then
                P.totalAlert(o) keys[A.ref(o)]=true
            end end
            for k in pairs(s.alerts5) do if not keys[k] then s.alerts5[k]=nil end end
        end
    end
end
