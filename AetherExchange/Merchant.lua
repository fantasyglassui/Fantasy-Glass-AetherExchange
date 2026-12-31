-- Session-only publications. Personal details never leave the character unless a shop is opened.
local _,A=...
local N,C=A.net,A.commissions
local X={status={"Available","Busy","Away"},durations={1,3,5,10}}
A.six=X
function X.init(d,s)
    for _,k in ipairs({"pins6","shop6","presets6","exports6"}) do
        if type(d[k])~="table" then d[k]={} end
    end
    A.seven.init(d,s)
    s.stores6={} s.bids6={} s.caps6={} s.reply6={} s.feed6={}
    if d.keepHistory==false then d.recovery6=nil end
    if d.recovery6 and d.recovery6.untilTime<=A.now() then d.recovery6=nil end
    AetherExchangeBoardDigest=nil
    AetherExchangeGuildDigest=nil AetherExchangeMerchantDigest=nil AetherExchangePriceDigest=nil
end
function X.guild()
    if not N.guild() then return end
    local g=A.call(GetGuildInfo,"player")
    if (not issecretvalue or not issecretvalue(g)) and type(g)=="string" and g~="" then return g end
end
function X.validText(t,n)
    return type(t)=="string" and #t<=n and not t:find("[%c|@<>~^{}\\]") and not t:find("://",1,true)
end
function X.badge(n)
    for _,v in ipairs({500,100,50,10}) do if n>=v then return v.."+" end end
    return "New"
end
function X.sales()
    local n=0
    for _,r in pairs(A.db.records) do n=n+r.both end
    return n
end
local function wire(shop)
    return table.concat({"WS",shop.id,shop.expires,shop.state,shop.job,shop.job2,shop.cut,shop.claim,shop.title,shop.hours,shop.desc},"~")
end
function X.openShop(d)
    if not N.active() or (d.guild and not X.guild()) or (not d.guild and not N.realm.enabled()) then
        return nil,"Check the selected market and guild connection."
    end
    local cut=tonumber(d.cut or 0)
    local title=A.trim(d.title)
    if title=="" or not X.validText(title,32) or not X.validText(d.desc or "",88) or not X.validText(d.hours or "",30)
        or not A.int(cut,0,90) or not A.int(d.state or 1,1,3) then
        return nil,"Use short plain text, no links or mentions, and a guild discount from 0 to 90%."
    end
    local old=A.s.shop6
    if old and old.guild~=(d.guild or nil) then return nil,"Close your current storefront before changing audience." end
    A.db.shop6={title=title,desc=A.trim(d.desc),hours=A.trim(d.hours),cut=tostring(cut),state=d.state or 1,guild=d.guild or nil,share=d.share}
    local p=A.db.profile
    local v=A.copy(A.db.shop6)
    v.seller=A.me() v.id=A.newID() v.expires=A.now()+900 v.guildName=d.guild and X.guild()
    v.job=p[1] v.job2=p[2] v.cut=d.guild and cut or 0
    v.claim=d.share and A.db.keepHistory and X.sales() or 0
    v.style7=A.db.prefs7.style v.badge7=A.db.prefs7.badge
    A.s.shop6=v
    A.seven.mark(v.guild)
    X.changed(v.guild)
    return v
end
function X.changed(guild)
    local s=A.s
    if guild then s.guildRev=A.newID() s.guildNext=nil else s.rev6=A.newID() end
    N.dirty=true
end
function X.closeShop()
    local v=A.s.shop6
    if not v then return end
    A.s.shop6=nil A.seven.mark(v.guild) X.changed(v.guild)
end
function X.shops(guild)
    local list={}
    for _,v in pairs(A.s.stores6) do
        if (not guild or v.guild) and X.visible(v) then list[#list+1]=v end
    end
    table.sort(list,function(a,b) return a.title<b.title end)
    return list
end
function X.visible(v)
    if not v or v.expires<=A.now() then return false end
    if A.s.shop6==v then return true end
    return A.s.stores6[v.seller:lower()]==v and v.lease>A.now() and
        (v.guild and X.guild()==v.guildName or not v.guild and N.realm.has(v.seller)) and not N.blocked(v.seller)
end
function X.stock(v)
    local list={}
    if not X.visible(v) then return list end
    local ch=v.guild and "GUILD" or "REALM"
    local mine=A.s.shop6==v
    for _,o in pairs(mine and A.s.localOffers or A.s.inbox) do
        if (mine and o.route and o.route[ch] or not mine and o.channel==ch and o.seller:lower()==v.seller:lower())
          and o.status=="Available" and A.available(o,A.now()) then list[#list+1]=o end
    end
    table.sort(list,function(a,b) return a.id<b.id end)
    return list
end
-- Presets produce explicit fixed lots. A discount never silently changes a live offer.
function X.price(d)
    local key=A.key(d.item)
    local n,unit=tonumber(d.qty or 1),A.money(d.unit or "")
    local turn,off=tonumber(d.turn or 5),tonumber(d.off or 0)
    if not key or not A.int(n,1,99999) or not unit or not A.int(turn,2,99999) or not A.int(off,0,90) then
        return nil,"Check the item, unit fee, quantity, tier size (2+) and discount (0-90%)."
    end
    local v=A.s.shop6
    local guild=d.guild and v and v.guild and X.visible(v) and v.cut or 0
    local bulk=n>=turn and off or 0
    if unit*n>A.MAX then return nil,"Base fee exceeds the supported limit." end
    local fee=math.floor(unit*n*(100-bulk)*(100-guild)/10000+.5)
    return {out={key=key,qty=n},fee=fee,mats={},seller=A.me(),guildCut=guild,bulk=bulk}
end
function X.preset(d)
    local list=A.db.presets6
    local o,err=X.price(d)
    if not o then return nil,err end
    local name=A.trim(d.name)
    if name=="" or not X.validText(name,28) then return nil,"Choose a short preset name." end
    for _,r in ipairs(list) do if r.name==name then return nil,"Choose a different preset name." end end
    if #list>=30 then return nil,"Remove a preset first." end
    table.insert(list,1,{name=name,item=o.out.key,qty=d.qty,unit=d.unit,off=d.off,turn=d.turn,guild=d.guild})
    return true
end
function X.list(d,expected)
    local o,err=X.price(d)
    if not o then return nil,err end
    if not expected or expected.fee~=o.fee or expected.out.key~=o.out.key or expected.out.qty~=o.out.qty
        or expected.scope~=(d.guild and "Guild" or "Realm") then return nil,"Review the current price and audience again." end
    local v,why=A.save(o)
    if not v then return nil,why end
    local ok,msg=N.list(v,expected.scope)
    if not ok then A.remove(v) return nil,msg end
    return v
end
-- A reverse auction uses the existing private quote and final handover protocols.
function X.start(row,mats,fee,minutes,sealed)
    if A.s.round6 then return nil,"Finish the current auction first." end
    if not (minutes==1 or minutes==3 or minutes==5 or minutes==10) then return nil,"Choose a bidding interval." end
    local o,why=C.post(row,mats,fee,false)
    if not o then return nil,why end
    o.auction=o.checked+minutes*60 o.sealed=sealed and true or false
    A.s.round6=o C.cached=nil X.changed()
    return o
end
function X.bids(o)
    local list={}
    for _,q in pairs(A.s.contracts) do
        if q.o==o and q.buying and q.stage=="Received" then list[#list+1]=q end
    end
    table.sort(list,function(a,b)
        if a.fee==b.fee then return a.other<b.other end
        return a.fee<b.fee
    end)
    return list
end
function X.closed(o)
    if A.s.round6==o then A.s.round6=nil X.changed() end
end
local function summary(guild)
    local s=A.s
    local shop=s.shop6
    local a=not guild and s.round6
    local fields={"W6",guild and s.guildRev or s.rev6,shop and (not not shop.guild)==(not not guild) and wire(shop) or "-"}
    if a then
        local first=X.bids(a)[1]
        fields[4]=a.auction.." "..(a.sealed and "P" or "O").." "..(not a.sealed and first and first.fee or "-").." "..A.pack(a)
    else fields[4]="-" end
    return table.concat(fields,"^")
end
function X.publish(p,now,send)
    if not p.modern then return end
    local s=A.s
    if s.inspect6 and now<s.inspect6 and (not p.check6 or now-p.check6>60) and (not s.caps6[p.key] or now-s.caps6[p.key]>270) then
        if send(p,"WI 6") then p.check6=now return true end
    end
    local rev=s.rev6
    local active=s.round6 or s.shop6 and not s.shop6.guild
    if rev and (active or p.had6) and (p.rev6~=rev or now>=p.next6) then
        if p.ad6 and now-p.ad6<3 then return end
        if send(p,summary(false),function() return rev==s.rev6 end) then
            p.rev6=rev p.next6=now+52+N.realm.delay()*.6 p.ad6=now p.had6=active and true or nil
            return true
        end
    end
end
local function parseShop(body,who,guild,now)
    local id,t,state,j,k,cut,claim,title,hours,desc=body:match("^WS~(%d+)~(%d+)~(%d+)~(%d+)~(%d+)~(%d+)~(%d+)~([^~]+)~([^~]*)~([^~]*)$")
    local v={id=tonumber(id),expires=tonumber(t),state=tonumber(state),job=tonumber(j),job2=tonumber(k),cut=tonumber(cut),
        claim=tonumber(claim),title=title,hours=hours,desc=desc,seller=who,lease=now+130+(guild and 0 or N.realm.delay()),guild=guild,guildName=guild and X.guild()}
    if A.int(v.id,1,999999999999) and A.int(v.expires,now+1,now+903) and X.status[v.state] and A.jobs[v.job] and A.jobs[v.job2]
        and A.int(v.cut,0,guild and 90 or 0) and A.int(v.claim,0,99999999) and X.validText(title,32)
        and X.validText(hours,30) and X.validText(desc,88) and wire(v)==body then return v end
end
function X.forget(k)
    local s=A.s
    local a=s.bids6[k]
    if a then s.orders[A.ref(a)]=nil s.bids6[k]=nil end
    s.stores6[k]=nil s.caps6[k]=nil N.dirty=true
end
function X.receive(who,ch,data,now)
    local guild=ch=="GUILD" or nil
    if guild and not X.guild() or not guild and (ch~="WHISPER" or not N.realm.has(who)) then return end
    local s,k=A.s,who:lower()
    if not guild and (data=="WI 6" or data=="WR 6") then
        if data=="WI 6" and (not s.reply6[k] or now-s.reply6[k]>=20) then s.reply6[k]=now N.send("WHISPER",who,"WR 6") N.send("WHISPER",who,"ZJ 7") end
        s.caps6[k]=now N.dirty=true return
    end
    local rev,shop,round=data:match("^W6%^(%d+)%^([^%^]+)%^(.+)$")
    rev=tonumber(rev)
    if not A.int(rev,1,999999999999) or (guild and round~="-") then return end
    local index=(guild and "G" or "R")..k
    local old=s.feed6[index]
    if old and (old.rev>rev or old.rev==rev and old.raw~=data) then return end
    if not old and #A.keys(s.feed6)>=500 then return end
    local v=shop~="-" and parseShop(shop,who,guild,now)
    if shop~="-" and not v then return end
    local o
    if round~="-" then
        local deadline,kind,best,raw=round:match("^(%d+) ([OP]) ([%d%-]+) (L .+)$")
        o=raw and A.decode(raw,now,who)
        if not o or o.rev~=1 or o.mode~="A" or A.pack(o)~=raw or not A.int(tonumber(deadline),o.checked+60,o.checked+600)
            or best~="-" and (kind=="P" or not A.int(tonumber(best),0,o.fee)) then return end
        local prior=s.orders[A.ref(o)]
        if prior then
            if not prior.auction or A.pack(prior)~=raw or prior.auction~=tonumber(deadline) or prior.sealed~=(kind=="P") then return end
            o=prior
        elseif #A.keys(s.orders)>=400 then return end
        o.auction=tonumber(deadline) o.sealed=kind=="P" o.low6=tonumber(best) o.lease=now+130
    end
    local last=s.stores6[k]
    if v then
        if not last or last.id<=v.id then s.stores6[k]=v end
    elseif last and last.guild==guild then s.stores6[k]=nil end
    if not guild then
        local prior=s.bids6[k]
        if prior and prior~=o then s.orders[A.ref(prior)]=nil end
        s.bids6[k]=o
        if o then s.orders[A.ref(o)]=o A.logDemand(o) end
        s.caps6[k]=now
    end
    s.feed6[index]={rev=rev,raw=data,expires=now+930}
    N.dirty=true
end
function X.step(now)
    local s=A.s
    if s.next6 and now<s.next6 then return end
    s.next6=now+1
    if A.db.recovery6 and A.db.recovery6.untilTime<=now then A.db.recovery6=nil end
    for k,f in pairs(s.feed6) do if now>=f.expires then s.feed6[k]=nil end end
    for k,v in pairs(s.stores6) do if not X.visible(v) then s.stores6[k]=nil N.dirty=true end end
    for k,o in pairs(s.bids6) do if s.orders[A.ref(o)]~=o then s.bids6[k]=nil N.dirty=true end end
    if s.shop6 and (now>=s.shop6.expires or s.shop6.guild and s.shop6.guildName~=X.guild() or
        not s.shop6.guild and not N.realm.enabled() or not N.active()) then X.closeShop() end
    if s.guildRev and N.guild() and now>=(s.guildNext or 0) then
        local rev=s.guildRev
        local shop=s.shop6
        if N.send("GUILD",nil,summary(true),false,function() return s.guildRev==rev and (not shop or not shop.guild or shop.guildName==X.guild()) end) then
            s.guildNext=shop and shop.guild and now+52 or math.huge
        end
    end
    for _,o in pairs(s.posts) do
        if o.auction and not o.finished6 and now>=o.auction then
            o.finished6=true A.notify("request","Bidding closed. Review the received bids.") N.dirty=true
        end
    end
    if X.updateMini and A.mini6 then X.updateMini() end
    if X.exports then X.exports(now) end
    if A.window and A.window:IsShown() and (A.V.page=="Auction6" or A.V.page=="Rounds6") then N.dirty=true end
end
