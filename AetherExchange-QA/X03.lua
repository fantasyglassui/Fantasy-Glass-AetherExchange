-- Run from AetherExchange-QA. Optional argument is the installed collector Lua file.
local collector=...
dofile("Frames.lua")
local path="../AetherExchange/"
function GetServerTime() return 1900000000 end
local function start(late)
    resetFrames(late)
    return loadAddon(path)
end
local function toggle(a,b)
    b:click()
    assert(a.window and a.window:IsShown())
    local window=a.window
    b:click()
    assert(not window:IsShown() and window==a.window)
    assert(SLASH_AETHEREXCHANGE1=="/aex")
    SlashCmdList.AETHEREXCHANGE("")
    assert(window:IsShown())
    window:Hide()
end
local A=start(false)
local b=AetherExchangeMinimapButton
assert(b==A.launcher and b:GetParent()==Minimap and b:GetWidth()==32 and b:GetHeight()==32 and b:IsShown())
assert(b.textures[1].texture=="Interface\\AddOns\\AetherExchange\\Art\\Exchange.tga" and b.textures[1].all==b)
assert(b.textures[2].layer=="HIGHLIGHT")
assert(#{Minimap:GetChildren()}==1 and b.drag=="LeftButton")
emit("PLAYER_LOGIN")
toggle(A,b)
b:run("OnEnter")
assert(GameTooltip.text=="AetherExchange" and GameTooltip.lines[2]:find("Drag"))
b:run("OnMouseDown") b:run("OnDragStart") b:run("OnUpdate") b:run("OnDragStop") b:run("OnClick","LeftButton")
assert(not A.window:IsShown() and A.db.angle==90)
local y=b.point[5]
A=start(false)
b=A.launcher
assert(y==74 and b.point[5]==y)
A.db.hideRim=true A.syncLauncher()
assert(not b:IsShown())
A.command("") assert(A.window:IsShown()) A.window:Hide()
A.command("reset")
assert(b:IsShown() and A.db.angle==318)
print("PASS  Rim without host: one visible 32x32 button before login, full art, tooltip, drag, reload, slash recovery and reset")
A=start(true)
assert(not A.launcher)
local styles=0
FantasyGlassUI={safeMode=true,theme={},MinimapButtonLook=function() styles=styles+1 error("incompatible") end}
makeMap()
emit("PLAYER_LOGIN")
b=A.launcher
assert(b and styles==0)
FantasyGlassUI.safeMode=false
emit("PLAYER_ENTERING_WORLD") emit("UI_SCALE_CHANGED")
assert(styles==1 and b:GetParent()==Minimap)
toggle(A,b)
print("PASS  Collector off: late Minimap, safe mode, failing style once and click fallback")
if not collector or collector=="" then
    print("SKIP  Actual collector requires path to FantasyGlassUI/MinimapButtons.lua")
    return
end
for _,late in ipairs({false,true}) do
    A=start(false)
    b=A.launcher
    if late then A.db.hideRim=true A.syncLauncher() assert(not b:IsShown()) end
    local g={theme={},timers={},GameInsert=function(t,_,v) table.insert(t,v) end,
        Is=function(a,c) return a==c end,Yes=function(v) return v end,SafeName=function(f) return f:GetName() end}
    FantasyGlassUI=g
    function g:NewModule(k,fn) assert(k=="buttonBag") self.activate=fn end
    function g:Every(_,k,fn) self.timers[k]=fn end
    function g:CreateButton(p,_,_,_,fn)
        self.toggle=CreateFrame("Button",nil,p)
        self.toggle.text=self.toggle:CreateFontString()
        self.toggle:SetScript("OnClick",fn)
        return self.toggle
    end
    function g:Tr(s) return s end
    for _,k in ipairs({"Font","ButtonTip","Paint","Dress","RegisterMovable"}) do g[k]=function() end end
    assert(loadfile(collector))("FantasyGlassUI",g)
    if late then emit("PLAYER_LOGIN") end
    g.activate()
    if not late then emit("PLAYER_LOGIN") end
    local tray=FantasyGlassUIButtonBag
    assert(tray and b:GetParent()==tray and #{Minimap:GetChildren()}==0 and not b.drag)
    if late then
        assert(not b:IsShown())
        A.command("reset")
        g.timers["Minimap buttons"](2)
        assert(b:IsShown() and b:GetParent()==tray and b.point[2]==tray)
        print("PASS  Reset after a pre-collection hide restores the same tray button")
    end
    assert(g.toggle:IsShown()) g.toggle:click() assert(b:IsVisible())
    for i=1,25 do g.timers["Minimap buttons"](2) end
    assert(#g.buttonBagTest.order==1 and g.buttonBagTest.order[1]==b and #{tray:GetChildren()}==1)
    b:run("OnEnter") assert(#GameTooltip.lines==1 and not GameTooltip.lines[1]:find("Drag"))
    toggle(A,b)
    b:run("OnDragStart") assert(not b.scripts.OnUpdate)
    b:SetSize(24,24) b:SetFrameLevel(77) b:Hide()
    local anchor=b.point
    emit("UI_SCALE_CHANGED") emit("PLAYER_ENTERING_WORLD") A.command("reset")
    assert(b.point==anchor and b:GetWidth()==24 and b.level==77 and b:GetParent()==tray and not b:IsShown())
    print("PASS  Actual collector "..(late and "after login" or "before login")..": one tray icon, two clicks, no rim copy, no drag or layout/visibility changes")
end
