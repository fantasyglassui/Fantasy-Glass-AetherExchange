local F=dofile("Frames.lua")
local now=1900000000
local user,partner="Dusty","Elara"
local side,other={},{ }
local money,receive=250000,0
local actions=0
local names={["901"]="Dawnsteel Blade",["902"]="Dawnsteel Bar",["903"]="Star Opal",["904"]="Dawnsteel Blade",["901:15"]="Runed blade"}
local inv={{"903",3},{"901",1},{"902",6},{"904",1,true},{"901:15",1},{"901",1,false,true}}
local function link(k)
    if not k or not names[k] then return end
    return (k=="901" and "|cnIQ3:" or "|cffffffff").."|Hitem:"..k.."|h["..names[k].."]|h|r"
end
for _,fn in ipairs({"SendChatMessage","SendAddonMessage","AcceptTrade","CancelTrade","PickupContainerItem",
    "ClickTradeButton","SetTradeMoney","InitiateTrade","PickupTradeMoney","UseContainerItem"}) do
    _G[fn]=function() actions=actions+1 error("Unexpected "..fn) end
end
function GetServerTime() return now end
function UnitFullName(unit) return unit=="player" and user or partner,"Test" end
function UnitIsPlayer(unit) return unit=="target" end
function GetBuildInfo() return "1.60.1","71619","",16001 end
function GetLocale() return "enUS" end
function GetMoney() return 300000 end
function date(s,n) return os.date(s,n) end
function issecretvalue(x) return x=="SECRET" end
C_Item={GetItemInfo=function(id)
    local k=tostring(id):gsub("^item:","")
    return names[k],link(k),3,1,1,"","",k=="901" and 1 or 20,"",12345
end}
C_Container={
    GetContainerNumSlots=function(i) return i==0 and #inv or 0 end,
    GetContainerItemInfo=function(_,j)
        local item=inv[j]
        return {hyperlink=link(item[1]),isBound=item[3] or false,isLocked=item[4] or false,stackCount=item[2]}
    end
}
C_TradeSkillUI={
    GetAllRecipeIDs=function() return {42} end,
    GetRecipeInfo=function() return {learned=true} end,
    GetRecipeSchematic=function() return {outputItemID=901,quantityMin=1,quantityMax=1,reagentSlotSchematics={
        {quantityRequired=6,reagents={{itemID=902}}},{quantityRequired=2,reagents={{itemID=903}}}}} end
}
function GetTradePlayerItemLink(i) if side[i] then return link(side[i][1]) end end
function GetTradeTargetItemLink(i) if other[i] then return link(other[i][1]) end end
local function tradeInfo(r)
    if r then return names[r[1]],1,r[2] end
end
function GetTradePlayerItemInfo(i) return tradeInfo(side[i]) end
function GetTradeTargetItemInfo(i) return tradeInfo(other[i]) end
function GetPlayerTradeMoney() return money end
function GetTargetTradeMoney() return receive end
local function launch()
    resetFrames()
    CreateFrame("Frame","TradeFrame",UIParent):Hide()
    local a=loadAddon("../AetherExchange/")
    emit("PLAYER_LOGIN")
    emit("PLAYER_ENTERING_WORLD")
    a.launcher:click()
    assert(a.window:IsShown() and a.V.page=="Home")
    a.launcher:click() assert(not a.window:IsShown())
    SlashCmdList.AETHEREXCHANGE("")
    return a
end
local A=launch()
local function click(s)
    local ok,b=pcall(button,s)
    if not ok then error(s.." missing on "..A.V.page..". Status: "..A.status.text,2) end
    b:click()
end
local function field(i)
    local count=0
    for _,entry in ipairs(A.V.active) do
        local w=entry[2]
        if entry[1]=="edit" then
            count=count+1
            if count==i then return w end
        end
    end
    error("Missing field "..i.." on "..A.V.page)
end
local function input(i,t)
    local f=field(i) f.text=t f:run("OnTextChanged",true)
end
local function expect(p)
    assert(A.V.page==p,"Expected "..p.." on "..A.V.page.." - "..A.status.text)
end
local function trade()
    TradeFrame:Show() emit("TRADE_SHOW") advance(.2)
    assert(not A.window:IsShown() and A.trade.panel:IsVisible())
    assert(A.trade.panel.x>TradeFrame:GetRight())
end
local function close()
    TradeFrame:Hide() emit("TRADE_CLOSED") advance(.2)
    assert(not A.trade.result and not A.trade.panel:IsShown() and not A.s.pin)
    SlashCmdList.AETHEREXCHANGE("")
    expect("Requests")
end
local function changed(event)
    emit(event)
    assert(not A.trade.result and A.trade.panel.rows[1].text=="" and not A.trade.panel.state.text:find("Matches"))
    advance(.03)
    return A.trade.result
end
local function mismatch(r,key)
    assert(r and r.state=="Mismatch" and table.concat(r.differences," "):find(key,1,true),key)
end
assert(A.key(link("901"))=="901")
assert(A.bags()["901"].count==1 and not A.bags()["904"])
assert(A.bags()["901:15"].count==1 and not A.resolve("9999"))
for _,label in ipairs({"Buy an item","Sell an item","Request craft","Open my shop"}) do assert(button(label)) end
click("Sell an item") expect("Bags")
input(1,"Dawnsteel Blade") field(1):run("OnEnterPressed") click("Choose")
assert(A.key(field(1).text)=="901" and field(2).focused)
field(2):run("OnTabPressed") assert(field(3).focused and field(3).selected)
IsShiftKeyDown=function() return true end
field(3):run("OnTabPressed") assert(field(2).focused)
IsShiftKeyDown=nil
input(3,"2s")
click("Quick guide") expect("Guide") click("Back to my task")
assert(field(3).text=="2s" and A.key(field(1).text)=="901")
assert(#A.V.data.mats==2 and A.V.data.recipe==42)
click("Remove") click("Remove")
input(4,"902") input(5,"2") field(5):run("OnEnterPressed")
click("+") assert(A.V.data.mats[1].qty==3)
click("-") assert(A.V.data.mats[1].qty==2)
input(4,"902") input(5,"3") click("Add material")
assert(#A.V.data.mats==1 and A.V.data.mats[1].qty==5)
click("Remove") assert(#A.V.data.mats==0)
click("Cancel") click("Browse") click("Private deal") click("Use target")
assert(A.V.data.seller=="Elara-Test" and not A.s.pin)
click("Cancel") click("Browse") click("Refresh market") click("Private deal") expect("Edit")
click("Cancel") assert(#A.s.localOffers==0)
print("PASS  First-use choices, bag shortcut, Tab, guide round trip, quantities, manual deal and target name")
click("Settings") click("Hide rim icon") assert(not A.launcher:IsShown())
click("X") SlashCmdList.AETHEREXCHANGE("") assert(A.window:IsShown())
SlashCmdList.AETHEREXCHANGE("reset") assert(A.launcher:IsShown())
click("Sell") click("New listing")
for _,e in ipairs(A.V.active) do if e[1]=="btn" and e[2].label.text=="Bags" and e[2].point[5]==-20 then e[2]:click() break end end
expect("Bags")
input(1,"Dawnsteel Blade") click("Search") click("Choose")
expect("Edit")
input(3,"25g")
click("Read recipe") click("Replace lines?")
assert(#A.V.data.mats==2)
click("Save private draft") expect("Stock")
local o=A.s.localOffers[1]
assert(o.status=="Draft" and o.recipe==42)
click("Audience   /   Private") click("Private") click("Use audience")
click("Keep local only")
local body=A.pack(o)
assert(A.decode(body,now) and not o.route)
click("Choose a buyer")
click("Use target") assert(field(1).text=="Elara-Test" and not o.buyer)
click("Add buyer") click("Choose") click("Confirm this hold")
assert(o.buyer=="Elara-Test" and o.status=="Held")
click("Pin seller terms")
assert(A.s.pin.selling)
side={{"901",1}} other={{"902",4},{"903",2},{"902",2},[7]={"904",1}} money=0 receive=250000
trade()
assert(A.trade.result.state=="Cannot verify" and #A.trade.result.differences==0 and A.trade.panel.head.text=="Manual checklist")
assert(A.trade.result.snapshot.get.slots[3].qty==2)
side[1]=nil
mismatch(changed("TRADE_PLAYER_ITEM_CHANGED"),"missing #901")
side[1]={"901",1}
assert(changed("TRADE_PLAYER_ITEM_CHANGED").state=="Cannot verify")
close()
assert(A.s.pending and A.income()==0 and not o.buyer)
click("Completed") expect("Restock")
assert(A.income()==250000 and o.status=="Completed")
click("Analytics") click("Sale history") click("Last sale materials") click("Prepare a new draft")
expect("Edit")
click("Cancel") click("Analytics") click("Sale history") click("Clear history") click("Confirm clear")
assert(#A.db.history==0)
print("PASS  TOC, launcher, settings, bag picker, recipe, local stock, hold, seller review, close, restock and clear")
user="Elara" partner="Dusty" AetherExchangeDB=nil A=launch()
assert(A.import(body)) click("Browse") expect("Find gear")
local a=A.search(link("901"))[1]
assert(a and a.seller=="Dusty-Test")
local b=A.copy(a) b.seller="Alt-Test" b.fee=200000 b.mats[1].qty=8
b=assert(A.import(A.pack(b))) A.refresh()
assert(#A.search("")==2 and A.search("")[1]==b)
input(1,"nothing here") click("Search") click("Show all offers")
assert(A.V.query=="")
print("PASS  Listing search, automatic price order and clear filter")
local c=A.copy(b) c.id=9 c.out.key="901:15" assert(A.import(A.pack(c)))
assert(A.search(link("901:15"))[1].out.key=="901:15")
A.V.showOffer(a)
click("Compare offers")
input(1,"Dawnsteel Blade") click("Search")
Auctionator={API={v1={GetAuctionPriceByItemID=function(name,id) assert(name=="AetherExchange" and id==902) return 10000 end}}}
A.V.go("Compare",{a=a,b=b,tab="Find gear",values={}})
assert(field(1).text=="1g")
input(1,"3g") click("Update prices") assert(A.s.prices["902"]==30000)
click("Choose A") assert(A.pin(a,false,A.bags()))
assert(not A.s.pin.selling)
side={{"902",6},{"903",2}} other={{"901",1}} money=250000 receive=0
trade()
assert(#A.trade.result.differences==0 and A.trade.result.state=="Cannot verify")
other[1]=nil
mismatch(changed("TRADE_TARGET_ITEM_CHANGED"),"missing #901")
other[1]={"904",1}
mismatch(changed("TRADE_TARGET_ITEM_CHANGED"),"unexpected item or variant #904")
other[1]={"901",1}
money=250001 mismatch(changed("TRADE_MONEY_CHANGED"),"1c extra")
money=250000 partner="Other" mismatch(changed("TRADE_ACCEPT_UPDATE"),"Other-Test")
partner="Dusty"
other[1][2]="SECRET"
assert(changed("TRADE_TARGET_ITEM_CHANGED").state=="Cannot verify")
close() click("Unresolved") assert(A.income()==0 and A.db.history[1].outcome=="Unresolved")
print("PASS  Exact variants, Auctionator estimates, custom prices, buyer review, changed trade, secret count, no inferred success")
click("Private deal")
input(1,link("901")) input(2,"1") input(3,"25g") input(4,"Dusty")
input(5,"902") input(6,"6") click("Add material")
click("Review private deal") click("Pin agreed terms")
click("Review") click("Counteroffer") input(3,"24g") click("Review private deal")
assert(not A.s.pin and A.V.data.o.rev==2)
click("Materials first?") click("Return to search")
click("Orders")
for _,entry in ipairs(A.V.active) do
    if entry[1]=="btn" and entry[2].label.text=="Details" then entry[2]:click() break end
end
assert(A.V.data.o.status=="Private" and A.V.data.o.fee==240000)
click("Pin agreed terms")
side={{"902",6}} other={{"901",1}} money=240000
trade()
assert(A.trade.result.state=="Cannot verify" and not A.trade.panel.state.text:find("Matches"))
emit("TRADE_REQUEST_CANCEL") TradeFrame:Hide() emit("TRADE_CLOSED")
assert(not A.trade.result and not A.s.pin)
SlashCmdList.AETHEREXCHANGE("") click("Cancelled")
assert(A.income()==0)
print("PASS  Private editor, counteroffer clears pin, separate handover, cancellation and manual-only review")
-- Inject an isolated fictional QA profile to exercise the positive UI path.
-- A real client profile must *never* be enabled by these tests.
function GetBuildInfo() return "isolated","fake","",16001 end
A.checkedProfiles["isolated/fake/16001/enUS"]=true
assert(A.reviewMode()=="Live comparison")
b.rev=4 b.fee=240000 b.seller="Dusty-Test" b.mats={{key="902",qty=6}}
local live=assert(A.import(A.pack(b)))
assert(A.pin(live,false,A.bags()))
trade()
assert(A.trade.panel.state.text=="Matches agreed terms")
other[1]=nil
emit("TRADE_TARGET_ITEM_CHANGED")
assert(not A.trade.result and not A.trade.panel.state.text:find("Matches") and A.trade.panel.rows[1].text=="")
advance(.02)
assert(A.trade.panel.state.text:find("Mismatch") and A.trade.panel.state.text:find("missing #901"))
other[1]={"901",1}
assert(changed("TRADE_TARGET_ITEM_CHANGED").state=="Matches agreed terms")
receive="SECRET"
assert(changed("TRADE_MONEY_CHANGED").state=="Cannot verify")
assert(A.trade.panel.head.text=="Manual checklist")
receive=0
assert(changed("TRADE_MONEY_CHANGED").state=="Matches agreed terms")
now=now+901
advance(.2)
assert(not A.s.pin and A.trade.panel.state.text:find("Terms changed"))
close() click("Unresolved")
assert(A.income()==0 and not A.s.pending)
print("PASS  Isolated QA profile: visible match -> event clears immediately -> missing blade -> secret money -> expired terms")
local d=A.copy(b) d.checked=now d.expires=now+900 d.rev=5
assert(A.pin(assert(A.import(A.pack(d))),false,A.bags()))
TradeFrame:Show() advance(.2)
assert(A.trade.panel:IsShown() and A.trade.panel.head.text=="Manual checklist")
TradeFrame:Hide() advance(.2)
assert(not A.trade.panel:IsShown() and not A.trade.result and A.s.pending)
print("PASS  Missing trade events force manual-only review and close without income")
assert(actions==0)
print("PASS  Full interface exercise: zero automatic chat, inventory or trade actions")
