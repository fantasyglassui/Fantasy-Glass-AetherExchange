-- The host repaints registered colors and fonts on theme changes. All widgets
-- belong to this add-on. No host module, preference or global method is changed.
local name,A=...
A.paths="Interface\\AddOns\\"..name.."\\Art\\Paths.tga"
A.colors={
    ink={.053,.066,.138},base={.107,.144,.243},bright={.167,.22,.345},
    deep={.035,.046,.105},border={.32,.415,.568},text={.965,.964,1},
    dim={.75,.795,.899},gold={1,.841,.55},aqua={.53,.871,1},
    green={.38,1,.61},alert={1,.635,.49},shadow={.013,.016,.05},plum={.20,.113,.242},
}
local roles={ink="window",base="plate",bright="plateHover",border="@border",
    deep="field",text="text",dim="dim",gold="@accentText",aqua="@accentText",
    shadow="@rim",plum="bg",alert="bad"}
local function host()
    local g=_G.FantasyGlassUI
    if type(g)~="table" or g.safeMode or (g.root and g.root.safeMode) then return end
    if type(g.theme)=="table" and type(g.colors)=="table" and g.colors.text and
        type(g.Paint)=="function" and type(g.Font)=="function" and type(g.Dress)=="function"
        and g.BACKDROP then return g end
end
function A.paint(obj,method,key,alpha)
    local g=host()
    local role=roles[key]
    if key=="green" and g then
        if g.Unpaint then pcall(g.Unpaint,g,obj,method) end
        if g.themeLight then obj[method](obj,.02,.38,.12,1) return end
    end
    if g and role then
        if key=="alert" and not g.colors.bad then
            if g.Unpaint then pcall(g.Unpaint,g,obj,method) end
            if g.themeLight then obj[method](obj,.66,.09,.04,1) return end
        elseif pcall(g.Paint,g,obj,method,role,alpha) then return end
    end
    local c=A.colors[key]
    obj[method](obj,c[1],c[2],c[3],alpha or 1)
end
function A.ink(obj,key) A.paint(obj,"SetTextColor",key or "text") end
local sizes={GameFontNormalHuge=21,GameFontNormalLarge=17,GameFontNormalSmall=11,GameFontHighlight=13,GameFontNormal=12}
function A.font(obj,font)
    local g=host()
    local size=sizes[font] or 13
    if g then pcall(g.Font,g,obj,size,size>=17) end
end
function A.at(t,parent,x,y,w,h)
    t:ClearAllPoints()
    t:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y)
    t:SetSize(w,h)
    return t
end
function A.wash(t,from,to,axis,alpha,beta)
    local a,b=A.colors[from],A.colors[to]
    t:SetColorTexture(1,1,1,1)
    if t.SetGradient and CreateColor and pcall(t.SetGradient,t,axis or "VERTICAL",
        CreateColor(a[1],a[2],a[3],alpha or 1),CreateColor(b[1],b[2],b[3],beta or 1)) then return end
    t:SetColorTexture(a[1],a[2],a[3],alpha or 1)
end
function A.strip(f,x,y,w,h,key,alpha,layer)
    local t=A.at(f:CreateTexture(nil,layer or "ARTWORK"),f,x,y,w,h)
    A.paint(t,"SetColorTexture",key,alpha or 1)
    return t
end
local function backdrop(g,f,compact)
    f:SetBackdrop(g.BACKDROP)
    g:Paint(f,"SetBackdropColor","window",.98)
    g:Paint(f,"SetBackdropBorderColor","@border",1)
    g:Dress(f,compact)
    if g.TitlePlate and not compact then pcall(g.TitlePlate,g,f,48) end
end
function A.panel(id,w,h,compact)
    local g=host()
    local f=CreateFrame("Frame",id,UIParent,g and g.template or nil)
    f:Hide()
    f:SetSize(w,h)
    f:SetFrameStrata("HIGH")
    if g and f.SetBackdrop and pcall(backdrop,g,f,compact) then
        f.aexTheme=true
    else
        local bg=f:CreateTexture(nil,"BACKGROUND")
        bg:SetAllPoints(f)
        A.wash(bg,"deep","ink")
        local sky=A.at(f:CreateTexture(nil,"BORDER"),f,0,0,w,h)
        A.wash(sky,"plum","bright","HORIZONTAL",.49,.24)
        local height=compact and 36 or 50
        local title=A.at(f:CreateTexture(nil,"ARTWORK"),f,1,1,w-2,height)
        A.wash(title,"plum","bright","HORIZONTAL",.72,.64)
        A.strip(f,3,height+1,w-6,1,"border",.74)
        for _,y in ipairs({0,h-1}) do
            local edge=A.strip(f,0,y,w,1,"gold")
            A.wash(edge,"gold","aqua","HORIZONTAL",.95,.9)
        end
        A.strip(f,0,0,1,h,"gold",.9)
        A.strip(f,w-1,0,1,h,"aqua",.92)
        for _,corner in ipairs({{0,0,"gold"},{1,0,"aqua"},{0,1,"gold"},{1,1,"aqua"}}) do
            local i,j,c=unpack(corner)
            A.strip(f,i==0 and 4 or w-16,j==0 and 4 or h-5,12,1,c,.9)
            A.strip(f,i==0 and 4 or w-5,j==0 and 4 or h-16,1,12,c,.9)
        end
    end
    return f
end
-- Isolate a failed host factory so it cannot leave a half-built control
-- in the way of the standalone button or edit box.
local function factory(parent,method,w,h)
    local g=host()
    if not g or type(g[method])~="function" then return end
    local holder=CreateFrame("Frame",nil,parent)
    holder:SetAllPoints(parent)
    local ok,b
    if method=="CreateButton" then ok,b=pcall(g.CreateButton,g,holder,"",w,h)
    else ok,b=pcall(g.CreateEditBox,g,holder,w,h) end
    if ok and b and b.SetScript and (method~="CreateButton" or (b.text and b.text.SetText)) then return b end
    holder:Hide()
end
function A.editBox(parent,w,h)
    local e=factory(parent,"CreateEditBox",w,h)
    if e then e.aexNative=true A.ink(e,"text") return e end
    e=CreateFrame("EditBox",nil,parent)
    e:SetFontObject("GameFontHighlight")
    A.font(e,"GameFontHighlight")
    local line=e:CreateTexture(nil,"BACKGROUND")
    line:SetAllPoints(e)
    local field=e:CreateTexture(nil,"BORDER")
    e.aexField=field
    A.paint(field,"SetColorTexture","deep",.96)
    A.paint(line,"SetColorTexture","border",1)
    e:SetScript("OnEditFocusGained",function() A.paint(line,"SetColorTexture","aqua",1) end)
    e:SetScript("OnEditFocusLost",function() A.paint(line,"SetColorTexture","border",1) end)
    return e
end
function A.styleButton(b,w,h,mode)
    local prime=mode=="primary"
    local selected=mode=="selected"
    local tab=mode=="tab" or selected
    b:SetSize(w,h)
    if b.aexNative then
        b.suiW=w
        A.paint(b.aexTint,"SetColorTexture","gold",prime and .23 or selected and .14 or 0)
    else
        b.label:SetSize(w-6,h)
        A.paint(b.bg,"SetColorTexture",prime and "gold" or (selected and "aqua" or "border"),tab and not selected and .44 or .96)
        A.at(b.face,b,1,1,w-2,h-2)
        if host() then
            A.paint(b.face,"SetColorTexture",prime and "bright" or "base",1)
            A.ink(b.label,prime and "gold" or "text")
        elseif prime then
            A.wash(b.face,"gold","text","VERTICAL",.8,.65)
            b.label:SetTextColor(.09,.067,.106)
            if b.label.SetShadowOffset then b.label:SetShadowOffset(0,0) end
        else
            A.wash(b.face,tab and not selected and "deep" or "ink",selected and "bright" or "base")
            A.ink(b.label,selected and "aqua" or tab and "dim" or "text")
            if b.label.SetShadowOffset then b.label:SetShadowOffset(1,-1) end
        end
    end
    A.at(b.aexMark,b,2,h-3,w-4,2)
    if selected or (b.aexNative and prime) then
        A.paint(b.aexMark,"SetColorTexture",prime and "gold" or "aqua",.92)
        b.aexMark:Show()
    else b.aexMark:Hide() end
end
function A.button(f,x,y,w,h,text,fn,primary)
    local b=factory(f,"CreateButton",w,h)
    if b then
        b.label=b.text
        b.aexNative=true
        b.aexTint=b:CreateTexture(nil,"ARTWORK")
        b.aexTint:SetAllPoints(b)
    else
        b=CreateFrame("Button",nil,f)
        b.bg=b:CreateTexture(nil,"BACKGROUND")
        b.bg:SetAllPoints(b)
        b.face=b:CreateTexture(nil,"BORDER")
        b.label=A.label(b,3,0,w-6,h,"","text","GameFontNormal")
        b.label:SetJustifyH("CENTER")
        local hover=b:CreateTexture(nil,"HIGHLIGHT")
        hover:SetAllPoints(b)
        hover:SetColorTexture(.52,.82,1,.16)
    end
    b.aexMark=b:CreateTexture(nil,"OVERLAY")
    b:SetPoint("TOPLEFT",f,"TOPLEFT",x,-y)
    A.styleButton(b,w,h,primary and "primary")
    b.label:SetText(text)
    b:SetScript("OnClick",fn)
    return b
end
