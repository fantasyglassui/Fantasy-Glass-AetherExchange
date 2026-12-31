local _,A=...
local X,P,V,N=A.six,A.plus,A.V,A.net
local pages=V.pages
local link=P.link
local areas={
    {"Shopping",{"Browse","Find gear"},{"Shopping lists","Wishes"},{"Cart","Cart"},{"Storefronts","Stores6"},{"Deal finder","Deals6"},{"Reverse auctions","Rounds6"},{"Price trends","Graph6"},{"Past purchases","Receipts"},{"Watchlist","Favourites"},{"Recent searches","Recent"}},
    {"Selling",{"My storefront","MyShop6"},{"Price tiers","Tiers6"},{"My listings","My stock"},{"Sales & restock","Restock6"},{"Offline board","Offline6"},{"Customers","Customers6"},{"Templates","Templates"},{"Services","Catalogue"},{"Trade history","ProofLog"}},
    {"Crafting",{"Craft advisor","Crafts6"},{"Live matches","Matches5"},{"Projects","Projects"},{"Guild economy","Guild6"},{"Quotes & queue","Queue"},{"Scan recipes","Recipes"},{"Supply chain","Chain"},{"Supply plans","Supply"},{"Order tracker","Tracker"},{"Materials","Materials"}},
    {"Business",{"Personal profit","Business"},{"Realm economy","Economy6"},{"Price trends","Graph6"},{"Activity map","Heat"},{"My characters","Account"},{"Trade history","ProofLog"},{"Customers","Customers6"},{"People & trust","Community"}},
    {"Preferences",{"Guided setup","Setup6"},{"Connection","Health6"},{"Recovery","Recovery6"},{"Notifications","Notify6"},{"Sound settings","Sounds"},{"Discord exports","Export6"},{"Appearance","Looks"},{"Network","Network"},{"Personal shortcuts","Pins6"},{"Diagnostics","Diagnostics"}}
}
local shortcuts,labels={},{}
for _,group in ipairs(areas) do
    for i=2,#group do
        local r=group[i]
        if not labels[r[2]] then shortcuts[#shortcuts+1]=r[2] labels[r[2]]=r[1] end
    end
end
local function jump(page)
    if page=="Materials" then V.materials("Home")
    elseif page=="Network" then V.go(page,{tab="Settings",back="Home"})
    else V.go(page) end
end
function X.field(x,y,w,label,value,fn,n)
    V.small(x,y,w,label,"gold")
    return V.input(x,y+21,w,tostring(value or ""),fn,nil,n or 64)
end
local function nav(active)
    V.inset(0,0,158,355,"aqua")
    V.center(6,6,146,27,"EXCHANGE   /   7.0","gold","GameFontNormalSmall")
    for i,g in ipairs(areas) do
        V.btn(9,37+(i-1)*39,140,g[1],function() V.go("Hub6",{area=i}) end,i==active,32)
    end
    V.line(13,237,132,1,"border")
    V.btn(9,247,140,"Mini market",X.toggleMini)
    V.btn(9,282,140,A.db.setup6 and "Personalise" or "Guided setup",function() V.go(A.db.setup6 and "Pins6" or "Setup6") end)
    local text,color=X.health()
    V.center(3,317,152,27,text,color,"GameFontNormalSmall")
    V.choice(3,317,152,27,function() V.go("Health6") end)
end
pages.Hub6=function(d)
    local index=d.area or 1
    local g=areas[index]
    nav(index)
    V.text(177,0,369,37,g[1],"gold","GameFontNormalHuge")
    V.btn(552,3,194,A.db.simple6 and "Show advanced tools" or "Use simple mode",function()
        A.db.simple6=not A.db.simple6 A.refresh()
    end)
    local n=math.min(#g,A.db.simple6 and 5 or 11)
    for i=2,n do
        local r=g[i]
        local x,y=177+((i-2)%2)*289,55+math.floor((i-2)/2)*60
        V.bar(x,y,279,54,i%2==0 and "base" or "deep")
        V.btn(x+8,y+9,263,r[1],function() jump(r[2]) end,false,36)
    end
    if A.db.simple6 then V.text(182,192,534,60,"Simple mode shows four essentials per section. Show advanced tools for the full collection.","dim") end
    link(0,369,158,"Home","Home")
    link(175,369,162,"Market tools","More")
    link(349,369,162,"Shortcuts","Pins6")
    link(524,369,222,"Notification centre","Notify6")
end
pages.Home=function()
    nav()
    local list=A.search("")
    table.sort(list,function(a,b) return (a.sequence or 0)>(b.sequence or 0) end)
    link(341,1,153,"My exchange","Desk7",true)
    V.text(174,0,166,34,"Marketplace","gold","GameFontNormalHuge")
    V.small(176,34,568,(N.realm.enabled() and "REALM" or "LOCAL").."     /     "..#list.." lots     /     "..#A.keys(A.s.orders).." requests     /     "..#A.s.cart.." in cart","aqua")
    link(503,1,123,"Alerts ("..#A.s.notices..")","Notify6")
    V.btn(634,1,112,"Network",function() jump("Network") end)
    local actions={{"Buy an item",function() V.go("Find gear") end},{"Sell an item",function() V.edit(true,nil,nil,true) end},
        {"Request craft",V.newOrder},{"Open my shop",function() V.go("MyShop6") end}}
    for i,r in ipairs(actions) do V.btn(175+(i-1)*144,61,139,r[1],r[2],i==1,35) end
    local alert=A.s.pending and "Record your trade outcome" or A.s.pin and "Check your active reservation" or N.incoming()>0 and "Respond to your buyers"
    local recovery=not alert and X.recoveries()
    V.text(175,103,428,29,alert or recovery and "Review interrupted reservation" or "Your shortcuts","gold","GameFontNormalLarge")
    if alert or recovery then link(590,104,156,"Review now",alert and "Requests" or "Recovery6",true)
    else link(614,104,132,"Edit shortcuts","Pins6") end
    local pins=A.db.pins6
    if #pins==0 then
        pins=({{"Deals6","Stores6","Rounds6"},{"MyShop6","Tiers6","Customers6"},{"Crafts6","Queue","Projects"}})[A.db.prefs7.role]
    end
    for i,k in ipairs(pins) do
        if labels[k] then V.btn(175+(i-1)*192,142,187,labels[k],function() jump(k) end) end
    end
    local Y=A.seven
    local talks=#Y.talks()
    if talks>0 then link(175,178,160,"Negotiations ("..talks..")","Talks7",true)
    elseif A.s.pin or A.net.pending then link(175,178,160,"Checkout","Checkout7",true)
    else V.text(175,178,163,26,"Latest offers","gold","GameFontNormalLarge") end
    link(343,178,119,"For you","Picks7")
    V.btn(471,178,131,"Activity",function() Y.toggle("Activity") end)
    link(612,178,134,"Order board","Board")
    if #list==0 then
        V.inset(175,216,571,139,"aqua")
        V.image(1,190,238,90)
        V.text(296,225,433,49,"Waiting for listings. Watch an item or open your shop while the market connects.")
        link(296,288,181,"Watch an item","Favourites")
        link(488,288,230,"Browse storefronts","Stores6")
    else
        for i=1,math.min(3,#list) do
            local o=list[i]
            local y=214+(i-1)*48
            V.bar(175,y,571,45,i%2==1 and "base" or "deep")
            V.icon(181,y+4,o.out,37)
            V.colourItem(229,y,228,23,o.out)
            V.small(229,y+22,222,o.seller,"aqua")
            V.text(463,y,170,45,A.amount(o.fee),"gold")
            V.btn(641,y+7,95,"Review",function() V.showOffer(o,"Home") end)
        end
    end
    V.btn(0,369,158,"Refresh market",function() N.realm.clicked() A.discover(true) A.refresh() end)
    V.btn(175,369,133,"Private deal",function() V.edit(false) end)
    link(318,369,136,"Market tools","More")
    V.btn(464,369,122,"Materials",function() V.materials("Home") end)
    V.btn(596,369,150,"New order",V.newOrder,true)

end
pages.Pins6=function()
    V.header("Personal shortcuts","Pin up to three tools. With no pins, Home shows deals, stores and auctions.")
    local list=A.db.pins6
    local first,last=V.pager(608,369,#shortcuts,12)
    for i=first,last do
        local k=shortcuts[i]
        local selected
        for j,v in ipairs(list) do if k==v then selected=j end end
        V.btn((i-first)%2*378,63+math.floor((i-first)/2)*50,367,(selected and selected.."   /   " or "")..labels[k],function()
            if selected then table.remove(list,selected) elseif #list<3 then list[#list+1]=k else V.say("Remove a shortcut first.") return end
            A.refresh()
        end,selected,38)
    end
    link(0,369,138,"Home","Home")
end
pages.Setup6=function(d)
    local i=d.step or 1
    V.header("Welcome to AetherExchange","Step "..i.." of 3    /    "..({"Choose your workspace","Choose how to browse","Trade on your terms"})[i])
    V.inset(0,66,746,275,"gold")
    V.image(i,29,121,133)
    local words={
        "Simple mode shows the essentials in each sidebar section. Advanced mode includes merchant tools, economy charts and guild planning.",
        "Use larger cards or compact rows. Realm is the default audience when available. Check the audience before sharing stock.",
        "Buyers request a lot. Sellers approve the hold. Check both sides before accepting in game. Record the result yourself. Discord scheduling is optional."
    }
    V.text(190,89,519,100,words[i])
    if i<3 then
        local k=i==1 and "simple6" or "compact"
        V.btn(190,220,236,i==1 and "Simple" or "Compact rows",function() A.db[k]=true A.refresh() end,A.db[k])
        V.btn(444,220,242,i==1 and "Advanced" or "Large cards",function() A.db[k]=false A.refresh() end,not A.db[k])
    else
        V.btn(190,220,496,A.db.noProof and "Trade confirmations off" or "Trade confirmations on",function()
            A.db.noProof=not A.db.noProof A.s.confirmations={} A.refresh()
        end,not A.db.noProof)
        V.small(190,262,540,"With history on, completed trades can send matching terms to your partner.")
    end
    V.btn(0,369,129,"Back",function() if i==1 then V.go("Home") else d.step=i-1 A.refresh() end end)
    V.btn(533,369,213,i<3 and "Continue" or "Finish setup",function()
        if i<3 then d.step=i+1 A.refresh() else A.db.setup6=true V.go("Home") end
    end,true)
end
function X.toggleMini()
    if A.trade.open then return end
    A.mini6=not A.mini6
    if A.mini6 and A.window then A.window:Hide() end
    X.updateMini()
end
function X.updateMini()
    local f=A.small6
    if not f then
        f=A.panel("AetherExchangeQuickMarket",362,260,true) A.small6=f
        f:SetPoint("CENTER") f:SetMovable(true) f:SetClampedToScreen(true) f:EnableMouse(true) f:RegisterForDrag("LeftButton")
        f:SetScript("OnDragStart",function(self) self:StartMoving() end)
        f:SetScript("OnDragStop",function(self) self:StopMovingOrSizing() end)
        A.label(f,13,7,265,27,"Mini market","gold","GameFontNormalLarge")
        A.button(f,317,7,32,26,"X",X.toggleMini)
        f.buttons={} f.page=1
        for i=1,5 do
            local b
            b=A.button(f,11,40+(i-1)*35,340,31,"",function()
                if b.o and P.lot(b.o) and not A.trade.open then
                    X.toggleMini() A.open() V.showOffer(b.o,"Find gear")
                end
            end)
            f.buttons[i]=b
        end
        A.button(f,12,220,151,28,"Browse all",function() X.toggleMini() A.open() V.go("Find gear") end)
        A.button(f,188,220,36,28,"<",function() f.page=f.page-1 X.updateMini() end)
        f.number=A.label(f,232,219,65,28,"","aqua")
        A.button(f,308,220,36,28,">",function() f.page=f.page+1 X.updateMini() end)
    end
    if not A.mini6 or A.trade.open or (TradeFrame and TradeFrame:IsShown()) or A.call(InCombatLockdown) then f:Hide() return end
    f:SetScale(math.min(1,(UIParent:GetWidth()-12)/362,(UIParent:GetHeight()-12)/260))
    local list=A.search("")
    local n=math.max(1,math.ceil(#list/5))
    f.page=math.min(n,math.max(1,f.page)) f.number:SetText(f.page.." / "..n)
    for i,b in ipairs(f.buttons) do
        local o=list[(f.page-1)*5+i]
        b.o=o b.label:SetText(o and A.showItem(o.out).."   /   "..A.amount(o.fee) or i==1 and "No current listings" or "")
    end
    f:Show()
end
