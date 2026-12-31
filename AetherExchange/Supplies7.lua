-- Persistent plans, session-only advertisements. Each fill is one exact,
-- individually reviewed stock lot. Never aggregate money across trades.
local _,A=...
local Y,N,X,P=A.seven,A.net,A.six,A.plus
local day=86400
local function name(guild) return guild and "G" or "R" end
local function mark(guild)
    local s=A.s
    s.snap7[name(guild)]=nil s.guild7=nil N.dirty=true
end
local function visible(r)
    if not N.active() then return false end
    if r.guild then return X.guild() and r.guild==X.guild() end
    return N.realm.enabled()
end
function Y.active(r)
    return r and A.s.live7[r.id]==r and visible(r) and r.done<r.qty and r.ends>A.now()
end
function Y.post(r)
    if not visible(r) or N.blocked(r.assign or "") then return nil,"Check the Realm, guild or assigned supplier." end
    if r.done>=r.qty or r.ends<=A.now() then return nil,"Start a new cycle first." end
    local n=0
    for _,o in pairs(A.s.live7) do if o~=r and o.guild==r.guild then n=n+1 end end
    if n>=6 then return nil,"Pause a plan first. Six live plans per audience." end
    A.s.live7[r.id]=r mark(r.guild)
    return true
end
function Y.pause(r)
    A.s.live7[r.id]=nil mark(r.guild)
end
function Y.plan(key,qty,unit,days,guild,assign,label)
    local out,why=A.row(key,qty)
    if not out then return nil,why end
    if #A.db.plans7>=30 or not A.int(unit,0,A.MAX) or unit*qty>A.MAX or (days~=0 and days~=1 and days~=7)
        or not X.validText(label or "",32) then return nil,"Check the unit cap, title and plan limit (30)." end
    local g=guild and X.guild() or nil
    if guild and not g then return nil,"Join a guild first." end
    if A.trim(assign)~="" then
        assign=A.partner(assign)
        if not g or not assign or assign:lower()==A.me():lower() then return nil,"Assignments need another player and Guild scope." end
    else assign=nil end
    local r={id=A.newID(),key=out.key,qty=qty,unit=unit,days=days,guild=g,assign=assign,label=label or "",
        done=0,ends=A.now()+(days==0 and day or days*day),credits={}}
    local ok,msg=Y.post(r)
    if not ok then return nil,msg end
    table.insert(A.db.plans7,1,r)
    return r
end
function Y.restart(r)
    if N.pending and N.pending.fill7==r or A.s.pin and A.s.pin.fill7==r or A.s.pending and A.s.pending.fill7==r then
        return nil,"Finish the outstanding handover first."
    end
    Y.pause(r)
    r.id=A.newID() r.done=0 r.credits={} r.ends=A.now()+math.max(1,r.days)*day
    return Y.post(r)
end
function Y.remove(r)
    if N.pending and N.pending.fill7==r or A.s.pin and A.s.pin.fill7==r or A.s.pending and A.s.pending.fill7==r then return nil,"Review this order first." end
    for i,v in ipairs(A.db.plans7) do if v==r then Y.pause(r) table.remove(A.db.plans7,i) return true end end
end
local function snapshot(guild)
    local s=A.s
    local index=name(guild)
    if s.snap7[index] then return s.snap7[index] end
    local rows={}
    for _,r in ipairs(A.db.plans7) do
        if Y.active(r) and name(r.guild)==index then
            rows[#rows+1]=table.concat({r.id,r.key,r.qty,r.done,r.unit,r.ends,r.days,r.assign or "",r.label},"~")
        end
    end
    local v=A.s.shop6
    local style=v and X.visible(v) and name(v.guild)==index and v.style7
    local badge=style and v.badge7 or ""
    local score=guild and A.db.prefs7.share and A.db.keepHistory and Y.contributed() or 0
    local f={rev=A.newID(),active=#rows>0 or style or score>0,group=guild and X.guild()}
    f.body=table.concat({"US "..f.rev,score,style or 0,badge,table.concat(rows,"^")},"^")
    s.snap7[index]=f return f
end
Y.mark=mark
function Y.publish(p,now,send)
    if not p.modern then return end
    local f=snapshot(false)
    if not f.active and not p.had7 or p.rev7==f.rev and now-p.last7<70+N.realm.delay()*.6 then return end
    if send(p,f.body,function() return A.s.snap7.R==f end) then
        p.rev7=f.rev p.last7=now p.had7=f.active return true
    end
end
function Y.readOrders(who,ch,data,now)
    local guild=ch=="GUILD" and X.guild() or nil
    if not guild and (ch~="WHISPER" or not N.realm.has(who)) then return end
    local index=name(guild)..who:lower()
    local v,score,style,badge,body=data:match("^US (%d+)%^(%d+)%^(%d+)%^([^%^]*)%^(.*)$")
    if not X.validText(badge,18) then return end
    v,score,style=tonumber(v),tonumber(score),tonumber(style)
    local s=A.s
    local prev=s.incoming7[index]
    if not A.int(v,1,999999999999) or not A.int(style,0,6) or not A.int(score,0,guild and 99999999 or 0)
      or prev and (v<prev.rev or v==prev.rev and prev.raw~=data) or not prev and #A.keys(s.incoming7)>=1100 then return end
    local f={raw=data,owner=who,badge=badge,style=style,score=score,rev=v,rows={},guild=guild,untilTime=now+160+(guild and 0 or N.realm.delay())}
    local ids={}
    if body~="" then
        for part in (body.."^"):gmatch("([^%^]*)%^") do
            local id,k,q,d,u,e,p,a,t=part:match("^(%d+)~([%d:%-]+)~(%d+)~(%d+)~(%d+)~(%d+)~(%d+)~([^~]*)~([^~]*)$")
            id,q,d,u,e,p=tonumber(id),tonumber(q),tonumber(d),tonumber(u),tonumber(e),tonumber(p)
            if not A.int(id,1,999999999999) or ids[id] or #f.rows>=6 or A.key(k)~=k or not A.int(q,1,99999)
              or not A.int(d,0,q-1) or not A.int(u,0,A.MAX) or q*u>A.MAX or not A.int(e,now+1,now+7*day+3)
              or (p~=0 and p~=1 and p~=7) or a~="" and (not guild or not A.person(a)) or not X.validText(t,32) then return end
            ids[id]=true
            f.rows[#f.rows+1]={id=id,owner=who,index=index,rev=v,key=k,qty=q,done=d,unit=u,ends=e,days=p,guild=guild,assign=a~="" and a or nil,label=t}
        end
    end
    s.incoming7[index]=f s.caps7[who:lower()]=now N.dirty=true
end
local function fresh(f)
    return f and visible(f) and f.untilTime>A.now() and not N.blocked(f.owner) and (f.guild or N.realm.has(f.owner))
end
function Y.requests(guild)
    local list={}
    for _,f in pairs(A.s.incoming7) do
        if fresh(f) and (not guild or f.guild) then
            for _,r in ipairs(f.rows) do if r.ends>A.now() then list[#list+1]=r end end
        end
    end
    table.sort(list,function(a,b)
        local function rank(r) return r.assign==A.me() and 1 or A.db.suppliers7[r.owner:lower()] and 2 or 3 end
        if rank(a)~=rank(b) then return rank(a)<rank(b) end
        return a.ends<b.ends
    end)
    return list
end
function Y.supply(r,qty,unit)
    local f=A.s.incoming7[r.index]
    local same=false
    if f then
        for _,v in ipairs(f.rows) do
            if v.id==r.id and v.key==r.key and v.qty==r.qty and v.done==r.done and v.assign==r.assign and v.unit==r.unit and v.ends==r.ends then same=true end
        end
    end
    if not same or not fresh(f) or r.ends<=A.now() or r.assign and r.assign:lower()~=A.me():lower()
        or not A.int(qty,1,r.qty-r.done) or not A.int(unit,0,r.unit) then return nil,"Recheck assignment, remaining units and unit cap." end
    local o,why=A.save({seller=A.me(),out={key=r.key,qty=qty},mats={},fee=unit*qty})
    if not o then return nil,why end
    local ok,err=N.list(o,"One player",r.owner)
    if not ok then A.remove(o) return nil,err end
    o.guild7=r.guild
    return o
end
function Y.matches(r,o)
    return Y.active(r) and P.lot(o) and o.out.key==r.key and #o.mats==0 and o.out.qty<=r.qty-r.done
        and o.fee<=r.unit*o.out.qty and (not r.assign or o.seller:lower()==r.assign:lower())
        and (not r.guild or o.channel=="GUILD" or o.channel=="WHISPER")
end
function Y.fills(r)
    local list={}
    for _,o in ipairs(A.search(r.key)) do if Y.matches(r,o) then list[#list+1]=o end end
    table.sort(list,function(a,b)
        local x,y=A.db.suppliers7[a.seller:lower()],A.db.suppliers7[b.seller:lower()]
        if not x~=not y then return x~=nil end
        return a.fee/a.out.qty<b.fee/b.out.qty
    end)
    return list
end
function Y.reserve(r,o)
    if not Y.matches(r,o) then return nil,"Terms or remaining target changed." end
    local ok,err=N.request(o)
    if ok then N.pending.fill7=r N.pending.order=nil end
    return ok,err
end
function Y.contributed()
    local n=0
    for _,r in ipairs(A.db.receipts) do if r.sold and r.guild7 and r.guild7==X.guild() and A.now()-r.at<7*day then n=n+r.out.qty end end
    return n
end
function Y.leaders()
    local list={}
    if A.db.prefs7.share and A.db.keepHistory then list[1]={owner=A.me(),score=Y.contributed()} end
    for _,f in pairs(A.s.incoming7) do
        if f.guild and fresh(f) and f.score>0 then list[#list+1]=f end
    end
    table.sort(list,function(a,b) return a.score>b.score end)
    return list
end
function Y.outcome(pin,result)
    if result~="Completed" then return end
    local o,r=pin.terms,pin.fill7
    if A.db.keepHistory and A.db.receipts[1] then
        local row=A.db.receipts[1]
        row.ref7=Y.reference(pin) row.guild7=pin.guild7 or r and r.guild
        if row.guild7 then mark(true) end
    end
    if not pin.selling and r and r.done+o.out.qty<=r.qty then
        r.done=r.done+o.out.qty
        if A.db.keepHistory then r.credits[pin.partner]=(r.credits[pin.partner] or 0)+o.out.qty end
        mark(r.guild)
        if r.done==r.qty then A.notify("request","Order filled   /   "..A.title(o.out)) end
    end
    if Y.completed then Y.completed(pin) end
end
function Y.step(now)
    local s=A.s
    if now<s.next7 then return end
    s.next7=now+1
    for k,t in pairs(s.talks) do
        if now>=t.untilTime+60 then s.talks[k]=nil
        elseif not t.endState and not Y.current(t) then t.endState="Closed" N.dirty=true end
    end
    for index,f in pairs(s.incoming7) do if now>=f.untilTime+750 then s.incoming7[index]=nil end end
    for _,r in ipairs(A.db.plans7) do
        if s.live7[r.id] then
            if not visible(r) then Y.pause(r)
            elseif r.ends<=now then
                if r.days>0 then Y.restart(r) else Y.pause(r) end
            end
        end
    end
    local guild=X.guild()
    if guild~=s.group7 then s.group7=guild mark(true) end
    if guild and N.active() and now>=(s.guild7 or 0) then
        s.snap7.G=nil
        local f=snapshot(true)
        if f.active or s.had7==guild then
            if N.send("GUILD",nil,f.body,false,function() return s.snap7.G==f and X.guild()==guild end) then
                s.had7=f.active and guild or nil s.guild7=now+60
            end
        else s.guild7=math.huge end
    end
    if Y.pulse then Y.pulse(now) end
end
