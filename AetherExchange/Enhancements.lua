local _,A=...
local V=A.V
local pages=V.pages
A.livePages={Tools=true,Queue=true,Job=true,Guild=true,Catalogue=true,Templates=true,Recipes=true,
    Supply=true,Service=true,Diagnostics=true,Reports=true,Sellers=true,Materials=true}
function V.sub(name,data)
    data=data or {}
    data.prior=V.page data.values=V.data data.start=V.offset data.tab=V.data.tab or V.page
    V.go(name,data)
end
function V.restore(d)
    V.page,V.data,V.offset=d.prior or "Tools",d.values or {},d.start or 1
    A.refresh()
end
function V.returnButton(d)
    V.btn(0,369,106,"Back",function() V.restore(d) end)
end
function A.attachWindow(body)
    A.workButton=A.button(body,458,12,129,27,"Workbench",function()
        if V.page=="Tools" then V.restore(V.data)
        else V.sub("Tools") end
    end)
    local f=A.window
    local grip=A.button(body,747,534,25,23,"//")
    A.grip=grip
    local function stop(self) self:SetScript("OnUpdate",nil) if A.db then A.seven.position(f) end end
    grip:SetScript("OnHide",stop)
    grip:SetScript("OnMouseUp",stop)
    grip:SetScript("OnMouseDown",function(self,key)
        if key~="LeftButton" then return end
        local x,y=GetCursorPosition()
        local scale=f:GetEffectiveScale()
        local l,t=f:GetLeft()*scale,f:GetTop()*scale
        local base=UIParent:GetEffectiveScale()
        self:SetScript("OnUpdate",function()
            local xx,yy=GetCursorPosition()
            local z=(scale+((xx-x)*780+(y-yy)*564)/(780*780+564*564))/base
            A.db.zoom=math.max(75,math.min(120,math.floor(z*100+.5)))
            A.fit()
            local cur=f:GetEffectiveScale()
            f:ClearAllPoints() f:SetPoint("TOPLEFT",UIParent,"BOTTOMLEFT",l/cur,t/cur)
        end)
    end)
end
function V.drop(box,set)
    box:SetScript("OnReceiveDrag",function()
        local kind,id,link=A.call(GetCursorInfo)
        if issecretvalue and (issecretvalue(kind) or issecretvalue(id) or issecretvalue(link)) then return end
        local key=kind=="item" and type(link)=="string" and A.key(link)
        local bags=key and A.bags(true)
        if not bags or not bags[key] or tonumber(key:match("^%d+"))~=id then
            V.say("Drop an unbound bag item here or use Bags.") return
        end
        A.call(ClearCursor)
        set(link) box:SetText(link) box:SetCursorPosition(0)
        V.say("Item copied. Check quantity and materials.","aqua")
    end)
end
function V.browseControls()
    local f=A.s.filters
    local function switch(k)
        return function() f[k]=not f[k] or nil V.offset=1 A.refresh() end
    end
    V.btn(141,58,105,"Ready now",switch("ready"),f.ready,27)
    V.btn(252,58,104,"Best deals",switch("best"),f.best,27)
    local compact=A.db.compact or (A.narrow6 and A.db.compact==nil)
    V.btn(362,58,102,compact and "Expand" or "Compact",function()
        A.db.compact=not compact V.offset=1 A.refresh()
    end,false,27)
end
local colors={{.65,.65,.65},{1,1,1},{.25,1,.24},{.32,.67,1},{.79,.49,1},{1,.56,.14},{.97,.89,.57},{.48,.87,1}}
function V.colourItem(x,y,w,h,row)
    local t=V.text(x,y,w,h,A.showItem(row))
    local quality=(A.resolve(row.key) or {}).quality
    if A.db.prefs7.contrast then t:SetText("Q"..(quality or "?").."  "..A.showItem(row)) return end
    local c=quality and colors[quality+1]
    if c then t:SetTextColor(c[1],c[2],c[3]) end
end
function V.browseRows(list,d,route)
    local compact=A.db.compact or (A.narrow6 and A.db.compact==nil)
    local h,n,size=compact and 36 or 63,compact and 7 or 4,compact and 28 or 52
    V.small(0,92,277,"ITEM   /   "..#list.." MATCHES","gold")
    V.small(276,92,168,"SELLER","gold")
    V.small(447,92,186,compact and "LOT TOTAL" or "FEE   /   EST. TOTAL","gold")
    local first,last=V.pager(608,372,#list,n)
    for i=first,last do
        local o=list[i]
        local y=112+(i-first)*h
        V.bar(0,y,746,h-2,i%2==0 and "deep" or "base")
        local frameY=y+(compact and 3 or 5)
        local q=(A.resolve(o.out.key) or {}).quality
        local c=q and colors[q+1]
        if c then
            local border=V.line(4,frameY-1,size+2,size+2,"border")
            local g=_G.FantasyGlassUI
            if g and g.Unpaint then pcall(g.Unpaint,g,border,"SetColorTexture") end
            border:SetColorTexture(c[1],c[2],c[3],1)
        end
        V.icon(5,frameY,o.out,size)
        local x=size+14
        V.colourItem(x,y+3,268-x,compact and 27 or 25,o.out)
        V.text(276,y+3,165,26,o.seller,"aqua")
        local label=o.best and "Best" or o.ready and "Ready" or ""
        local total=o.total and A.amount(o.total) or "Unpriced"
        if not compact then
            V.small(x,y+31,269-x,(o.channel=="WHISPER" and "Direct" or o.channel or "Lot").."   /   "..(o.ready and "Ready now" or "Check bags & gold"),o.ready and "aqua" or "dim")
            V.timer(276,y+31,168,o,true)
            V.small(447,y+32,181,"Total   "..total)
            label=o.best and "Best" or o.cheaper and "Lower" or ""
        end
        local r=A.six.rating(o)
        V.text(447,y+3,135,26,compact and total or A.amount(o.fee),r.color or "gold")
        V.small(581,y+7,55,(r.risk or o.repost7 or o.duplicate6) and "Check!" or r.label or label,r.risk and "alert" or r.color or "aqua")
        V.choice(x,y,260-x,h-3,function() route(o,d) end)
        V.btn(641,y+(compact and 3 or 16),98,d.compare and "Compare" or "Review",function() route(o,d) end,false,28)
    end
    if A.s.filters.best then V.say("Best compares estimated unit cost for like items. Unpriced materials are excluded.","aqua") end
end
pages.Sellers=function(d)
    V.header("Seller comparison","Estimated totals include materials. Check unit values on the previous screen.")
    V.returnButton(d)
    local bags,money=A.bags(),A.call(GetMoney)
    if issecretvalue and issecretvalue(money) then money=nil end
    for i,o in ipairs({d.values.a,d.values.b}) do
        local x=(i-1)*379
        local ready,total=A.deal(o,bags,money)
        V.inset(x,63,367,285,i==1 and "aqua" or "gold")
        V.icon(x+15,81,o.out,49)
        V.colourItem(x+75,78,276,26,o.out)
        V.text(x+75,105,274,23,o.seller,"aqua")
        local p=A.facts(o.seller)
        V.small(x+16,143,335,A.jobs[p[1] or 1].."    /    "..A.jobs[p[2] or 1])
        V.text(x+16,170,335,26,"Lot fee    "..A.amount(o.fee),"gold")
        V.text(x+16,201,335,26,"Total    "..(total and A.amount(total) or "Unknown"))
        V.text(x+16,231,335,25,"Per unit    "..(total and A.amount(math.floor(total/o.out.qty+.5)) or "Unknown"))
        V.small(x+16,260,335,ready and "Ready now" or "Check availability, bags and gold",ready and "aqua" or "alert")
        V.text(x+16,283,335,49,A.db.notes[o.seller:lower()] or "No private note","dim")
    end
end
function V.hoverChart(v,x,y,w,h)
    local b=V.choice(x,y,w,h)
    b:SetScript("OnEnter",function(self)
        GameTooltip:SetOwner(self,"ANCHOR_TOP")
        GameTooltip:SetText(v.label)
        GameTooltip:AddLine(v.detail or ("Recorded fees    "..A.amount(v.amount)),.51,.91,.89,true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
end
local function listPanel()
    local f=A.panel("AetherExchangeMaterials",286,243,true)
    f:SetPoint("CENTER",UIParent,"CENTER",-270,60)
    f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function(self) self:StartMoving() end)
    f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
    f.rows={} f.page=1
    A.label(f,14,9,210,25,"Materials to buy","gold","GameFontNormalLarge")
    A.button(f,246,9,27,25,"X",function() A.toggleFloat() A.refresh() end)
    for i=1,6 do f.rows[i]=A.label(f,14,39+(i-1)*27,259,26,"","text") end
    f.footer=A.label(f,13,207,173,23,"","aqua","GameFontNormalSmall")
    A.button(f,190,205,35,25,"<",function() f.page=f.page-1 A.updateFloat() end)
    A.button(f,232,205,35,25,">",function() f.page=f.page+1 A.updateFloat() end)
    return f
end
function A.updateFloat()
    local f=A.shopping
    if not f then return end
    if not A.floating or A.trade.open or A.call(InCombatLockdown) then f:Hide() return end
    local rows={}
    local lines=A.combined().lines
    for _,l in ipairs(lines) do
        if l.missing~=0 then rows[#rows+1]=(l.missing or "?").." x   "..A.title(l.row) end
    end
    local n=math.max(1,math.ceil(#rows/6))
    f.page=math.min(n,math.max(f.page,1))
    if #rows==0 then rows[1]=#lines>0 and "All materials in bags" or "Add a lot to Materials" end
    for i,label in ipairs(f.rows) do label:SetText(rows[i+(f.page-1)*6] or "") end
    f.footer:SetText("Page "..f.page.." / "..n.."    ? = verify bags")
    f:Show()
end
function A.toggleFloat()
    A.floating=not A.floating
    if not A.shopping then A.shopping=listPanel() end
    A.updateFloat()
end
local monitor=CreateFrame("Frame")
for _,e in ipairs({"BAG_UPDATE_DELAYED","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","TRADE_SHOW","TRADE_CLOSED"}) do
    A.call(monitor.RegisterEvent,monitor,e)
end
monitor:SetScript("OnEvent",function()
    if A.floating then A.updateFloat() end
end)
