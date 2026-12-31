-- Linked buyer orders. Each line keeps its own quote, stock check, hold and outcome.
local _,A=...
local P,N,C,J,F=A.plus,A.net,A.commissions,A.jobs4,A.crafting
P.states={O="Open",R="Reserved",H="On hold",D="Delivered",X="Needs review",C="Closed"}
local function bump(v)
    v.rev=v.rev+1 v.next=nil N.dirty=true
end
local function message(v)
    local lines={"VM",v.id,v.rev,v.expires,v.closed and "C" or "A"}
    for _,l in ipairs(v.lines) do
        lines[#lines+1]=l.id..","..l.status..","..l.out.qty..","..l.out.key..","..l.fee
    end
    return table.concat(lines," ")
end
function P.mine()
    return A.s.ownProject
end
function P.publish(rows,guild)
    if P.mine() and not P.mine().closed then return nil,"Finish the current project first." end
    if #rows<2 or #rows>5 or #rows+#A.keys(A.s.posts)>5 then return nil,"Use two to five items within the five open-order limit." end
    if #N.queue>80 then return nil,"Network busy. Retry shortly." end
    local who=A.me()
    local seen={}
    for _,r in ipairs(rows) do
        local ok,err=A.valid({seller=who,out=r.out,mats=r.mats,fee=r.fee})
        if not ok then return nil,err end
        if seen[r.out.key] then return nil,"Combine duplicate items first." end
        seen[r.out.key]=true
        for _,o in pairs(A.s.posts) do if o.out.key==r.out.key then return nil,"Close the existing order for this item." end end
    end
    local v={id=A.newID(),seller=who,lines={},guild=guild or nil,rev=1,expires=A.now()+900,mine=true}
    for _,r in ipairs(rows) do
        local o,why=C.post(r.out,r.mats,r.fee,guild)
        if not o then
            for _,l in ipairs(v.lines) do C.close(A.s.posts[l.id]) end
            return nil,why
        end
        v.guildName=o.guildName
        v.lines[#v.lines+1]={id=o.id,out=A.copy(o.out),fee=o.fee,status="O"}
    end
    A.s.ownProject=v
    A.s.projects[A.ref(v)]=v
    N.dirty=true return v
end
function P.order(v,l)
    if v.closed or l.status~="O" or A.s.projects[A.ref(v)]~=v then return end
    local o=v.mine and A.s.posts[l.id] or A.s.orders[v.seller:lower().."/"..l.id]
    if o and o.expires>A.now() and o.guild==v.guild and o.fee==l.fee and o.out.qty==l.out.qty and
        o.out.key==l.out.key and (v.mine or o.lease>A.now()) then return o end
end
function P.sendManifest(p,now,send)
    local v=P.mine()
    if not v or v.guild or not p.modern or now>=v.expires then return end
    if p.project~=v.id or p.projectRev~=v.rev or (not v.closed and now>=p.projectAt+55) then
        local rev=v.rev
        if send(p,message(v),function() return P.mine()==v and v.rev==rev end) then
            p.project=v.id p.projectRev=rev p.projectAt=now
            return true
        end
    end
end
function P.receive(who,ch,data,now)
    if ch=="WHISPER" and data:sub(1,3)~="VM " then P.proof(who,data,now) return end
    local guild=ch=="GUILD" or nil
    if not guild and (ch~="WHISPER" or not N.realm.has(who)) then return end
    local id,rev,expires,state,body=data:match("^VM (%d+) (%d+) (%d+) ([CA]) (.+)$")
    id,rev,expires=tonumber(id),tonumber(rev),tonumber(expires)
    if not A.int(id,1,999999999999) or not A.int(rev,1,999999) or not A.int(expires,now+1,now+903) then return end
    local v={seller=who,id=id,rev=rev,expires=expires,lease=now+125,guild=guild,lines={},closed=state=="C"}
    if guild then
        v.guildName=A.call(GetGuildInfo,"player")
        if not F.sameGuild(v) then return end
    end
    local k=A.ref(v)
    local old=A.s.projects[k]
    if A.s.closedProjects[k] or (old and (old.rev>rev or old.guild~=guild or old.expires~=expires)) then return end
    if not old and #A.keys(A.s.projects)>=100 then return end
    local seen={}
    for line in body:gmatch("%S+") do
        local oid,status,n,key,fee=line:match("^(%d+),([A-Z]),(%d+),([%d:%-]+),(%d+)$")
        oid,n,fee=tonumber(oid),tonumber(n),tonumber(fee)
        if not P.states[status] or not A.int(oid,1,999999999999) or not A.int(n,1,99999) or
            not A.int(fee,0,A.MAX) or A.key(key)~=key or seen[key] or seen[oid] or #v.lines>=5 then return end
        seen[key]=true seen[oid]=true
        v.lines[#v.lines+1]={id=oid,status=status,out={key=key,qty=n},fee=fee}
    end
    if #v.lines<2 or message(v)~=data then return end
    if old and old.rev==rev then
        if message(old)==data then old.lease=v.lease end
        return
    end
    if v.closed then
        A.s.projects[k]=nil
        if #A.keys(A.s.closedProjects)<300 then A.s.closedProjects[k]=expires end
    else
        A.s.projects[k]=v
    end
    N.dirty=true
end
local function findLine(id)
    local v=P.mine()
    if v and not v.closed then for _,l in ipairs(v.lines) do if l.id==id then return v,l end end end
end
function P.orderClosed(o,winner)
    local v,l=findLine(o.id)
    if l and l.status=="O" then
        l.status=winner and "R" or "X"
        l.contract=winner and winner.key
        bump(v)
    end
end
function P.hold(pin,id)
    local v,l=findLine(id)
    if l then
        pin.group6=v.guild and v.guildName or nil
        pin.project=id l.status="H" l.contract=nil bump(v)
    end
end
function P.lineResult(id,result)
    local v,l=findLine(id)
    if l and l.status=="H" then l.status=result=="Completed" and "D" or "X" bump(v) end
end
function P.closeProject(v)
    if not v or P.mine()~=v or v.closed then return end
    for _,l in ipairs(v.lines) do
        if l.status=="H" then return nil,"Finish your current handover first." end
    end
    v.closed=true
    for _,l in ipairs(v.lines) do
        local q=A.s.contracts[l.contract]
        if q then J.cancel(q) end
        C.close(A.s.posts[l.id])
        if l.status~="D" then l.status="C" end
    end
    bump(v) return true
end
function P.projectsTick(now)
    local s=A.s
    for k,t in pairs(s.closedProjects) do if now>=t then s.closedProjects[k]=nil end end
    for k,v in pairs(s.projects) do
        if now>=v.expires or (v.guild and not F.sameGuild(v)) or (not v.mine and
            (v.lease<=now or not v.guild and not N.realm.has(v.seller))) then
            s.projects[k]=nil
            if v.mine then s.ownProject=nil end
            N.dirty=true
        end
    end
    local v=P.mine()
    if not v then return end
    for _,l in ipairs(v.lines) do
        if l.status=="R" and not s.contracts[l.contract] then l.status="X" bump(v)
        elseif l.status=="H" and not ((s.pin and s.pin.project==l.id) or
            (s.pending and s.pending.project==l.id) or (A.trade.open and A.trade.pin and A.trade.pin.project==l.id)) then
            l.status="X" bump(v)
        end
    end
    if v.guild and (not v.next or not v.closed and now>=v.next) then
        local rev=v.rev
        if N.send("GUILD",nil,message(v),false,function() return F.sameGuild(v) and rev==v.rev end) then v.next=now+53 end
    end
end
-- Quote several independent lots together. Partial confirmation never binds another line.
function P.quoteSet(v,fees)
    if v.mine or v.closed or A.s.projects[A.ref(v)]~=v then return nil,"Contract changed." end
    local orders={}
    for i,l in ipairs(v.lines) do
        local o=P.order(v,l)
        if not o or not A.int(fees[i],0,o.fee) then return nil,"Check every fee and wait for all orders to load." end
        orders[i]=o
    end
    local sent={}
    for i,o in ipairs(orders) do
        local q,err=J.submit(o,fees[i])
        if not q then
            for _,r in ipairs(sent) do J.cancel(r) end
            return nil,err
        end
        sent[#sent+1]=q
    end
    return true
end
function P.sets(v)
    local people={}
    for _,q in pairs(A.s.contracts) do
        if q.buying and q.stage=="Received" then
            for _,l in ipairs(v.lines) do
                if P.order(v,l)==q.o then
                    local row=people[q.other] or {who=q.other,total=0,quotes={}}
                    row.total=row.total+q.fee row.quotes[#row.quotes+1]=q people[q.other]=row
                end
            end
        end
    end
    local result={}
    for _,r in pairs(people) do if #r.quotes==#v.lines then result[#result+1]=r end end
    table.sort(result,function(a,b) return a.total<b.total end)
    return result
end
function P.chooseSet(v,r)
    if v~=P.mine() or v.closed or #r.quotes~=#v.lines or #N.queue>130 then return nil,"Check the project and network queue." end
    for _,q in ipairs(r.quotes) do
        if A.s.contracts[q.key]~=q or q.stage~="Received" or q.o.pick or q.o.expires<=A.now() or
            A.s.posts[q.o.id]~=q.o then return nil,"A quote changed. Check all lines again." end
    end
    for _,q in ipairs(r.quotes) do
        local ok,why=J.choose(q)
        if not ok then return nil,why.." Check the queue for individual confirmations." end
    end
    return true
end
