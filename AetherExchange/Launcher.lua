local name,A=...
local events=CreateFrame("Frame")
local default=318
local function rim(b) return Minimap and b:GetParent()==Minimap end
local function combat() return InCombatLockdown and InCombatLockdown() end
local function position(b)
    if not rim(b) then return end
    local angle=math.rad(A.db.angle)
    local x,y=math.cos(angle),math.sin(angle)
    local dx,dy=math.abs(x)/(Minimap:GetWidth()/2+4),math.abs(y)/(Minimap:GetHeight()/2+4)
    local shape=GetMinimapShape and GetMinimapShape()
    local k=shape=="SQUARE" and math.max(dx,dy) or shape=="DIAMOND" and dx+dy or math.sqrt(dx*dx+dy*dy)
    b:ClearAllPoints()
    b:SetPoint("CENTER",Minimap,"CENTER",x/k,y/k)
end
local function tipOff(b)
    if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
end
local function stop(b)
    b:SetScript("OnUpdate",nil)
    tipOff(b)
end
local function drag(b)
    if not rim(b) or combat() then stop(b) return end
    local x,y=Minimap:GetCenter()
    if not x or not y then return end
    local s=Minimap:GetEffectiveScale()
    local a,c=GetCursorPosition()
    a,c=a/s-x,c/s-y
    if a*a+c*c>=1 then
        A.db.angle=math.deg((math.atan2 or math.atan)(c,a))%360
        position(b)
    end
end
local function create()
    local b=CreateFrame("Button","AetherExchangeMinimapButton",Minimap)
    b:SetSize(32,32)
    b:SetFrameStrata("MEDIUM")
    b:SetFrameLevel(Minimap:GetFrameLevel()+8)
    b:RegisterForClicks("LeftButtonUp")
    b:RegisterForDrag("LeftButton")
    for _,layer in ipairs({"ARTWORK","HIGHLIGHT"}) do
        local t=b:CreateTexture(nil,layer)
        t:SetAllPoints(b)
        t:SetTexture(A.art)
        if layer=="HIGHLIGHT" then t:SetBlendMode("ADD") t:SetAlpha(.18) end
    end
    b:SetScript("OnEnter",function(self)
        if not GameTooltip then return end
        GameTooltip:SetOwner(self,"ANCHOR_LEFT")
        GameTooltip:SetText("AetherExchange",1,.84,.54)
        GameTooltip:AddLine(A.window and A.window:IsShown() and "Click to close" or "Click to open   /aex",.5,.95,.88)
        if rim(self) then GameTooltip:AddLine("Drag along the minimap rim.",.75,.84,.9) end
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",tipOff)
    b:SetScript("OnHide",stop)
    b:SetScript("OnMouseDown",function(self) self.aexMoved=false end)
    b:SetScript("OnDragStart",function(self)
        if not rim(self) or combat() then return end
        self.aexMoved=true
        tipOff(self)
        self:SetScript("OnUpdate",drag)
    end)
    b:SetScript("OnDragStop",stop)
    b:SetScript("OnClick",function(self,which)
        if which=="LeftButton" and not self.aexMoved then tipOff(self) A.toggle() end
    end)
    return b
end
-- Styling is optional. Never let a missing or disabled host break the launcher.
local function style(b)
    local g=_G.FantasyGlassUI
    if b.aexStyled or type(g)~="table" or g.safeMode or not g.theme or
        (g.root and g.root.safeMode) or type(g.MinimapButtonLook)~="function" then return end
    b.aexStyled=true
    pcall(g.MinimapButtonLook,g,b)
end
function A.syncLauncher()
    if not A.db or not Minimap then return end
    if combat() then events:RegisterEvent("PLAYER_REGEN_ENABLED") return end
    events:UnregisterEvent("PLAYER_REGEN_ENABLED")
    if not A.launcher then A.launcher=create() end
    local b=A.launcher
    if rim(b) then
        position(b)
        b.aexHidden=A.db.hideRim
        if b.aexHidden then b:Hide() else b:Show() end
    elseif b.aexHidden and not A.db.hideRim then
        -- Undo only our own pre-collection hide on explicit reset.
        b.aexHidden=nil
        b:Show()
    end
    style(b)
end
function A.command(arg)
    local cmd=(arg or ""):lower():match("^%s*(.-)%s*$")
    local topic=cmd:match("^report%s+(%a+)$")
    if cmd=="bag" and A.seven then A.seven.bag() return end
    local page=({desk="Desk7",orders="Standing7",supply="Needs7",raid="Raid7",talks="Talks7",checkout="Checkout7",goals="Goals7",products="Products7",picks="Picks7",traffic="Network7",offline="Offline6",shop="MyShop6",shops="Stores6",auction="Rounds6",deals="Deals6",economy="Economy6",guide="Setup6",hub="Hub6",cart="Cart",tools="More",projects="Projects",people="Community",business="Business",track="Tracker",match="Matches5"})[cmd]
    if cmd=="mini" then A.six.toggleMini() return end
    if page then
        if A.trade.open or (TradeFrame and TradeFrame:IsShown()) then return end
        A.open() A.V.go(page)
    elseif cmd=="report" or topic then
        if A.trade.open or (TradeFrame and TradeFrame:IsShown()) then return end
        if not A.window or not A.window:IsShown() then A.open() end
        if A.window and A.window:IsShown() then A.V.discord(topic) end
    elseif cmd=="reset" then
        if A.db.prefs7 then A.db.prefs7.pos=nil end
        A.db.angle=default
        A.db.hideRim=false
        A.syncLauncher()
        if A.window then A.window:ClearAllPoints() A.window:SetPoint("CENTER") end
        if A.refresh then A.refresh() end
    else A.open() end
end
events:SetScript("OnEvent",function(_,event,which)
    if event=="ADDON_LOADED" then
        if which~=name then return end
        AetherExchangeDB=type(AetherExchangeDB)=="table" and AetherExchangeDB or {}
        local d=AetherExchangeDB
        A.db=d
        d.version=1
        if type(d.angle)~="number" then d.angle=default end
        SLASH_AETHEREXCHANGE1="/aex"
        SlashCmdList.AETHEREXCHANGE=A.command
        if A.init then A.init(d) end
    end
    A.syncLauncher()
    if A.seven and A.db then A.seven.hook() end
    A.fit()
end)
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","UI_SCALE_CHANGED","DISPLAY_SIZE_CHANGED"}) do
    events:RegisterEvent(event)
end
