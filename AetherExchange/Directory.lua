-- Use a temporary channel as a directory only. The display index used by
-- the roster API is not the chat number. Never inspect an unrelated roster.
local _,A=...
local N=A.net
local R={channel="AetherXNet",state="Starting",nextScan=0,nextJoin=0}
N.realm=R
local events=CreateFrame("Frame")
local function plain(v)
    if issecretvalue and issecretvalue(v) then return nil end
    return v
end
local function clearText(v)
    if type(plain(v))=="string" then return v end
end
local function isOurs(name)
    if not clearText(name) then return false end
    return name:gsub("^%d+%.%s*",""):lower()==R.channel:lower()
end
local function setState(s)
    if s~=R.state then R.state=s N.dirty=true end
end
function R.enabled()
    return N.active() and not A.db.realmOff
end
function R.locked()
    return plain(A.call(InCombatLockdown)) or plain(A.call(C_ChatInfo and C_ChatInfo.InChatMessagingLockdown))
end
local function joined()
    local id,name=A.call(GetChannelName,R.channel)
    if not A.int(plain(id),1,9999) or (clearText(name) and name~="" and not isOurs(name)) then return end
    return id
end
local function info(i,id)
    local name,header,_,num,count=A.call(GetChannelDisplayInfo,i)
    if not isOurs(name) or plain(header) or (plain(num) and num~=0 and num~=id) then return end
    return true,plain(count)
end
local function indexFor(id)
    local n=plain(A.call(GetNumDisplayChannels))
    if not A.int(n,1,512) then return end
    for i=1,n do
        local match,count=info(i,id)
        if match then return i,count end
    end
end
local function readMembers(now,id)
    local get=C_ChatInfo and C_ChatInfo.GetChannelRosterInfo or GetChannelRosterInfo
    if type(get)~="function" then return end
    local index,count=indexFor(id)
    if not index then return end
    if not A.int(count,1,100000) then count=plain(A.call(GetNumChannelMembers,index)) end
    -- A missing count must not silently reduce the market to roster row 1.
    -- Probe one bounded page until the first empty row if no count is given.
    local noCount=not A.int(count,1,100000)
    if noCount then count=120 end
    R.rosterSize=noCount and 0 or count
    local start=R.offset or 1
    if start>count then start=1 end
    local last=math.min(count,start+119)
    local read=0
    for j=start,last do
        local name=clearText(A.call(get,index,j))
        if name and name~="" then
            read=read+1
            R.candidate(name,now)
        elseif noCount and name==nil then break end
    end
    R.offset=last<count and last+1 or 1
    if read>0 then
        R.readAt=now
        if R.offset>1 then R.nextScan=now+1 end
        return true
    end
    -- Some clients populate the cache only after a roster request. Restore
    -- the original selection unless the player has selected something else.
    if not R.restore and now>=(R.selectAt or 0) and not R.locked() and
        not (ChannelFrame and A.call(ChannelFrame.IsShown,ChannelFrame)) then
        local old=plain(A.call(GetSelectedDisplayChannel))
        if A.int(old,0,512) and old~=index and type(SetSelectedDisplayChannel)=="function" then
            R.selectAt=now+45
            if pcall(SetSelectedDisplayChannel,index) then
                R.restore={from=old,to=index,at=now+2,id=id}
                R.nextScan=now+1
            end
        end
    end
end
local function restore()
    local t=R.restore
    if not t then return end
    R.restore=nil
    if plain(A.call(GetSelectedDisplayChannel))==t.to and info(t.to,t.id) then
        A.call(SetSelectedDisplayChannel,t.from)
    end
end
function R.leave()
    restore()
    if R.owned and joined() then A.call(LeaveChannelByName,R.channel) end
    R.owned=nil R.joining=nil R.untilList=nil R.readAt=nil R.offset=nil R.rosterSize=nil
    R.nextJoin=0 R.nextScan=0 R.listAt=nil
    setState("Off")
end
function R.scan(now)
    if R.restore and now>=R.restore.at then restore() end
    if now<R.nextScan or not R.enabled() then return end
    R.nextScan=now+14
    if not GetChannelName then setState("Directory unavailable") return end
    local id=joined()
    if id then
        if R.joining then R.owned=true R.joining=nil end
        if readMembers(now,id) or (R.readAt and now-R.readAt<65) then setState("Directory active")
        else setState("Use Refresh market") end
    else
        R.readAt=nil
        if now>=R.nextJoin and not R.locked() and type(JoinTemporaryChannel)=="function" then
            R.nextJoin=now+70
            R.joining=now
            local ok,res=pcall(JoinTemporaryChannel,R.channel)
            if not ok or plain(res)==false then R.joining=nil end
            R.nextScan=now+2
        end
        setState(R.joining and now-R.joining<10 and "Joining directory" or "Directory unavailable")
    end
end
-- Explicit refresh only. ListChannelByName can require a physical click.
-- The automatic poll above never sends a slash command or requests a chat list.
function R.clicked()
    if not R.enabled() or R.locked() then return end
    local now=A.now()
    R.nextScan=now
    if not joined() then
        if not R.joining or now-R.joining>12 then R.nextJoin=now end
        R.scan(now)
        return
    end
    if type(ListChannelByName)=="function" and (not R.listAt or now-R.listAt>=20) then
        R.listAt=now R.untilList=now+6
        local ok,v=pcall(ListChannelByName,R.channel)
        if not ok or plain(v)==false then R.untilList=nil end
    end
end
local function ourList(label,num,base)
    if not R.untilList or A.now()>R.untilList or not R.enabled() then return false end
    local id=joined()
    if not id or (plain(num) and num~=0 and tonumber(num)~=id) then return false end
    if clearText(base) and base~="" then return isOurs(base) end
    if clearText(label) and label~="" then return isOurs(label) end
    return plain(num)==id
end
local function onEvent(_,event,a,b,c,d,e,f,g,h,i)
    if not A.s or not R.enabled() then return end
    local now=A.now()
    if event=="CHAT_MSG_CHANNEL_LIST" then
        if not ourList(d,h,i) or not clearText(a) or #a>8192 then return end
        for member in a:gmatch("[^,]+") do
            local name=A.trim(member):gsub("^[@*]+","")
            R.candidate(name,now)
        end
        R.readAt=now setState("Directory active")
    elseif event=="CHANNEL_ROSTER_UPDATE" then
        local id=joined()
        if id and A.int(plain(a),1,512) and info(a,id) then R.nextScan=math.min(R.nextScan,now+1) end
    elseif event=="CHANNEL_JOINED" or event=="CHANNEL_LEFT" then
        if not isOurs(b) then return end
        if event=="CHANNEL_LEFT" then R.owned=nil R.joining=nil R.nextJoin=now+75 end
        R.nextScan=now+1
    elseif event=="PLAYER_ENTERING_WORLD" then
        R.nextScan=now+1
    end
end
for _,k in ipairs({"PLAYER_ENTERING_WORLD","CHANNEL_ROSTER_UPDATE","CHANNEL_JOINED","CHANNEL_LEFT","CHAT_MSG_CHANNEL_LIST"}) do
    pcall(events.RegisterEvent,events,k)
end
events:SetScript("OnEvent",function(...) pcall(onEvent,...) end)
local filter=ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter or ChatFrame_AddMessageEventFilter
if filter then
    pcall(filter,"CHAT_MSG_CHANNEL_LIST",function(_,_,_,_,_,label,_,_,_,number,base)
        return ourList(label,number,base)
    end)
end
