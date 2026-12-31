-- Headless integration with local Fantasy Glass UI source. No saved settings
-- are read, loaded or written. The collector argument also locates Skin.lua.
local collector=...
local F=dofile("Frames.lua")
function GetServerTime() return 1900000000 end
function GetBuildInfo() return "1.60.1","71619","",16001 end
function GetLocale() return "enUS" end
function UnitFullName() return "Crafter","Test" end
function F:SetFont(face,sz) self.face=face self.size=sz return true end
function F:GetStringWidth() return #self:GetText()*6 end
function F:GetRegions() return unpack(self.textures or {}) end
function F:GetObjectType() return self.kind end
function F:SetShadowOffset() end
function F:SetShadowColor() end
function F:SetTextColor(...) self.rgba={...} end
function F:SetColorTexture(...) self.rgba={...} end
function F:SetWidth(w) self.w=w end
function F:SetHeight(h) self.h=h end
function F:SetBlendMode() end
function F:SetFormattedText(fmt,...) self:SetText(string.format(fmt,...)) end
function F:IsEnabled() return true end
function F:IsForbidden() return false end
function F:SetShown(v) if v then self:Show() else self:Hide() end end
function F:GetNumRegions() return #(self.textures or {}) end
function F:GetNumChildren() return #{self:GetChildren()} end
function F:GetNumPoints() return self.point and 1 or 0 end
function F:GetPoint() return unpack(self.point or {}) end
function F:IsTruncated() return false end
function hooksecurefunc(o,m,hook)
    local orig=o[m]
    o[m]=function(self,...) orig(self,...) hook(self,...) end
end
local function blank() end
local function start(host)
    FantasyGlassUI=host
    local a=loadAddon("../AetherExchange/")
    emit("PLAYER_LOGIN")
    a.launcher:click()
    assert(a.window:IsShown() and a.V.page=="Home")
    return a
end
resetFrames()
local broken={db={},theme={},colors={text={}},BACKDROP={},Paint=blank,Font=blank}
local function fail() error("Optional theme unavailable") end
broken.Dress=fail broken.CreateButton=fail broken.CreateEditBox=fail
local a=start(broken)
assert(not a.window.aexTheme and not a.V.guide.aexNative)
button("Private deal"):click() assert(not a.V.fields[1].aexNative)
resetFrames()
broken.safeMode=true
broken.Dress=function() error("safe mode must not enter host") end
a=start(broken)
assert(not a.window.aexTheme)
button("Sell an item"):click() assert(a.V.page=="Bags")
print("PASS  Standalone controls with disabled or incompatible host")
if not collector or collector=="" then print("SKIP  Supply installed collector path to exercise the local Fantasy Glass skin") return end
local dir=assert(collector:match("^(.*[/\\])"))
for _,style in ipairs({"FANTASY","GLASS","CELESTIAL"}) do
    resetFrames()
    local g={
        MEDIA="Interface\\AddOns\\FantasyGlassUI\\Media\\",FLAT="Interface\\Buttons\\WHITE8X8",
        BACKDROP={},template="BackdropTemplate",db={rounded=false},style=style,root={},
        colors={text={.94,.95,.99},dim={.71,.77,.89},plate={.19,.23,.3},field={.08,.09,.14},window={.07,.085,.11}},
        IsSecret=function() return false end,SafeName=F.GetName,SafeWidth=F.GetWidth,
        TrackFeatureHook=function(_,list,fn) list[#list+1]=fn end,
        Throttle=function() return blank end,Yes=function(v) return v==true end,Is=function(v,k) return v==k end,
        ScopedEvery=function() return blank,blank end,
        Guard=function(_,_,fn) return fn end,
        SafePoint=F.GetPoint,
        UISound=blank,IndexOption=blank,ThemeMix=function(c) return c end,
        ThemeLuminance=function() return .2 end,ThemeLooksContrast=function() return 5 end,
    }
    function g:T(role,alpha)
        local c=self.colors[role] or self.colors.text
        return c[1],c[2],c[3],alpha or 1
    end
    assert(loadfile(dir.."Skin.lua"))("FantasyGlassUI",g)
    assert(loadfile(dir.."ThemeCharacter.lua"))("FantasyGlassUI",g)
    local errors={}
    for _,k in ipairs({"Paint","Dress","TitlePlate","CreateButton","CreateEditBox","Font"}) do
        local original=g[k]
        g[k]=function(...)
            local ok,r=pcall(original,...)
            if not ok then
                errors[#errors+1]=k.." "..tostring(r)
                error(r)
            end
            return r
        end
    end
    local app=start(g)
    local function verify()
        assert(#errors==0,errors[1])
        assert(app.window.aexTheme and app.window.suiDressed and app.V.guide.aexNative)
        assert(app.V.tabs["Find gear"].text.face~=nil)
        for _,entry in ipairs(app.V.active) do
            if entry[1]=="edit" or entry[1]=="btn" then assert(entry[2].aexNative) end
        end
    end
    verify()
    for _,label in ipairs({"Refresh market","Quick guide","Back to my task","Private deal","Sell","Choose from bags","Back to terms","Orders","Crafting orders","Favourites","Analytics","Sale history","Settings","Discord report","Select report","Realm snapshot","Sales recap","Trade issue","Back","Appearance","Back","Browse","Filters"}) do
        button(label):click() verify()
    end
    CreateFrame("Frame","TradeFrame",UIParent):Hide()
    app.s.pin={partner="Crafter-Test",manual=true,terms={rev=1,fee=0,out={key="111",qty=1},mats={}}}
    TradeFrame:Show() emit("TRADE_SHOW") advance(.2)
    verify()
    assert(app.trade.panel and app.trade.panel.aexTheme and app.trade.panel:IsShown())
    assert(app.trade.panel.head.text=="Manual checklist")
    print("PASS  Installed Skin.lua and ThemeCharacter.lua "..style.." main window, tabs, guide, edit boxes and trade panel")
end
