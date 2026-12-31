local _,A=...
local V=A.V
local events=CreateFrame("Frame")
local session={page=1}
A.trade=session
-- Only enter client/build/locale combinations here after the two-player
-- X09 pilot. On all others the panel remains an explicit manual checklist.
A.checkedProfiles={}
local function certified()
    local version,build,_,toc=GetBuildInfo()
    local key=table.concat({version,build,toc,GetLocale()},"/")
    return A.eventsOK and A.checkedProfiles[key]==true
end
function A.reviewMode()
    return certified() and "Live comparison" or "Manual checklist"
end
local function makePanel()
    local f=A.panel("AetherExchangeChecklist",354,436,true)
    local base=A.box(f,1,1,352,434)
    f.head=A.label(base,13,7,327,26,"","gold","GameFontNormalLarge")
    f.partner=A.label(base,13,36,326,39,"","text")
    f.state=A.label(base,13,79,326,44,"","alert")
    A.box(base,12,128,328,1,"border")
    f.rows={}
    for i=1,6 do
        local y=134+(i-1)*40
        local bg=A.box(base,8,y,336,38,i%2==0 and "base" or "deep")
        f.rows[i]=A.label(bg,6,0,324,38,"","text")
    end
    f.count=A.label(base,60,378,229,26,"","aqua","GameFontNormalSmall")
    f.count:SetJustifyH("CENTER")
    A.button(base,11,378,40,25,"<",function() session.page=math.max(1,session.page-1) A.redrawTrade() end)
    A.button(base,301,378,40,25,">",function() session.page=session.page+1 A.redrawTrade() end)
    A.label(base,12,407,330,23,"Check both sides yourself before accepting.","gold","GameFontNormalSmall")
    session.panel=f
    return f
end
local function place(f)
    local native=TradeFrame
    if not native or not native:IsShown() then return false end
    local left,right=native:GetLeft(),native:GetRight()
    if not left or not right then return false end
    local ratio=native:GetEffectiveScale()/UIParent:GetEffectiveScale()
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    local l,r=left*ratio-10,w-right*ratio-10
    local scale=math.min(1,math.max(l,r)/354,(h-12)/436)
    if scale<=0 then return false end
    local x=r>=l and (right*ratio+6) or (left*ratio-6-354*scale)
    local y=math.max(5,math.min(h-436*scale-5,(native:GetTop() or h)*ratio-436*scale))
    if scale<.72 and native.GetBottom and native:GetBottom() and native:GetTop() then
        local below,above=native:GetBottom()*ratio-10,h-native:GetTop()*ratio-10
        local vertical=math.min(1,math.max(above,below)/436,(w-12)/354)
        if vertical>scale then
            scale=vertical x=(w-354*scale)/2
            y=above>below and (native:GetTop()*ratio+6) or (below+4-436*scale)
        end
    end
    if scale<.48 then return false end
    if f.x~=x or f.y~=y or f.scale~=scale then
        f:ClearAllPoints() f:SetScale(scale)
        f:SetPoint("BOTTOMLEFT",UIParent,"BOTTOMLEFT",x/scale,y/scale)
        f.x=x f.y=y f.scale=scale
    end
    return true
end
local function clear(reason)
    A.resetResult(session,reason)
    local f=session.panel
    if f then
        f.state:SetText(reason or "")
        A.ink(f.state,"gold")
        f.partner:SetText("") f.count:SetText("")
        for _,row in ipairs(f.rows) do row:SetText("") end
    end
end
function A.invalidate(reason)
    if not session.open then return end
    clear(reason)
    session.invalid=true
    if session.panel then session.panel:Hide() end
end
local function linesFor(lines,label,rows,money,side)
    local function add(str,color) lines[#lines+1]={str,color} end
    add(label.."   /   Agreed "..A.amount(money).."   /   Now "..A.amount(side and side.money),"gold")
    if #rows==0 then add("Agreed    No items","dim") end
    for _,r in ipairs(rows) do add("Agreed    "..A.showItem(r).."   #"..r.key,"aqua") end
    local count=0
    for i=1,A.slots do
        local row=side and side.slots[i]
        if row~=false then
            count=count+1
            if row and row.key then add("Slot "..i.."    "..A.showItem(row).."   #"..row.key,"text")
            else add("Slot "..i.."    Check item and count manually","alert") end
        end
    end
    if count==0 then add("Now    No items offered","dim") end
end
function A.redrawTrade()
    local pin=session.pin
    local r=session.result
    if not session.open or not pin or not r then return end
    local f=session.panel or makePanel()
    if not place(f) then f:Hide() return end
    local manual=pin.manual or session.invalid or not certified() or r.state=="Cannot verify"
    local s=r.snapshot
    f.head:SetText(manual and "Manual checklist" or "Review exchange")
    f.partner:SetText("Agreed   "..pin.partner.."   /   r"..pin.terms.rev.."\nNow   "..(s.partner or "Check name and realm"))
    local lines={}
    if #r.differences>0 then pin.warning6=true end
    local label=r.state
    if label=="Mismatch" then label="Mismatch. Do not accept. "..r.differences[1]
    elseif manual then label=session.invalid and "Terms changed. Reconfirm before trading." or "Cannot verify. Check every line manually." end
    if pin.warning6 and not session.invalid and #r.differences==0 then label="Trade changed. Check both sides again manually." end
    f.state:SetText(label)
    A.ink(f.state,pin.warning6 and "alert" or manual and "gold" or "aqua")
    local t=pin.terms
    local seller,buyer={t.out},t.mats
    linesFor(lines,"You give",pin.selling and seller or buyer,pin.selling and 0 or t.fee,s.give)
    linesFor(lines,"You receive",pin.selling and buyer or seller,pin.selling and t.fee or 0,s.get)
    for _,str in ipairs(r.differences) do lines[#lines+1]={str,"alert"} end
    for _,str in ipairs(r.unknown) do lines[#lines+1]={str,"gold"} end
    local pages=math.ceil(#lines/6)
    session.page=math.min(session.page,pages)
    for i,row in ipairs(f.rows) do
        local line=lines[(session.page-1)*6+i]
        row:SetText(line and line[1] or "")
        A.ink(row,line and line[2] or "text")
    end
    f.count:SetText((pin.selling and "Seller" or "Buyer").."   /   "..session.page.." of "..pages)
    f:Show()
end
local function check()
    if not session.open or not session.pin then return end
    local ok=pcall(function()
        local t=session.pin.terms
        if t.expires and A.now()>=(t.untilTime or t.expires) then
            A.tick(A.now())
            session.invalid=true
        end
        A.evaluate(session,function()
            local s=A.snapshot()
            s.events=s.events and certified() and not session.invalid
            return s
        end)
        A.redrawTrade()
    end)
    if not ok then
        clear("Cannot verify. Inspect the trade manually.")
        if session.panel then session.panel:Hide() end
    end
end
local function begin()
    clear("Reading current trade.")
    session.open=true if A.small6 then A.small6:Hide() end if A.orderTracker then A.orderTracker:Hide() end if A.shopping then A.shopping:Hide() end session.invalid=false session.page=1
    session.wasShown=TradeFrame and TradeFrame:IsShown()
    session.closedWhileShown=false
    session.pin=A.s.pin
    if A.window then A.window:Hide() end
    if session.pin then check() end
end
local function finish()
    if not session.open then return end
    session.open=false
    session.closedWhileShown=TradeFrame and TradeFrame:IsShown()
    clear("Trade closed.")
    if session.panel then session.panel:Hide() end
    if session.pin then
        A.closeReview(session.pin)
        V.page="Requests" V.data={} V.offset=1
        A.s.notice="Trade closed. Mark the outcome yourself or leave it unresolved."
    end
    session.pin=nil
    if A.floating then A.updateFloat() end
end
function A.beforeOpen()
    if session.open or (TradeFrame and TradeFrame:IsShown()) then
        if session.open then check() end
        return false
    end
    return true
end
local elapsed,second=0,0
local function updateStock(bag)
    if not A.s then return end
    local changed=A.tick(A.now(),bag and A.bags(session.open) or nil,bag)
    if A.window and A.window:IsShown() then
        if changed or (bag and (V.page=="Details" or V.page=="Stock" or V.page=="Restock" or V.page=="Materials" or (V.page=="Requests" and A.s.pin))) then A.refresh() end
        V.updateTime()
    end
end
events:SetScript("OnUpdate",function(_,dt)
    if not A.s then return end
    second=second+dt
    if second>=1 then
        second=0
        updateStock(false)
    end
    if not session.open then
        -- Protect the native window even if a client omits TRADE_SHOW.
        if not TradeFrame or not TradeFrame:IsShown() then session.closedWhileShown=false
        elseif not session.closedWhileShown and (A.s.pin or (A.window and A.window:IsShown())) then
            A.eventsOK=false
            begin()
        end
        return
    end
    elapsed=elapsed+dt
    if elapsed>=.15 then
        elapsed=0
        if TradeFrame and not TradeFrame:IsShown() then
            if session.wasShown then finish() end
        else
            if TradeFrame then session.wasShown=true end
            check()
        end
    end
end)
events:SetScript("OnEvent",function(_,event)
    if not A.s then return end
    if event=="TRADE_SHOW" then
        if session.open then finish() end
        begin()
    elseif event=="TRADE_CLOSED" or event=="TRADE_REQUEST_CANCEL" or event=="PLAYER_LEAVING_WORLD" then
        finish()
    elseif event=="BAG_UPDATE_DELAYED" then
        updateStock(true)
    elseif session.open then
        -- Clear visibly in the event callback. Read after the client updates.
        clear("Trade changed. Rechecking both sides.")
        elapsed=.15
    end
end)
A.eventsOK=true
for _,event in ipairs({"TRADE_SHOW","TRADE_CLOSED","TRADE_REQUEST_CANCEL","TRADE_PLAYER_ITEM_CHANGED",
    "TRADE_TARGET_ITEM_CHANGED","TRADE_MONEY_CHANGED","TRADE_ACCEPT_UPDATE","PLAYER_LEAVING_WORLD","BAG_UPDATE_DELAYED"}) do
    local ok,result=pcall(events.RegisterEvent,events,event)
    if not ok or result==false then A.eventsOK=false end
end
