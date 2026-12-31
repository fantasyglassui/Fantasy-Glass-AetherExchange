local name, A = ...
A.art = "Interface\\AddOns\\"..name.."\\Art\\Exchange.tga"
function A.fill(frame,color,layer)
    local t=frame:CreateTexture(nil,layer or "BACKGROUND")
    t:SetAllPoints(frame)
    A.paint(t,"SetColorTexture",color,color=="base" and .67 or 1)
    return t
end
function A.box(parent,x,y,w,h,color)
    local f=CreateFrame("Frame",nil,parent)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    if color then A.fill(f,color) end
    return f
end
function A.label(f,x,y,w,h,text,color,font)
    local s=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    s:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    s:SetSize(w,h)
    s:SetJustifyH("LEFT")
    s:SetJustifyV("MIDDLE")
    A.font(s,font or "GameFontHighlight")
    A.ink(s,color)
    s:SetText(text or "")
    return s
end
function A.fit()
    if A.window then
        local w,h=UIParent:GetWidth(),UIParent:GetHeight()
        local z=(A.db and A.db.zoom or 100)/100
        if A.db and A.db.prefs7 and A.db.prefs7.large then z=z*1.16 end
        local scale=math.max(.25,math.min(z,(w-12)/780,(h-12)/564))
        A.window:SetScale(scale)
        A.narrow6=scale<.88
    end
end
local function create()
    local f=A.panel("AetherExchangeWindow",780,564)
    A.window=f
    f:SetPoint("CENTER")
    f:SetMovable(true)
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() A.seven.position(self) end)
    local body=A.box(f,1,1,778,562)
    A.body=body
    local icon=body:CreateTexture(nil,"ARTWORK")
    icon:SetPoint("TOPLEFT",body,"TOPLEFT",16,-10)
    icon:SetSize(38,38)
    icon:SetTexture(A.art)
    A.label(body,65,7,268,36,"AetherExchange","gold","GameFontNormalHuge")
    A.attachWindow(body)
    A.buildGuideButton(body)
    A.button(body,731,12,29,27,"X",function() f:Hide() end)
    A.box(body,16,517,746,1,"border")
    A.status=A.label(body,18,521,721,36,"Your local offers only. Check both sides before you accept.","dim")
    if UISpecialFrames then table.insert(UISpecialFrames,"AetherExchangeWindow") end
    A.fit()
    if A.build then A.build(body) end
    A.seven.restore(f)
end
function A.open()
    if not A.window then create() end
    if A.beforeOpen and not A.beforeOpen() then return end
    if A.mini6 then A.mini6=false A.small6:Hide() end
    if A.discover then A.discover() end
    A.s.unread=0 A.updateBadge()
    A.window:Show()
    if A.refresh then A.refresh() end
end
function A.toggle()
    if A.window and A.window:IsShown() then A.window:Hide() else
        local R=A.net.realm
        if R.enabled() and R.state=="Use Refresh market" then R.clicked() end
        A.open()
    end
end
