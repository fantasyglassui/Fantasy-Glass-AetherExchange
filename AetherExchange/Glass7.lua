local _,A=...
local Y,V,P,X,N=A.seven,A.V,A.plus,A.six,A.net
local pages,link=V.pages,P.link
local function drawer()
    if Y.side then return Y.side end
    local f=A.panel("AetherExchangeDrawer",258,403,true)
    Y.side=f
    f:SetClampedToScreen(true)
    f:EnableMouse(true)
    f.title=A.label(f,13,7,199,30,"","gold","GameFontNormalLarge")
    A.button(f,215,8,30,28,"X",function() f:Hide() Y.mode=nil end)
    f.rows={}
    for i=1,5 do
        local y=47+(i-1)*60
        local row=A.box(f,8,y,242,57,"base")
        f.rows[i]=A.label(row,8,1,224,55,"","text","GameFontNormalSmall")
    end
    f.more=A.button(f,10,358,238,32,"",function()
        V.go(Y.mode=="Cart" and "Cart" or "Notify6") f:Hide() Y.mode=nil
    end,true)
    return f
end
function Y.update()
    local f=Y.side
    if not f or not f:IsShown() then return end
    if not A.window:IsShown() or A.trade.open then f:Hide() Y.mode=nil return end
    local cart=Y.mode=="Cart"
    local list=cart and A.s.cart or A.s.notices
    f.title:SetText(Y.mode.."   /   "..#list)
    f.more.label:SetText(cart and "Review basket" or "All notifications")
    for i,t in ipairs(f.rows) do
        local r=list[i]
        local label=""
        if r then
            if cart then
                label=A.showItem(r.out).."\n"..(P.get(r) and A.amount(r.fee) or "Unavailable").."    "..r.seller
            else label=(A.call(date,"%H:%M",r.time) or "").."   "..r.text end
        elseif i==1 then label=cart and "Your cart is empty." or "No notifications yet." end
        t:SetText(label)
    end
end
function Y.toggle(mode)
    local f=drawer()
    if f:IsShown() and Y.mode==mode then f:Hide() Y.mode=nil return end
    Y.mode=mode
    f:SetScale(A.call(A.window.GetScale,A.window) or 1)
    local function place(delta)
        f:ClearAllPoints() f:SetPoint("TOPLEFT",A.window,"TOPRIGHT",8+delta,-58)
    end
    f:SetScript("OnUpdate",nil)
    place(0) f:Show() Y.update()
    if not A.db.prefs7.still then
        local elapsed=0
        f:SetScript("OnUpdate",function(self,dt)
            elapsed=elapsed+dt place(-26*math.max(0,1-elapsed/.16))
            if elapsed>=.16 then self:SetScript("OnUpdate",nil) end
        end)
    end
end
function Y.tooltip(tip,bag,slot)
    if not A.s or A.db.prefs7.noTips or not C_Container or not tip.AddLine then return end
    A.s.lastBag7=nil
    local v=A.call(C_Container.GetContainerItemInfo,bag,slot)
    A.s.lastBag7=nil
    if issecretvalue and issecretvalue(v) or not v or issecretvalue and (issecretvalue(v.hyperlink) or issecretvalue(v.isLocked) or issecretvalue(v.isBound)) then return end
    local k=A.key(v.hyperlink)
    if not k then return end
    local best,count=nil,0
    for _,o in pairs(A.s.inbox) do
        if o.out.key==k and P.lot(o) and #o.mats==0 then
            count=count+1 best=math.min(best or math.huge,o.fee/o.out.qty)
        end
    end
    local h=X.history(k,7)
    tip:AddLine("AetherExchange   /   "..count.." lots   /   "..(best and X.money(best).." each" or "No cash offers"),.53,.87,1)
    if h.mid then tip:AddLine("7d median   "..X.money(h.mid).."   /   "..h.n.." samples",1,.84,.55) end
    if bag>=0 and v.isBound==false and v.isLocked==false and not v.hasLoot then
        A.s.lastBag7={key=k,bag=bag,slot=slot,at=A.now()}
        tip:AddLine("/aex bag   -   Review this item for sale",.53,.87,1)
    else A.s.lastBag7=nil end
end
function Y.hook()
    if not Y.hooked and GameTooltip and GameTooltip.SetBagItem and hooksecurefunc then
        Y.hooked=pcall(hooksecurefunc,GameTooltip,"SetBagItem",function(...) pcall(Y.tooltip,...) end)
    end
end
function Y.bag()
    if A.trade.open or A.call(InCombatLockdown) or TradeFrame and TradeFrame:IsShown() then return end
    A.open()
    local r=A.s.lastBag7
    local function eligible()
        if r and A.now()-r.at<30 then
            local v=C_Container.GetContainerItemInfo(r.bag,r.slot)
            if v and A.key(v.hyperlink)==r.key and not v.hasLoot and v.isLocked==false and v.isBound==false and A.bags()[r.key] then return true end
        end
    end
    if A.call(eligible) then
        V.edit(true,{out={key=r.key,qty=1},mats={},fee=0},true)
        V.say("Check quantity and fee before listing. Nothing has been published.","aqua")
    else V.edit(true,nil,nil,true) end
end
pages.Prefs7=function()
    local p=A.db.prefs7
    V.header("Display & accessibility","Your preferences stay on this character. Larger text uses extra window scale where screen space permits.")
    local opts={{"large","Larger text","Enlarge the market and its controls."},{"contrast","Colourblind cues","Label item quality and use high contrast item names."},
        {"still","Reduced motion","Show side panels immediately."},{"noTips","Hide bag prices","Skip price hints on bag tooltips."},{"returnTo","Remember workspace","Open your last main section when you return."}}
    for i,r in ipairs(opts) do
        local y=60+(i-1)*58
        V.bar(0,y,746,54,"base") V.text(11,y,219,54,r[2],"gold")
        V.text(236,y,372,54,r[3])
        V.btn(619,y+12,114,p[r[1]] and "On" or "Off",function() p[r[1]]=not p[r[1]] A.fit() A.refresh() end,p[r[1]])
    end
    link(0,369,146,"My exchange","Desk7") link(158,369,163,"Appearance","Looks")
    V.btn(332,369,172,"Centre window",function() A.db.prefs7.pos=nil A.window:ClearAllPoints() A.window:SetPoint("CENTER") end)
    V.btn(514,369,232,"List from bags",Y.bag)
end
pages.Network7=function()
    local s,m=N.stats,A.s.meter7
    local n,l=N.realm.count()
    V.header("Realm traffic   /   "..N.realm.state,"Local counters for this session. Larger directories take longer to renew. Held trades always use a short timeout.")
    local list={{"Connected",n.." peers   /   "..l.." active listings"},{"Last second",(m.up or 0).." sent   /   "..(m.down or 0).." received"},
      {"Queue",#N.queue.." pending   /   "..(m.peak or 0).." peak"},{"Traffic",s.sent.." sent   /   "..s.received.." received   /   "..(s.deltas or 0).." compact updates"},
      {"Delivery",s.failed.." failed   /   "..s.expired.." expired   /   "..(s.rtt or "?").." s last round trip"},
      {"Directory",(N.realm.rosterSize or 0).." members   /   "..N.realm.lease().." s maximum Realm stock lease"}}
    for i,v in ipairs(list) do
        local y=60+(i-1)*49
        V.bar(0,y,746,45,"base") V.text(12,y,210,45,v[1],"gold") V.text(232,y,506,45,v[2],"aqua")
    end
    link(0,369,144,"My exchange","Desk7") link(155,369,160,"Connection","Health6")
    V.btn(521,369,225,"Refresh market",function() N.realm.clicked() A.discover(true) A.refresh() end)
end
function Y.position(f)
    local x,y=A.call(f.GetCenter,f)
    if x and y then A.db.prefs7.pos={x=x-UIParent:GetWidth()/2/(A.call(f.GetScale,f) or 1),y=y-UIParent:GetHeight()/2/(A.call(f.GetScale,f) or 1)} end
end
function Y.restore(f)
    local p=A.db.prefs7
    if type(p.pos)=="table" and type(p.pos.x)=="number" and type(p.pos.y)=="number" then
        f:ClearAllPoints() f:SetPoint("CENTER",UIParent,"CENTER",p.pos.x,p.pos.y)
    end
    if p.returnTo and p.last and V.pages[p.last] then V.page=p.last end
    f:SetScript("OnHide",function() if Y.side then Y.side:Hide() Y.mode=nil end end)
end
function Y.page(k)
    if A.db.prefs7.returnTo and (V.tabs[k] or k=="Desk7" or k=="Standing7" or k=="Products7" or k=="Raid7" or k=="Picks7") then A.db.prefs7.last=k end
    Y.update()
end
