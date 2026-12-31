-- Minimal WoW frame harness for Lua 5.1. Only loaded by QA.
local F={}
F.__index=F
local all={}
function F:GetChildren()
    local list={}
    for _,f in ipairs(all) do if f.parent==self and not f.region then list[#list+1]=f end end
    return unpack(list)
end
function F:SetSize(w,h) self.w,self.h=w,h end
function F:GetWidth() return self.w end
function F:GetHeight() return self.h end
function F:SetFrameLevel(n) self.level=n end
function F:GetFrameLevel() return self.level or 1 end
function F:SetFrameStrata(n) self.strata=n end
function F:GetFrameStrata() return self.strata or "MEDIUM" end
function F:GetName() return self.name end
function F:GetParent() return self.parent end
function F:SetParent(p) self.parent=p end
function F:ClearAllPoints() self.point=nil end
function F:SetPoint(...) self.point={...} end
function F:GetCenter() return 100,100 end
function F:GetLeft() return 30 end
function F:GetRight() return 399 end
function F:GetTop() return 690 end
function F:GetEffectiveScale() return 1 end
function F:SetScript(k,fn) self.scripts[k]=fn end
function F:HookScript(k,fn) local old=self.scripts[k] self.scripts[k]=function(...) if old then old(...) end fn(...) end end
function F:run(k,...) if self.scripts[k] then return self.scripts[k](self,...) end end
function F:RegisterEvent(k) self.events[k]=true end
function F:UnregisterEvent(k) self.events[k]=nil end
function F:Show() if not self.show then self.show=true self:run("OnShow") end end
function F:Hide() if self.show then self.show=false self:run("OnHide") end end
function F:IsShown() return self.show end
function F:IsVisible() return self.show and (not self.parent or self.parent:IsVisible()) end
function F:RegisterForDrag(k) self.drag=k end
function F:click()
    self:run("OnMouseDown","LeftButton") self:run("OnMouseUp","LeftButton")
    self:run("OnClick","LeftButton") self:run("PostClick","LeftButton")
end
function F:SetAllPoints(t) self.all=t end
function F:SetTexture(path) self.texture=path end
function F:SetTexCoord(...) self.uv={...} end
function F:SetBackdropColor(...) self.backdrop={...} end
function F:SetBackdropBorderColor(...) self.border={...} end
function F:SetVertexColor(...) self.vertex={...} end
function F:SetText(text) self.text=text self:run("OnTextChanged",false) end
function F:GetText() return self.text or "" end
function F:SetOwner(b) self.owner=b self.lines={} end
function F:IsOwned(b) return b==self.owner end
function F:AddLine(line) table.insert(self.lines,line) end
function F:CreateTexture(_,layer)
    local t=CreateFrame("Texture",nil,self)
    t.region=true t.layer=layer
    self.textures=self.textures or {}
    table.insert(self.textures,t)
    return t
end
function F:CreateFontString() local t=CreateFrame("FontString",nil,self) t.region=true return t end
for method in ("SetColorTexture SetScale SetFixedFrameLevel SetFixedFrameStrata SetAlpha SetBackdrop SetBlendMode RegisterForClicks SetClampedToScreen SetMovable EnableMouse SetJustifyH SetJustifyV SetTextColor StartMoving StopMovingOrSizing SetFontObject SetAutoFocus SetMaxLetters SetTextInsets ClearFocus SetFocus HighlightText SetMultiLine SetCursorPosition EnableMouseWheel SetWordWrap SetNonSpaceWrap SetHeight SetWidth SetNumeric SetDrawLayer SetHyperlinksEnabled"):gmatch("%S+") do
    F[method]=function() end
end
function F:SetFocus() self.focused=true self:run("OnEditFocusGained") end
function F:ClearFocus() self.focused=nil self:run("OnEditFocusLost") end
function F:HighlightText() self.selected=true end
function CreateFrame(kind,name,parent)
    local f=setmetatable({kind=kind,name=name,parent=parent,show=true,events={},scripts={}},F)
    all[#all+1]=f
    if name then assert(not _G[name],"duplicate "..name) _G[name]=f end
    return f
end
function emit(event,...)
    for _,f in ipairs(all) do if f.events[event] then f:run("OnEvent",event,...) end end
end
function advance(dt)
    for _,f in ipairs(all) do if f:IsVisible() then f:run("OnUpdate",dt) end end
end
function button(label)
    for _,b in ipairs(all) do
        if b.kind=="Button" and b.label and b.label.text==label and b:IsVisible() then return b end
    end
    error("Button not visible: "..label)
end
function InCombatLockdown() return false end
function GetCursorPosition() return 100,180 end
function makeMap() CreateFrame("Frame","Minimap",UIParent):SetSize(140,140) end
function resetFrames(late)
    for _,f in ipairs(all) do if f.name then _G[f.name]=nil end end
    all={}
    FantasyGlassUI=nil
    UISpecialFrames={} SlashCmdList={}
    CreateFrame("Frame","UIParent"):SetSize(1320,800)
    CreateFrame("Frame","GameTooltip",UIParent)
    if not late then makeMap() end
end
function loadAddon(path,only)
    local A={}
    if only then
        for _,file in ipairs(only) do assert(loadfile(path..file..".lua"))("AetherExchange",A) end
    else
        for file in io.lines(path.."AetherExchange.toc") do
            file=file:gsub("%s+$","")
            if file:match("%.lua$") then assert(loadfile(path..file))("AetherExchange",A) end
        end
    end
    emit("ADDON_LOADED","AetherExchange")
    return A
end
return F
