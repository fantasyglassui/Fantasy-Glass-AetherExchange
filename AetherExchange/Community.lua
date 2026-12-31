local _,A=...
local V,P,N=A.V,A.plus,A.net
local pages=V.pages
local function record(who) return A.db.records[who:lower()] or {completed=0,both=0,expired=0,cancelled=0,unresolved=0} end
local function person(who)
    local name=A.partner(who or "")
    if not name or name:lower()==(A.me() or ""):lower() then V.say("Choose another character. Include the realm if needed.") return end
    V.sub("Person",{who=name})
end
pages.Community=function(d)
    V.header("People & trust","Private to this character. A trusted player is a personal choice.")
    V.input(0,60,271,d.who,function(v) d.who=v end,function() person(d.who) end,96)
    V.btn(279,60,107,"Look up",function() person(d.who) end)
    local names={}
    for i,k in ipairs({"records","trust","blocked"}) do
        V.btn(397+(i-1)*118,60,113,({"History","Trusted","Blocked"})[i],function()
            d.view=k V.offset=1 A.refresh()
        end,(d.view or "records")==k)
        if not d.view or d.view==k then
            for name,r in pairs(A.db[k]) do names[name]=type(r)=="table" and r.name or r end
        end
    end
    local keys=A.keys(names)
    if #keys==0 then P.empty("No matching players","Look up a character by name or open a seller profile. Trading history records local outcomes, releases and timeouts.") end
    local first,last=V.pager(608,369,#keys,5)
    for i=first,last do
        local name=names[keys[i]]
        local stats=record(name)
        local y=103+(i-first)*51
        V.bar(0,y,746,48,"base")
        V.text(10,y,268,46,name,"aqua")
        V.small(288,y+4,291,stats.both.." both confirmed    /    "..stats.completed.." completed","text")
        V.small(288,y+25,291,P.isBlocked(name) and "Blocked" or A.db.trust[keys[i]] and "Trusted" or "Personal records")
        V.btn(594,y+9,143,"Manage",function() person(name) end)
    end
    P.footer() P.link(146,369,155,"Trade history","ProofLog")
    V.btn(314,369,266,A.db.noProof and "Enable confirmations" or "Disable confirmations",function()
        A.db.noProof=not A.db.noProof A.s.confirmations={} A.refresh()
    end)
    V.say("With history on, recording a live completion can send your partner a confirmation of the agreed terms.","dim")
end
function P.card(x,y,w,label,value,key)
    V.inset(x,y,w,81,key or "aqua")
    V.center(x+5,y+8,w-10,22,label,"dim","GameFontNormalSmall")
    V.center(x+5,y+33,w-10,34,tostring(value),key or "aqua","GameFontNormalLarge")
end
pages.Person=function(d)
    local name=d.who
    local k=name:lower()
    local r=record(name)
    V.header(name,"Your own history. Both confirmed means two matching completion reports from the trade partners.")
    P.card(0,72,240,"BOTH CONFIRMED",r.both,"gold")
    P.card(253,72,240,"COMPLETED LOCALLY",r.completed)
    P.card(506,72,240,"UNRESOLVED",r.unresolved)
    P.card(0,165,240,"CANCELLED / RELEASED",r.cancelled)
    P.card(253,165,240,"TIMEOUTS",r.expired)
    P.card(506,165,240,"YOUR CHOICE",P.isBlocked(name) and "Blocked" or A.db.trust[k] and "Trusted" or "Unrated","gold")
    V.text(0,258,743,62,A.db.notes[k] or "No private note. Blocking hides this player's market traffic and prevents direct messages from the add-on. Public posts remain broadcast to their audience.","dim")
    V.returnButton(d)
    V.btn(115,369,148,"Private note",function() V.noteFor(name) end)
    if not P.isBlocked(name) then
        V.btn(273,369,160,A.db.trust[k] and "Remove trust" or "Trust seller",function() P.trust(name) A.refresh() end)
    end
    V.btn(442,369,131,"Receipts",function() V.sub("ProofLog",{who=name}) end)
    V.btn(582,369,164,P.isBlocked(name) and "Unblock" or d.confirm and "Confirm block" or "Block player",function()
        if not P.isBlocked(name) and not d.confirm then d.confirm=true A.refresh() return end
        local ok,why=P.block(name) d.confirm=nil A.refresh()
        if not ok then V.say(why) end
    end)
end
pages.ProofLog=function(d)
    local list={}
    local totals={cancelled=0,expired=0,both=0}
    for _,r in pairs(A.db.records) do
        if not d.who or d.who:lower()==r.name:lower() then for k,n in pairs(totals) do totals[k]=n+r[k] end end
    end
    for _,r in ipairs(A.db.receipts) do
        if not d.who or r.partner and d.who:lower()==r.partner:lower() then list[#list+1]=r end
    end
    V.header(d.who or "Trade history",totals.both.." both confirmed    /    "..totals.cancelled.." cancelled or released    /    "..totals.expired.." timed out")
    if #list==0 then P.empty("No completed trades here","Completed trades appear when you record the result with history enabled. Both players need compatible versions and confirmations enabled.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=P.row(i,first,r.out,(r.partner or "Unknown").."   /   "..A.amount(r.fee))
        V.text(351,y,210,53,r.both and "Both confirmed" or "Self-reported",r.both and "aqua" or "dim")
        V.btn(572,y+11,166,"Receipt",function() V.sub("Receipt",{r=r}) end)
    end
    if d.prior then V.returnButton(d) else P.footer() end
    P.link(150,369,159,"People & trust","Community")
    V.say("A partner confirmation verifies agreement between players. Server completion is never inferred.","dim")
end
local triggers={{"Live matches","matches"},{"Both confirmed","proof"},{"Price alerts","price"},{"Buyer requests","request"},{"Reservations","hold"},{"Supply plans","supply"}}
pages.Sounds=function()
    V.header("Notification sounds","Select a game sound to preview it. Alerts respect the game sound settings, combat and trade windows.")
    for i,name in ipairs({"Silent","Click","Menu","Journal"}) do
        local n=i-1
        V.btn((i-1)*188,68,180,name,function() A.db.sound=n P.play(n) A.refresh() end,n==(A.db.sound or 0))
    end
    V.small(0,124,729,"NOTIFICATIONS     /     AUDIO AND POPUPS SHARE THESE SWITCHES","gold")
    for i,v in ipairs(triggers) do
        local x,y=(i-1)%2*378,156+math.floor((i-1)/2)*60
        V.bar(x,y,368,51,"base")
        V.text(x+10,y,244,50,v[1])
        local on=A.db.alerts[v[2]]~=false
        V.btn(x+250,y+10,107,on and "On" or "Off",function() A.db.alerts[v[2]]=not on A.refresh() end,on)
    end
    P.footer() P.link(149,369,189,"More notifications","Alerts")
    V.btn(350,369,213,A.db.sound==4 and "Custom file enabled" or "Custom file",function()
        V.sub("CustomSound",{file=A.db.audioFile or ""})
    end,A.db.sound==4)
end
pages.CustomSound=function(d)
    V.header("Custom notification sound","Choose an existing .ogg or .mp3 effect in an add-on folder.")
    V.small(0,90,730,"FILE UNDER INTERFACE / ADDONS","gold")
    V.input(0,120,746,d.file,function(v) d.file=v end,nil,170)
    V.text(0,175,710,85,"Enter a relative path such as MySounds/Chime.ogg. Restart the game if you just added the file. Use the preview to check volume and compatibility.","dim")
    local function test(save)
        local file=P.audioPath(d.file)
        if not file then V.say("Enter an add-on folder and audio filename.") return end
        local played=A.call(PlaySoundFile,file,"SFX")
        if not played then V.say("Playback failed. Check the file path and game sound settings.") return end
        if save then A.db.audioFile=d.file A.db.sound=4 V.go("Sounds") end
    end
    V.returnButton(d)
    V.btn(348,369,140,"Preview",function() test(false) end)
    V.btn(500,369,246,"Use custom sound",function() test(true) end,true)
end
local function tracker()
    local f=A.panel("AetherExchangeTracker",310,230,true)
    f:SetPoint("CENTER",UIParent,"CENTER",296,75)
    f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true) f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f.items={} f.start=1
    A.label(f,13,8,238,28,"Order tracker","gold","GameFontNormalLarge")
    A.button(f,271,9,25,25,"X",function() A.tracking=false f:Hide() A.refresh() end)
    for i=1,5 do f.items[i]=A.label(f,13,39+(i-1)*29,284,28,"","text","GameFontNormalSmall") end
    A.button(f,12,189,136,29,"Open orders",function()
        if not A.trade.open then A.open() V.go("Tracker") end
    end)
    f.count=A.label(f,154,189,65,28,"","aqua","GameFontNormalSmall")
    A.button(f,222,189,32,29,"<",function() f.start=f.start-1 P.updateTracker() end)
    A.button(f,262,189,32,29,">",function() f.start=f.start+1 P.updateTracker() end)
    return f
end
function P.tracked()
    local s=A.s
    local list={}
    local function add(text,t,page)
        local left=t and math.max(0,t-A.now())
        list[#list+1]={text=(left and string.format("%d:%02d   ",math.floor(left/60),left%60) or "")..text,page=page}
    end
    if s.pending then add("Record trade result",nil,"Requests") end
    if s.pin then add("Hold   "..A.title(s.pin.terms.out),s.pin.terms.untilTime,"Requests") end
    if N.pending then add("Waiting   "..A.title(N.pending.o.out),N.pending.start+180,"Requests") end
    if N.incoming()>0 then add(N.incoming().." buyer requests",nil,"Requests") end
    for _,k in ipairs(A.keys(s.contracts)) do local q=s.contracts[k] add(q.stage.."   "..A.showItem(q.o.out),q.untilTime,"Queue") end
    for _,k in ipairs(A.keys(s.posts)) do local o=s.posts[k] add("Buy   "..A.showItem(o.out),o.expires,"Board") end
    for _,o in ipairs(s.localOffers) do if o.status=="Available" then add("Sell   "..A.showItem(o.out),o.expires,"My stock") end end
    return list
end
function P.updateTracker()
    if not A.tracking then if A.orderTracker then A.orderTracker:Hide() end return end
    if not A.orderTracker then A.orderTracker=tracker() end
    local f=A.orderTracker
    if A.trade.open or (TradeFrame and TradeFrame:IsShown()) or A.call(InCombatLockdown) then f:Hide() return end
    local rows=P.tracked()
    local n=math.max(1,math.ceil(#rows/5))
    f.start=math.max(1,math.min(f.start,n))
    for i,t in ipairs(f.items) do
        local r=rows[i+(f.start-1)*5]
        t:SetText(r and r.text or i==1 and "No active orders" or "")
    end
    f.count:SetText(f.start.." / "..n)
    f:Show()
end
pages.Tracker=function()
    V.header("Order tracker","Keep a movable countdown visible while the exchange is closed.")
    V.btn(547,0,199,A.tracking and "Hide tracker" or "Float tracker",function()
        A.tracking=not A.tracking P.updateTracker() A.refresh()
    end,true)
    local list=P.tracked()
    if #list==0 then P.empty("Nothing to track yet","Orders, incoming requests, active quotes, reservations and listed stock appear here automatically.") end
    local first,last=V.pager(608,369,#list,6)
    for i=first,last do
        local r=list[i]
        local y=63+(i-first)*49
        V.bar(0,y,746,46,"base")
        V.text(13,y,526,45,r.text,"aqua")
        V.btn(556,y+8,177,"Open",function() V.go(r.page,r.page=="Board" and {mine=true,tab="Requests"} or nil) end)
    end
    P.footer() P.link(151,369,158,"Quotes & queue","Queue")
end
