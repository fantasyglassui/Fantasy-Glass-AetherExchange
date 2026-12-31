-- One bounded queue for the add-on data channel. No chat text, player
-- inventory, saved drafts or history go on this channel.
local _,A=...
local prefix="AetherEx2"
local N={ready=false,attempt=0,serial=0,credit=5,queue={},pieces={},limits={}}
A.net=N
local stats={sent=0,direct=0,failed=0,received=0,held=0,expired=0}
N.stats=stats
local frame=CreateFrame("Frame")
local channels={GUILD=true,PARTY=true,RAID=true,WHISPER=true}
local function secret(x) return issecretvalue and issecretvalue(x) end
local function yes(fn)
    local v=A.call(fn)
    return not secret(v) and (v==true or v==1)
end
function N.group()
    if yes(IsInRaid) then return "RAID" end
    if yes(IsInGroup) then return "PARTY" end
end
function N.guild() return yes(IsInGuild) end
function N.active()
    return N.ready and A.db and not A.db.offline and A.me()~=nil
end
function N.status()
    if A.db.offline then return "Market paused" end
    if not N.active() then return "Add-on messaging unavailable" end
    local group=N.group()
    local g=group=="RAID" and "Raid" or group and "Party"
    return (N.guild() and ("Guild"..(g and " + "..g or "")) or g or "Direct only")
end
function N.problem(text)
    N.error=text N.errorUntil=A.now()+12
    if A.status and A.window:IsShown() then A.V.say(text) end
end
local function enable()
    if N.ready then return end
    local c=C_ChatInfo
    if not c or type(c.RegisterAddonMessagePrefix)~="function" or type(c.SendAddonMessage)~="function" then return end
    local ok,r=pcall(c.RegisterAddonMessagePrefix,prefix)
    if not ok or secret(r) then return end
    local e=Enum and Enum.RegisterAddonMessagePrefixResult
    if r==true or r==(e and e.Success or 0) or r==(e and e.DuplicatePrefix or 1) then
        local registered,value=pcall(frame.RegisterEvent,frame,"CHAT_MSG_ADDON")
        N.ready=registered and value~=false
    end
end
local function destination(peer)
    if not A.person(peer) then return end
    local me=A.me()
    local realm=me and me:match("^[^-]+%-(.+)")
    local name,r=peer:match("^([^-]+)%-(.+)")
    if realm and r:lower()==realm:lower() then return name end
    return peer
end
-- A successful queue result can still be followed by a system rejection.
-- Match only a recent attempted delivery, never a name from a roster alone.
local sent,reported,offline,nextSend={},{},{},{}
local clock=0
local function rememberSend(m,now)
    local entry={peer=m.to,target=destination(m.to),untilTime=now+4}
    sent[#sent+1]=entry
    nextSend[m.to:lower()]=clock+((m.data:sub(1,3)=="ZH " or N.congested and now<N.congested) and .55 or .25)
    return entry
end
local function forget(entry)
    for i=#sent,1,-1 do
        if sent[i]==entry then table.remove(sent,i) return end
    end
end
local function sweep(now)
    for i=#sent,1,-1 do if sent[i].untilTime<=now then table.remove(sent,i) end end
    for id,r in pairs(reported) do if r.untilTime<=now then reported[id]=nil end end
    for k,t in pairs(nextSend) do if clock>=t then nextSend[k]=nil end end
end
function N.blocked(peer) return offline[peer:lower()]~=nil or A.plus.isBlocked(peer)~=nil end
-- Only an explicit direct action or a new packet from this character can
-- reopen a failed route. Rescanning a cached roster is not evidence.
function N.tryAgain(peer)
    if A.plus.isBlocked(peer) then return false end
    local key=peer:lower()
    if offline[key] and A.now()-offline[key]<10 then return false end
    offline[key]=nil
    return true
end
local function failed(peer,now)
    local key=peer:lower()
    if offline[key] then return end
    offline[key]=now
    stats.failed=stats.failed+1
    for i=#N.queue,1,-1 do
        local m=N.queue[i]
        if m.ch=="WHISPER" and m.to:lower()==key then table.remove(N.queue,i) end
    end
    N.unreachable(peer)
end
local function extract(text,fmt)
    if secret(fmt) or type(fmt)~="string" then return end
    local i,j=fmt:find("%s",1,true)
    if not i then i,j=fmt:find("%1$s",1,true) end
    if not i then return end
    local last=#text-(#fmt-j)
    if last<i or text:sub(1,i-1)~=fmt:sub(1,i-1) or text:sub(last+1)~=fmt:sub(j+1) then return end
    return text:sub(i,last):lower()
end
local function rejection(consume,text,_,_,_,_,_,_,_,_,_,id)
    if #sent==0 and not next(reported) then return false end
    if secret(text) or type(text)~="string" or #text>512 then return false end
    local name=extract(text,ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing.")
        or extract(text,ERR_CHAT_PLAYER_AMBIGUOUS_S)
    if not name or #name>96 then return false end
    local now=A.now()
    -- One system event can visit multiple chat windows in either order.
    -- Use the line ID to hide only that event, consuming one send receipt.
    local line=not secret(id) and type(id)=="number" and id>0 and id or ("frame"..clock)
    local r=reported[line]
    if r and r.name==name and r.untilTime>now then return true end
    for i=1,#sent do
        local s=sent[i]
        if now<s.untilTime and (name==s.target:lower() or name==s.peer:lower()) then
            if consume then
                table.remove(sent,i)
                reported[line]={name=name,untilTime=now+2}
                failed(s.peer,now)
            end
            return true
        end
    end
    return false
end
local filter=ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
if filter then
    pcall(filter,"CHAT_MSG_SYSTEM",function(_,_,...)
        local ok,match=pcall(rejection,false,...)
        return ok and match==true
    end)
end
-- Leave room for the prefix and part headers in each game message. Fragments
-- cannot be spliced across senders, channels, or sequence numbers.
local SIZE=188
function N.send(ch,to,body,fast,valid)
    if not N.active() or not channels[ch] or #body>4096 or body:find("[%c|]") then return false end
    if ch=="WHISPER" and (not A.person(to) or N.blocked(to)) then return false end
    local realm=body:sub(1,1)=="Z"
    local count=math.ceil(#body/SIZE)
    if #N.queue+count>(fast and 190 or 140) then
        N.problem("Market queue busy. Wait a moment and retry.") return false
    end
    N.serial=N.serial%999999+1
    local at=#N.queue+1
    if fast then
        for i,m in ipairs(N.queue) do if not m.fast then at=i break end end
    end
    for i=1,count do
        local data=body
        if count>1 then
            data="P "..N.serial.." "..i.." "..count.." "..body:sub((i-1)*SIZE+1,i*SIZE)
        end
        table.insert(N.queue,at+i-1,{ch=ch,to=to,data=data,fast=fast,realm=realm,valid=valid,expires=A.now()+(fast and 14 or 45)})
    end
    return true
end
function N.direct(peer,body,valid) return N.send("WHISPER",peer,body,true,valid) end
local function pump(dt)
    if not N.active() then return end
    N.credit=math.min(5,N.credit+dt*4)
    local now=A.now()
    if N.retry and now<N.retry then return end
    local i=1
    while N.credit>=1 and i<=#N.queue do
        local m=N.queue[i]
        local key=m.ch=="WHISPER" and m.to:lower()
        if now>=m.expires or offline[key] or (key and A.plus.isBlocked(key)) or (m.realm and not N.realm.enabled()) or (m.valid and not m.valid()) then
            if now>=m.expires then stats.expired=stats.expired+1 end
            table.remove(N.queue,i)
        elseif key and nextSend[key] and clock<nextSend[key] then
            -- Leave time for a rejection between parts without stalling other recipients.
            i=i+1
        else
            table.remove(N.queue,i)
            N.credit=N.credit-1
            local api=C_ChatInfo and C_ChatInfo.SendAddonMessage
            local ok,r,entry
            if key then
                entry=rememberSend(m,now)
                ok,r=pcall(api,prefix,m.data,m.ch,entry.target)
            else ok,r=pcall(api,prefix,m.data,m.ch) end
            local e=Enum and Enum.SendAddonMessageResult or {}
            if not ok or secret(r) then r=false end
            if r==(e.AddonMessageThrottle or 3) or r==(e.ChannelThrottle or 8) or r==(e.AddOnMessageLockdown or 11) then
                if entry then forget(entry) end
                if not offline[key] then table.insert(N.queue,i,m) end
                stats.held=stats.held+1
                N.backoff=math.min(8,(N.backoff or 1)*2)
                N.retry=now+N.backoff N.congested=now+15
                N.problem("WoW postponed market messages. Retrying automatically.")
                return
            end
            if key and r==(e.TargetOffline or 12) then
                failed(m.to,now)
            elseif r~=true and r~=(e.Success or 0) then
                stats.failed=stats.failed+1
                -- Some clients defer the explanation to CHAT_MSG_SYSTEM.
                if entry and (not ok or (r~=nil and r~=(e.GeneralError or 9))) then forget(entry) end
                if not m.realm then N.problem("WoW declined a market message. Check your group or player name and retry.") end
            else
                N.backoff=nil
                stats.sent=stats.sent+1
                if key then stats.direct=stats.direct+1 end
            end
        end
    end
end
local function receive(p,data,ch,sender)
    if secret(p) or secret(data) or secret(ch) or secret(sender) or p~=prefix or not N.active() then return end
    if not channels[ch] or type(data)~="string" or #data>215 or data:find("[%c|]") or
        type(sender)~="string" or #sender>96 then return end
    if ch=="GUILD" and not N.guild() or ch~="WHISPER" and ch~="GUILD" and ch~=N.group() then return end
    local who=A.partner(sender)
    if not who or A.plus.isBlocked(who) or who:lower()==A.me():lower() then return end
    local now=A.now()
    local k=who:lower()
    if not N.limits[k] then
        if N.limitCount>=1024 then return end
        N.limits[k]={start=now,n=0} N.limitCount=N.limitCount+1
    end
    local l=N.limits[k]
    if now>=l.start+10 then l.start=now l.n=0 end
    l.n=l.n+1
    if l.n>62 then return end
    if data:sub(1,2)=="P " then
        local id,i,n,part=data:match("^P (%d+) (%d+) (%d+) (.+)$")
        if not id or #id>6 or #i>2 or #n>2 then return end
        i,n=tonumber(i),tonumber(n)
        if i<1 or n<2 or i>n or n>22 or #part>SIZE or (i<n and #part~=SIZE) then return end
        local key=k.."/"..ch.."/"..id
        local t=N.pieces[key]
        if not t then
            local count=0
            for _ in pairs(N.pieces) do count=count+1 end
            if count>=48 then return end
            t={n=n,parts={},left=n,untilTime=now+14}
            N.pieces[key]=t
        end
        if t.n~=n or t.untilTime<=now or (t.parts[i] and t.parts[i]~=part) then N.pieces[key]=nil return end
        if t.parts[i] then return end
        t.parts[i]=part t.left=t.left-1
        if t.left~=0 then return end
        N.pieces[key]=nil
        data=table.concat(t.parts)
        if #data>4096 then return end
    elseif #data>SIZE then return end
    if ch~="WHISPER" and offline[k] and now-offline[k]>=10 and data:match("^ZH %d+$") then
        -- Inbound guild or party traffic proves the peer returned, unlike a cached roster.
        offline[k]=nil
    end
    if ch=="WHISPER" then
        if offline[k] then
            if now-offline[k]<2 or not (data:match("^ZH %d+$") or data:match("^L ") or data:match("^R %d+ L ")) then return end
            offline[k]=nil
        end
        -- A reply closes the window for matching an unrelated later error.
        for i=#sent,1,-1 do if sent[i].peer:lower()==k then table.remove(sent,i) end end
    end
    stats.received=stats.received+1 stats.last=now
    N.receive(who,ch,data,now)
end
N.limitCount=0
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("CHAT_MSG_SYSTEM")
frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("GROUP_ROSTER_UPDATE")
frame:RegisterEvent("PLAYER_GUILD_UPDATE")
frame:SetScript("OnEvent",function(_,event,...)
    if not A.s then return end
    if event=="CHAT_MSG_SYSTEM" then
        pcall(rejection,true,...)
    elseif event=="CHAT_MSG_ADDON" then
        local ok=pcall(receive,...)
        if not ok then N.problem("Couldn't read a market update. Refresh to retry.") end
    else
        enable()
        N.roster=true
    end
end)
local elapsed=0
frame:SetScript("OnUpdate",function(_,dt)
    if not A.s then return end
    clock=clock+dt
    elapsed=elapsed+dt
    if elapsed>=.5 then
        elapsed=0
        local now=A.now()
        sweep(now)
        for key,p in pairs(N.pieces) do if p.untilTime<=now then N.pieces[key]=nil end end
        for key,t in pairs(N.limits) do
            if t.start+20<now then N.limits[key]=nil N.limitCount=N.limitCount-1 end
        end
        if not N.ready and now>=N.attempt then enable() N.attempt=now+30 end
        N.step(now)
    end
    if #N.queue>0 then pump(dt) end
end)
