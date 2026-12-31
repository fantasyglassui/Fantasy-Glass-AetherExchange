-- Separate global tables, independent frames and saved data. Route only
-- what the production manifest actually emits through C_ChatInfo.
local path="../AetherExchange/"
local now=1900000000
local peers,wire,history={},{},{}
local blocked=0
local function forbidden() blocked=blocked+1 error("Unexpected action") end
local function check(label)
    assert(blocked==0)
    print("PASS  "..label)
end
local function peer(name,group,guild,registration,setup)
    local e=setmetatable({},{__index=_G})
    e._G=e
    e.loadfile=function(f) return setfenv(assert(loadfile(f)),e) end
    local f=e.loadfile("Frames.lua")()
    e.name=name e.group=group e.guild=guild
    e.date=os.date
    e.GetServerTime=function() return now end
    e.GetBuildInfo=function() return "1.60.1","71619","",16001 end
    e.GetLocale=function() return "enUS" end
    e.UnitFullName=function(unit) return unit=="player" and name or e.target,"Test" end
    e.UnitIsPlayer=function() return e.target~=nil end
    e.GetMoney=function() return 500000 end
    e.IsInGuild=function() return e.guild end
    e.GetGuildInfo=function() return e.guild and (e.guildName or "Glass") end
    e.IsInGroup=function() return e.group~=nil end
    e.IsInRaid=function() return e.group=="RAID" end
    e.issecretvalue=function(n) return n=="SECRET" end
    for _,k in ipairs({"SendChatMessage","SendAddonMessage","AcceptTrade","CancelTrade","PickupContainerItem",
        "ClickTradeButton","SetTradeMoney","InitiateTrade","PickupTradeMoney","UseContainerItem"}) do e[k]=forbidden end
    e.filters={}
    e.ChatFrameUtil={AddMessageEventFilter=function(event,fn) e.filters[event]=fn end}
    e.ERR_CHAT_PLAYER_NOT_FOUND_S="No player named '%s' is currently playing."
    e.C_ChatInfo={
        RegisterAddonMessagePrefix=function(prefix) assert(prefix=="AetherEx2") return registration or 0 end,
        SendChatMessage=forbidden,
        SendAddonMessage=function(prefix,data,ch,to)
            if e.throttle then e.throttle=nil return 3 end
            if e.decline or (to and to==e.rejectTo) then e.rejects=(e.rejects or 0)+1 return 12 end
            if e.onSend then e.onSend(to) end
            assert(prefix=="AetherEx2" and #data<=215 and not data:find("[%c|]"))
            assert(ch=="WHISPER" and to and to~=e.name or ch=="GUILD" and e.guild or ch==e.group)
            local m={sender=e,prefix=prefix,data=data,ch=ch,to=to}
            history[#history+1]=m
            if not e.drop or not data:match(e.drop) then wire[#wire+1]=m end
            return 0
        end}
    local function link(k) return "|Hitem:"..k.."|h[Item "..k.."]|h" end
    e.C_Item={GetItemInfo=function(raw)
        local k=tostring(raw):gsub("^item:","")
        if e.missing==k then return end
        return "Item "..k,link(k),3,1,1,"Weapons","",20,"",12345,0,2
    end}
    e.bags={{"901",1},{"902",5},{"903",4}}
    e.C_Container={GetContainerNumSlots=function(i) return i==0 and #e.bags or 0 end,
        GetContainerItemInfo=function(_,i)
            local r=e.bags[i]
            return {isBound=false,isLocked=false,hyperlink=link(r[1]),stackCount=r[2]}
        end}
    e.C_TradeSkillUI={GetAllRecipeIDs=function() return {42} end,GetRecipeInfo=function() return {learned=true} end,
        GetRecipeSchematic=function() return {outputItemID=901,quantityMin=1,quantityMax=1,
            reagentSlotSchematics={{quantityRequired=6,reagents={{itemID=902}}}}} end}
    e.resetFrames()
    if setup then e.AetherExchangeDB={} setup(e) else e.AetherExchangeDB={realmOff=true} end
    e.CreateFrame("Frame","TradeFrame",e.UIParent):Hide()
    e.A=e.loadAddon(path)
    e.emit("PLAYER_LOGIN") e.emit("PLAYER_ENTERING_WORLD")
    e.A.open()
    e.click=function(label)
        for _,entry in ipairs(e.A.V.active) do
            if entry[1]=="btn" and entry[2].label.text==label and entry[2]:IsVisible() then entry[2]:click() return end
        end
        e.button(label):click()
    end
    e.input=function(i,v) local w=e.A.V.fields[i] w.text=v w:run("OnTextChanged",true) end
    peers[#peers+1]=e
    return e
end
local function deliver(m)
    for _,v in ipairs(peers) do
        if not v.mute and not m.sender.mute and (m.ch=="WHISPER" and v.name==m.to
            or m.ch=="GUILD" and v.guild or m.ch==v.group) then
            v.emit("CHAT_MSG_ADDON",m.prefix,m.data,m.ch,m.sender.raw or (m.sender.name.."-Test"))
        end
    end
end
local function run(seconds,reverse)
    for i=1,seconds*4 do
        if i%4==0 then now=now+1 end
        for _,v in ipairs(peers) do v.advance(.25) end
        while #wire>0 do deliver(table.remove(wire,reverse and #wire or 1)) end
    end
end
local function listing(s,scope,target,rows)
    local a=s.A
    local o=assert(a.save({seller=a.me(),fee=20300,out={key="901",qty=1},mats=rows or {{key="902",qty=6}}}))
    assert(a.net.list(o,scope,target))
    return o
end
local function fresh()
    peers={} wire={} history={}
end
local s=peer("Mira Moon","PARTY",true)
local b=peer("Buyer","PARTY",true)
local c=peer("Other","PARTY",false)
local outsider=peer("Outsider",nil,false)
local S,B,C=s.A,b.A,c.A
s.click("Sell an item") s.click("Choose")
assert(#S.V.data.mats==1 and S.V.data.mats[1].qty==6)
s.input(3,"2g 3s") s.click("Save private draft")
local lot=S.s.localOffers[1]
run(2)
assert(not next(B.s.inbox) and lot.status=="Draft")
s.click("List item")
run(2)
assert(#B.search("")==1 and #B.search("Mira Moon")==1 and #C.search("")==1 and #outsider.A.search("")==0)
assert(lot.fee==20300 and lot.route.GUILD and lot.route.PARTY)
local old=S.pack(lot)
local offer=B.search("901")[1]
assert(offer.live and offer.seller=="Mira Moon-Test" and offer.fee==20300)
local _,plan=B.capacity(offer,B.bags(),false)
assert(plan.lines[1].missing==1)
check("Isolated clients, private draft, recipe prefill, guild + party deduplication, two-part names and shortages")
b.click("Review") b.click("Request trade") c.click("Review") c.click("Request trade")
run(2)
assert(S.net.incoming()==2 and B.net.pending.received and C.net.pending.received)
s.click("Orders (2)")
local entry=S.s.waiting[lot.id][1]
assert(entry.name=="Buyer-Test")
local other=S.s.waiting[lot.id][2]
for _,item in ipairs(S.V.active) do if item[1]=="btn" and item[2].label.text=="Approve" then item[2]:click() break end end
run(3,true)
assert(lot.status=="Held" and lot.buyer=="Buyer-Test" and lot.ack and S.s.pin and B.s.pin and not C.s.pin)
assert(not S.net.approve(lot,other))
assert(not C.net.pending and not next(C.s.inbox) and S.pack(S.s.pin.terms)==B.pack(B.s.pin.terms))
assert(S.s.pin.terms.untilTime==B.s.pin.terms.untilTime and not B.net.pending)
for _,m in ipairs(history) do
    if m.ch~="WHISPER" then assert(not m.data:find("Buyer") and not m.data:find("Other") and m.data:match("^[BLX]")) end
end
check("Two buyers, one seller approval, private hold, rejection, automatic pins and identical countdowns")
run(85)
assert(lot.ack>now-25 and B.s.pin and S.s.pin)
b.click("Release") run(2)
assert(not S.s.pin and not B.s.pin and lot.status=="Needs review")
b.emit("CHAT_MSG_ADDON","AetherEx2",old,"PARTY","Mira Moon-Test")
assert(not next(B.s.inbox))
check("Lease renewal, buyer release and stale listing suppression")
fresh()
s=peer("Seller",nil,false) b=peer("Buyer",nil,false) c=peer("Other",nil,false)
S,B,C=s.A,b.A,c.A
s.target="Buyer"
s.click("Sell an item") s.click("Choose") s.click("Save private draft")
s.click("List item") s.click("Use target") s.click("Use audience") s.click("List item")
run(2)
lot=S.s.localOffers[1]
assert(lot.recipient=="Buyer-Test" and #B.search("")==1 and not next(C.s.inbox))
assert(#history==2 and history[1].ch=="WHISPER" and history[1].to=="Buyer" and lot.delivered and history[2].to=="Seller")
local msg=history[1].data
c.emit("CHAT_MSG_ADDON","AetherEx2",msg,"WHISPER","Impostor-Test")
c.emit("CHAT_MSG_ADDON","AetherEx2",msg,"WHISPER","SECRET")
c.emit("CHAT_MSG_ADDON","AetherEx2",msg,"CHANNEL","Seller-Test")
c.emit("CHAT_MSG_ADDON","Different",msg,"WHISPER","Seller-Test")
c.emit("CHAT_MSG_ADDON","AetherEx2",msg.." |T:bad|t","WHISPER","Seller-Test")
assert(not next(C.s.inbox))
s.emit("CHAT_MSG_ADDON","AetherEx2","R 11 "..msg,"WHISPER","Other")
s.emit("CHAT_MSG_ADDON","AetherEx2","R 11 "..msg:gsub(" 0 1x901"," 9 1x901"),"WHISPER","Buyer")
assert(S.net.incoming()==0)
check("Direct target sharing, sender binding, wrong recipient, changed fee, secret values and unsupported channels")
b.click("Review") b.click("Request trade") run(2)
assert(S.net.incoming()==1)
b.click("Cancel") run(2)
assert(not B.net.pending and S.net.incoming()==0)
b.click("Browse") b.click("Review") b.click("Request trade") run(2)
s.click("Orders (1)") s.click("Decline") run(2)
assert(not B.net.pending and not S.s.pin and not B.s.pin)
b.click("Browse") b.click("Review") b.click("Request trade") run(2)
s.bags[1][2]=2 s.emit("BAG_UPDATE_DELAYED") run(2)
assert(lot.status=="Needs review" and not B.net.pending and not next(B.s.inbox))
check("Cancel, decline, new request and immediate withdrawal when bag stock changes")
fresh()
s=peer("Crafter","RAID",false) b=peer("Buyer","RAID",false)
S,B=s.A,b.A
local rows={}
for i=1,5 do rows[i]={key=S.key(tostring(910+i)..string.rep(":12345",14)),qty=1} end
s.throttle=true
lot=listing(s,"Group",nil,rows)
run(1)
assert(#B.search("")==0 and S.net.retry)
run(4,true)
assert(#B.search("")==1 and #B.search("")[1].mats==5 and S.pack(lot)==B.pack(B.search("")[1]))
local count=0
for _,m in ipairs(history) do if m.data:match("^P ") then count=count+1 assert(m.ch=="RAID") end end
assert(count>=3)
b.click("Review") b.click("Request trade") run(4,true)
assert(S.net.incoming()==1)
s.click("Orders (1)") s.click("Approve") run(4,true)
assert(lot.ack and B.s.pin and S.s.pin)
check("Raid, throttling, reversed multipart listing, exact request and long hold delivery")
s.TradeFrame:Show() s.emit("TRADE_SHOW") b.TradeFrame:Show() b.emit("TRADE_SHOW")
assert(S.trade.panel:IsShown() and B.trade.panel:IsShown())
S.release(lot) run(1)
assert(not S.s.pin and not B.s.pin and B.trade.invalid and B.trade.result.state~="Matches agreed terms")
s.TradeFrame:Hide() b.TradeFrame:Hide() s.emit("TRADE_CLOSED") b.emit("TRADE_CLOSED")
assert(S.income()==0 and B.income()==0 and S.s.pending and B.s.pending)
check("Withdrawal during native trade invalidates both reviews without inferring success")
fresh()
s=peer("Seller","PARTY",false) b=peer("Buyer","PARTY",false)
S,B=s.A,b.A
lot=listing(s,"Group") run(2)
s.drop="^Q " b.click("Review") b.click("Request trade") run(4)
assert(not B.net.pending.received and S.net.incoming()==1)
s.drop=nil run(6)
assert(B.net.pending.received and S.net.incoming()==1)
s.drop="^H " s.click("Orders (1)") s.click("Approve") run(3)
assert(not lot.ack and not B.s.pin and not next(B.s.inbox))
s.drop=nil run(6)
assert(lot.ack and B.s.pin)
check("Lost request receipt and lost hold recover without duplicate requests or false confirmations")
s.mute=true run(60)
assert(not S.s.pin and not B.s.pin and lot.status=="Needs review")
check("Dropped connection expires buyer and seller reservations automatically")
fresh()
s=peer("Seller",nil,true) S=s.A
lot=listing(s,"Guild") run(12)
b=peer("Newcomer",nil,true) B=b.A b.missing="902"
run(2) assert(not next(B.s.inbox))
b.missing=nil run(4)
assert(#B.search("")==1)
b.click("Settings") b.click("Pause market") run(2)
assert(B.db.offline and not next(B.s.inbox))
run(50)
assert(not next(B.s.inbox))
b.click("Resume market") run(12)
assert(#B.search("")==1)
s.mute=true run(107)
assert(#B.search("")==0)
check("Late guild discovery, item cache retry, pause, resume and stale seller expiry")
fresh()
s=peer("Seller",nil,true) b=peer("Buyer",nil,true)
S,B=s.A,b.A
lot=listing(s,"Guild") run(2)
b.decline=true b.click("Review") b.click("Request trade") run(26)
assert(b.rejects==1 and not B.net.pending and not B.s.pin and not S.s.pin and S.net.incoming()==0)
b.decline=nil
b.click("Browse") b.click("Review") b.click("Request trade") run(2)
s.click("Orders (1)") s.click("Approve") run(2)
assert(B.s.pin and S.s.pin)
run(303)
assert(not S.s.pin and not B.s.pin and lot.status=="Needs review")
run(1)
assert(S.income()==0 and #S.db.history==0 and not S.db.drafts[1].buyer and not S.db.drafts[1].route)
check("Offline rejection, successful manual retry, five-minute cap and no persisted partner or active route")
fresh()
local failed=peer("Offline","PARTY",true,3)
run(2)
assert(not failed.A.net.active() and #history==0)
failed.click("Private deal") assert(failed.A.V.page=="Edit")
check("Registration refused leaves local deals available. No automatic chat or transaction actions")

fresh()
s=peer("Seller",nil,true) b=peer("Buyer",nil,true)
S,B=s.A,b.A
lot=listing(s,"Guild") run(2)
s.click("X") b.click("Review") b.click("Request trade") run(2)
assert(S.net.bell and S.net.bell:IsShown() and not S.window:IsShown())
local req
for _,m in ipairs(history) do if m.data:match("^R ") then req=m end end
b.click("Cancel") run(2)
deliver(req) run(2)
assert(S.net.incoming()==0 and not S.s.pin and not B.net.pending)
s.A.open() run(1) assert(not S.net.bell:IsShown())
local conflict=S.copy(lot) conflict.fee=conflict.fee+1
b.emit("CHAT_MSG_ADDON","AetherEx2",S.pack(conflict),"GUILD","Seller-Test")
assert(not next(B.s.inbox))
b.emit("CHAT_MSG_ADDON","AetherEx2",S.pack(lot),"GUILD","Seller-Test")
assert(not next(B.s.inbox))
check("Quiet outside-window notification, cancelled request replay and conflicting revision suppression")
fresh()
s=peer("Seller",nil,true) b=peer("Buyer",nil,true)
S,B=s.A,b.A
s.bags[1][2]=4 s.click("Sell an item") s.click("Choose")
s.input(2,"2") S.V.fields[2]:run("OnTabPressed")
assert(S.V.data.mats[1].qty==12 and S.V.fields[3].focused)
s.input(3,"4g") s.click("Save private draft") s.click("List item") run(2)
lot=S.s.localOffers[1]
assert(B.search("")[1].mats[1].qty==12)
b.click("Review") b.click("Request trade") run(2) s.click("Orders (1)") s.click("Approve") run(2)
assert(S.s.pin and B.s.pin and lot.ack)
local function inspect(e,role)
    local function link(k) return "|Hitem:"..k.."|h[Item "..k.."]|h" end
    local item=role and "901" or "902"
    local other=role and "902" or "901"
    e.target=role and "Buyer" or "Seller"
    e.GetTradePlayerItemLink=function(i) if i==1 then return link(item) end end
    e.GetTradeTargetItemLink=function(i) if i==1 then return link(other) end end
    e.GetTradePlayerItemInfo=function(i) if i==1 then return item,1,role and 2 or 12 end end
    e.GetTradeTargetItemInfo=function(i) if i==1 then return other,1,role and 12 or 2 end end
    e.GetPlayerTradeMoney=function() return role and 0 or 40000 end
    e.GetTargetTradeMoney=function() return role and 40000 or 0 end
    e.TradeFrame:Show() e.emit("TRADE_SHOW")
    assert(e.A.trade.panel:IsShown() and #e.A.trade.result.differences==0)
    assert(e.A.trade.panel.head.text=="Manual checklist")
end
inspect(s,true) inspect(b,false)
s.TradeFrame:Hide() b.TradeFrame:Hide() s.emit("TRADE_CLOSED") b.emit("TRADE_CLOSED")
run(1)
assert(S.s.pending and B.s.pending and S.income()==0)
S.open() B.open()
s.click("Completed") b.click("Completed")
assert(S.income()==40000 and B.income()==0 and S.V.page=="Restock" and lot.status=="Completed")
assert(not next(B.s.inbox) and #S.db.drafts==0 and #S.db.history==1)
check("Recipe rescale, both native checklists, explicit completion, single seller income and restock")
fresh()
s=peer("Maker","PARTY",true) b=peer("Buyer","PARTY",true)
S,B=s.A,b.A
lot=listing(s,"Group") run(2)
local original=S.pack(lot)
local d=S.copy(lot) d.fee=27700
assert(S.save(d,lot))
assert(S.net.list(lot,"Guild"))
run(2,true)
local updated=B.search("")[1]
assert(updated.fee==27700 and updated.rev==lot.rev)
b.emit("CHAT_MSG_ADDON","AetherEx2",original,"PARTY","Maker-Test")
assert(B.search("")[1]==updated)
S.withdraw(lot) run(1) assert(not next(B.s.inbox))
assert(not S.net.list(lot,"Group"))
check("Edited terms, out-of-order old withdrawal, stale replay and explicit delisting")

-- Realm-enabled clients use the same simulated WoW frames and actual
-- transport as the preceding 2.0 regression cases.
local function realmClient(name,opts)
    opts=opts or {}
    return peer(name,opts.group,opts.guild,nil,function(e)
        e.realm=opts.realm or "Test"
        e.raw=opts.raw or name.."-"..e.realm
        e.joined=opts.prejoined
        e.joins=0 e.leaves=0 e.selected=1 e.polls=0 e.called=0
        e.visible=opts.visible
        e.GetNormalizedRealmName=function() return e.realm end
        if opts.split then
            e.UnitName=function(unit)
                if unit=="player" then return name:match("^(%a+) (%a+)$") end
            end
            e.UnitFullName=e.UnitName
        end
        e.GetChannelName=function(k)
            if k=="AetherXNet" and e.joined then return 6,"AetherXNet" end
            return 0
        end
        e.JoinTemporaryChannel=function(k)
            assert(k=="AetherXNet") e.joins=e.joins+1
            if opts.noSlot then return false end
            e.joined=true return true
        end
        e.LeaveChannelByName=function(k)
            assert(k=="AetherXNet") e.leaves=e.leaves+1 e.joined=false
        end
        e.GetNumDisplayChannels=function() return 9 end
        e.GetChannelDisplayInfo=function(index)
            if index==9 and e.joined then
                if opts.noCount then return "AetherXNet",false,false,6 end
                return "AetherXNet",false,false,6,#(e.visible or peers)
            end
            return "General",false,false,1,800
        end
        e.GetSelectedDisplayChannel=function() return e.selected end
        e.SetSelectedDisplayChannel=function(n) e.selected=n end
        e.C_ChatInfo.GetChannelRosterInfo=function(index,j)
            if index~=9 or not e.joined then e.called=e.called+1 error("wrong channel") end
            e.polls=e.polls+1
            if opts.empty or (opts.delayed and e.selected~=9) then return end
            if e.visible then return e.visible[j] end
            local v=peers[j]
            if v and v.joined then return v.raw end
        end
        e.ListChannelByName=function(k)
            assert(k=="AetherXNet" and e.hardware,"list requested outside a button click")
            e.listCalls=(e.listCalls or 0)+1
        end
        e.C_ChatInfo.InChatMessagingLockdown=function() return e.locked end
    end)
end
local function quiet()
    for _,p in ipairs(peers) do
        assert(not p.A.net.realm.reported and p.called==0)
        assert(p.A.net.error~="Couldn't read a market update. Refresh to retry.")
    end
end
fresh()
s=realmClient("Amber Mist",{split=true,raw="Amber Mist"})
b=realmClient("Birch",{raw="Birch"})
c=realmClient("Cedar")
outsider=realmClient("Distant",{realm="Elsewhere"})
S,B,C=s.A,b.A,c.A
assert(S.me()=="Amber Mist-Test" and B.net.defaultAudience()=="Realm")
run(9)
quiet()
assert(s.joins==1 and s.polls>0 and B.net.realm.count()==2 and S.net.realm.count()==2)
assert(outsider.A.net.realm.count()==0)
s.click("Sell an item") s.click("Choose") s.input(3,"3g")
s.click("Save private draft")
assert(S.V.data.scope=="Realm")
s.click("Audience   /   Realm") assert(S.V.page=="Audience") s.click("Use audience")
run(2)
assert(not next(B.s.inbox))
s.click("List item") run(5)
lot=S.s.localOffers[1]
assert(lot.route.REALM and lot.audience=="Realm" and not lot.recipient)
assert(#B.search("")==1 and #C.search("")==1 and #outsider.A.search("")==0)
assert(B.search("")[1].channel=="REALM" and B.search("")[1].fee==30000)
b.click("Network") assert(B.V.page=="Network")
local n,m=B.net.realm.count()
assert(n==2 and m==1)
b.click("Back")
check("Realm default, split surnames, display index 9 vs slot 6, three unguilded players, other realm excluded")
local late=realmClient("Dawn")
run(9,true)
assert(#late.A.search("")==1 and late.A.net.realm.count()==3)
for _,msg in ipairs(history) do
    assert(msg.ch=="WHISPER" and msg.to~="Distant")
    assert(not msg.data:find("Buyer",1,true))
end
check("Late login collects existing seller listings from the source without a guild or group")
b.click("Review") b.click("Request trade") c.click("Review") c.click("Request trade")
run(3)
assert(S.net.incoming()==2)
s.click("Orders (2)") s.click("Approve") run(4,true)
assert(lot.buyer=="Birch-Test" and B.s.pin and S.s.pin and not C.s.pin and lot.ack)
assert(not next(C.s.inbox) and not next(late.A.s.inbox) and not C.net.pending)
assert(B.pack(B.s.pin.terms)==S.pack(S.s.pin.terms))
for _,msg in ipairs(history) do
    if msg.data:match("^H ") or msg.data:match("^K ") then assert(msg.to=="Birch" or msg.to=="Amber Mist") end
end
quiet()
check("Realm competition, synchronized terms, private acknowledgements and de-listing for bystanders")
b.click("Release") run(2)
assert(not S.s.pin and not B.s.pin)
assert(S.net.list(lot,"Realm")) run(4)
local oldMeta,oldItem
for _,msg in ipairs(history) do
    if msg.sender==s and msg.to=="Birch" then
        if msg.data:match("^ZS ") then oldMeta=msg end
        if msg.data:match("^ZL ") then oldItem=msg end
    end
end
assert(oldMeta and oldItem)
local edited=S.copy(lot) edited.fee=48000
assert(S.save(edited,lot)) assert(S.net.list(lot,"Realm"))
run(6)
assert(#B.search("")==1 and B.search("")[1].fee==48000)
deliver(oldMeta) deliver(oldItem)
assert(B.search("")[1].fee==48000)
S.withdraw(lot) run(3)
deliver(oldMeta) deliver(oldItem) run(2)
assert(not next(B.s.inbox))
check("Newer Realm prices replace older terms and stale updates cannot restore withdrawn stock")
fresh()
s=realmClient("Seller",{guild=true})
b=realmClient("Buyer")
c=realmClient("Other",{guild=true})
S,B,C=s.A,b.A,c.A
run(9)
lot=listing(s,"Guild") run(6)
assert(#C.search("")==1 and #B.search("")==0 and S.net.defaultAudience()=="Realm")
S.withdraw(lot) run(2)
lot=listing(s,"One player","Buyer") run(4)
assert(#C.search("")==0 and #B.search("")==1 and B.search("")[1].channel=="WHISPER")
S.withdraw(lot) run(2)
lot=listing(s,"Private") run(2)
assert(not next(C.s.inbox) and not next(B.s.inbox))
assert(not S.db.drafts[1].route)
check("Guild, direct and private scopes never leak into the Realm catalogue")
fresh()
s=realmClient("Seller",{visible={"Buyer","Silent","SECRET","Distant-Another"}})
b=realmClient("Buyer",{visible={"Seller"}})
S,B=s.A,b.A
run(10)
assert(S.net.realm.count()==1 and B.net.realm.count()==1)
local rows={}
for i=1,4 do rows[i]={key=S.key(tostring(910+i)..string.rep(":12345",14)),qty=1} end
s.drop="^P " lot=listing(s,"Realm",nil,rows) run(6)
assert(not next(B.s.inbox))
s.drop=nil run(16,true)
assert(#B.search("")==1 and B.pack(B.search("")[1])==S.pack(lot))
local before=#history
run(52)
for i=before+1,#history do assert(not history[i].data:match("^P "),"resent idle listing") end
s.mute=true run(108)
assert(#B.search("")==0)
run(52)
assert(B.net.realm.count()==0)
quiet()
check("No phantom peers, dropped multipart recovery, unchanged listing suppression, offline expiry")
fresh()
s=realmClient("Seller",{prejoined=true}) b=realmClient("Buyer")
S,B=s.A,b.A
run(9)
lot=listing(s,"Realm") run(4)
assert(not S.net.realm.toggle() and not S.net.pause())
b.click("Network") b.click("Turn off Realm") run(3)
assert(B.db.realmOff and b.leaves==1 and not next(B.s.inbox) and B.net.realm.count()==0)
b.click("Enable Realm") run(14)
assert(b.joins==2 and #B.search("")==1)
S.withdraw(lot) run(2)
assert(S.net.pause()) run(2)
assert(s.joins==0 and s.leaves==0 and s.joined and S.db.offline)
check("Character control, leave only an owned channel, rejoin and preserve a preexisting channel")
fresh()
s=realmClient("Anvil",{noSlot=true,guild=true})
b=realmClient("Smith",{noSlot=true,guild=true})
S,B=s.A,b.A
lot=listing(s,"Realm") run(9)
assert(s.joins==1 and not s.joined and B.net.realm.count()==1 and #B.search("")==1)
for _,msg in ipairs(history) do if msg.ch=="GUILD" then assert(msg.data=="B" or msg.data:match("^ZH %d+$")) end end
check("No available directory slot uses same-realm guild introductions with only private listing transfer")
fresh()
s=realmClient("Alice",{empty=true})
b=realmClient("Barry",{empty=true})
S,B=s.A,b.A
lot=listing(s,"Realm") run(8)
assert(not s.listCalls and not b.listCalls and B.net.realm.count()==0)
b.hardware=true b.click("Refresh market") b.hardware=false
assert(b.listCalls==1)
b.emit("CHAT_MSG_CHANNEL_LIST","Wrong",nil,nil,"General",nil,nil,nil,1,"General")
b.emit("CHAT_MSG_CHANNEL_LIST","*Alice, Barry",nil,nil,"6. AetherXNet",nil,nil,nil,6,"AetherXNet")
run(7)
assert(B.net.realm.count()==1 and #B.search("")==1 and b.selected==1)
for _,msg in ipairs(history) do assert(msg.to~="Wrong") end
check("Button-only roster fallback, wrong-channel exclusion and restored channel selection")
fresh()
s=realmClient("Solo",{delayed=true})
b=realmClient("Guest",{delayed=true})
s.locked=true b.locked=true
run(4)
assert(s.joins==0 and b.joins==0 and #history==0)
s.locked=false b.locked=false
run(25)
assert(s.selected==1 and b.selected==1 and s.A.net.realm.count()==1)
local T=s.A
local fake=T.pack(listing(s,"Realm"))
b.emit("CHAT_MSG_ADDON","AetherEx2","ZL "..fake,"WHISPER","Other-Test")
b.emit("CHAT_MSG_ADDON","AetherEx2","ZS 1234 1:1","GUILD","Solo-Test")
b.emit("CHAT_MSG_ADDON","AetherEx2","ZA 9 223 -","WHISPER","Unknown-Test")
b.emit("CHAT_MSG_ADDON","AetherEx2","ZH 90","WHISPER","Other-Elsewhere")
assert(not next(b.A.s.inbox) and b.A.net.realm.count()==1)
quiet()
check("Restricted joining deferred, delayed roster, unrequested offers and unconfirmed senders ignored")

fresh()
s=realmClient("Fir",{noCount=true,visible={"Fir","Silent","Kite"}})
b=realmClient("Kite",{empty=true})
lot=listing(s,"Realm")
run(12)
assert(s.polls>=3 and s.called==0 and s.A.net.realm.count()==1 and #b.A.search("")==1)
s.A.withdraw(lot) run(3)
assert(#b.A.search("")==0)
quiet()
check("One-sided discovery with a missing roster count still reaches a later member and withdraws the listing")

-- The chat filter and the system event can run in either order.
local function system(e,text,id,first)
    local f=assert(e.filters.CHAT_MSG_SYSTEM)
    local function visibleFilter()
        return f(nil,"CHAT_MSG_SYSTEM",text,nil,nil,nil,nil,nil,nil,nil,nil,nil,id)
    end
    local before
    if first then before=visibleFilter() end
    e.emit("CHAT_MSG_SYSTEM",text,nil,nil,nil,nil,nil,nil,nil,nil,nil,id)
    local after=visibleFilter()
    if first then assert(before==after,"filter changed with dispatch order") end
    return after
end
local function missing(name)
    return "No player named '"..name.."' is currently playing."
end
fresh()
s=realmClient("Dusk",{visible={"Dusk","Former Player"}})
S=s.A
assert(not system(s,missing("Former Player"),30,true))
run(4)
assert(#history==1 and history[1].to=="Former Player")
assert(not system(s,"SECRET",31,true))
assert(not system(s,missing("Former"),32,true))
assert(not system(s,missing("Former Player-Elsewhere"),33,true))
assert(not system(s,"Other notice. "..missing("Former Player"),34,true))
assert(not S.net.blocked("Former Player-Test"))
assert(system(s,missing("Former Player"),35,true))
assert(S.net.blocked("Former Player-Test"))
assert(not system(s,missing("Former Player"),36,true),"hid a second error without a send")
run(30)
s.hardware=true s.click("Refresh market") s.hardware=false
run(500)
assert(#history==1 and S.net.realm.count()==0)
assert(not system(s,missing("Former Player"),37,true))
quiet()
check("Stale directory over 530 seconds, one failed probe, exact two-part name, both chat windows and unrelated messages")
b=realmClient("Former Player")
B=b.A
lot=listing(b,"Realm")
run(10)
assert(S.net.realm.count()==1 and B.net.realm.count()==1 and #S.search("")==1)
assert(not S.net.blocked(B.me()))
assert(not system(s,missing("Former Player"),38,true))
quiet()
check("Fresh hello from a returning player reconnects and fetches current Realm stock")

fresh()
s=peer("Local",nil,false)
S=s.A
s.ERR_CHAT_PLAYER_NOT_FOUND_S="Absent [%1$s]."
assert(S.net.direct("Red Fox-Elsewhere","X 1 1"))
run(1)
assert(not system(s,"Absent [Red Fox].",41,true))
assert(not system(s,"Absent [Red Fox-Elsewhere]!",42,true))
assert(system(s,"Absent [Red Fox-Elsewhere].",43,false))
assert(S.net.blocked("Red Fox-Elsewhere") and not S.net.blocked("Red Fox-Test"))
assert(S.net.direct("Red Fox-Test","X 2 1"))
run(6)
assert(not system(s,"Absent [Red Fox].",44,true))
assert(not S.net.blocked("Red Fox-Test"))
check("Localized numbered placeholder, punctuation, cross-realm names and a late manual error remain distinct")

fresh()
s=realmClient("Local",{visible={"Local","Former Player","Silent"}})
S=s.A
s.rejectTo="Former Player"
run(20)
assert(S.net.blocked("Former Player-Test") and s.rejects==1)
assert(S.net.realm.toggle()) run(2) assert(S.net.realm.toggle())
history={}
run(320)
assert(s.rejects==1 and #history==2)
for _,m in ipairs(history) do assert(m.to=="Silent") end
quiet()
check("Immediate offline return survives refresh and toggle, and an entirely silent entry gets only two probes")

fresh()
s=peer("Maker",nil,false)
S=s.A
local large={}
for i=1,5 do large[i]={key=S.key(tostring(910+i)..string.rep(":12345",14)),qty=1} end
lot=listing(s,"One player","Former Player",large)
assert(#S.net.queue>=3)
assert(S.net.send("WHISPER","Another-Test","X 2 1"))
s.onSend=function(to)
    if to=="Former Player" then assert(system(s,missing(to),55,false)) end
end
run(3)
assert(lot.status=="Needs review" and not lot.route and not lot.delivered)
assert(#history==2 and history[1].to=="Former Player" and history[2].to=="Another")
assert(not S.net.list(lot,"One player","Former Player"))
run(60)
assert(#history==2 and #S.net.queue==0 and #S.db.drafts==1 and S.income()==0)
check("Synchronous failure drops remaining parts, preserves the draft and delivers the next recipient's packet")

fresh()
s=realmClient("Seller") b=realmClient("Buyer")
S,B=s.A,b.A
lot=listing(s,"Realm") run(10)
b.click("Review") b.click("Request trade") run(3)
s.click("Orders (1)") s.click("Approve") run(4)
assert(S.s.pin and B.s.pin and lot.ack)
s.rejectTo="Buyer"
run(21)
assert(s.rejects==1 and not S.s.pin and lot.status=="Needs review" and S.net.realm.count()==0)
run(41)
assert(not B.s.pin and not B.net.pending and s.rejects==1)
assert(S.income()==0 and #S.db.history==0 and #B.db.history==0)
quiet()
check("Offline buyer stops hold renewals, clears the review and never implies a completed sale")

fresh()
s=realmClient("Maker",{visible={"Maker","Former Player"}})
S=s.A
local attempts=0
s.C_ChatInfo.SendAddonMessage=function(_,_,ch,to)
    assert(ch=="WHISPER" and to=="Former Player")
    attempts=attempts+1
    return 9
end
run(4)
assert(system(s,missing("Former Player"),67,false))
run(120)
assert(attempts==1 and S.net.blocked("Former Player-Test"))
quiet()
check("Deferred system explanation stops Realm delivery after a generic send error")

-- 3.0 workflows use the actual buttons, delivery queue and saved variables.
local function has(e,label)
    for _,pair in ipairs(e.A.V.active) do
        if pair[1]=="btn" and pair[2].label.text==label and pair[2]:IsVisible() then return true end
    end
end
local function capturePage(name,e) if shot then shot(name,e) end end
local function expectPage(e,page)
    assert(e.A.V.page==page,e.A.V.page.." expected "..page.." / "..e.A.status.text)
end
fresh()
s=realmClient("Gold Leaf") b=realmClient("Silver") c=realmClient("Opal")
S,B,C=s.A,b.A,c.A
run(8)
expectPage(s,"Home")
for _,key in ipairs({"Home","Find gear","My stock","Requests","Favourites","Analytics","Settings"}) do assert(S.V.tabs[key]) end
capturePage("HomeEmpty",s)
b.click("New order") expectPage(b,"Edit")
b.input(1,"901") b.input(2,"1") b.input(3,"5g")
b.input(4,"902") b.input(5,"6") b.click("Add material")
capturePage("NewOrder",b)
b.click("Post Realm order") expectPage(b,"Board")
assert(B.commissions.active() and not B.net.pause() and not B.net.realm.toggle())
local post=select(2,next(B.s.posts))
assert(post.out.key=="901" and post.mats[1].qty==6 and post.fee==50000)
assert(not B.commissions.post(post.out,post.mats,0))
run(8,true)
quiet()
assert(#S.keys(S.s.orders)==1 and #C.keys(C.s.orders)==1 and #S.search("")==0)
assert(not next(B.s.orders) and not next(S.s.inbox))
s.click("Orders") s.click("Crafting orders")
capturePage("Board",s)
s.click("View order") expectPage(s,"Commission")
capturePage("OrderView",s)
s.click("Add to materials")
assert(S.combined().lines[1].missing==1)
local pairId="second"
S.basket(pairId,{out={key="903",qty=1},mats={{key="902",qty=3}}})
assert(S.combined().lines[1].missing==4 and S.combined().lines[1].row.qty==9)
s.click("Home") s.click("Materials")
capturePage("Shopping",s)
s.click("Saved lots (2)") s.click("Remove")
assert(#S.keys(S.s.materials)==1)
s.click("Clear list") s.click("Confirm clear") assert(not next(S.s.materials))
check("Seven-tab Home, buyer post, duplicate safeguards, order discovery and combined shortages count bags once")
s.click("Orders") s.click("Crafting orders") s.click("View order")
s.bags[1][2]=0 s.click("Offer finished item") expectPage(s,"Commission")
assert(#S.s.localOffers==0)
s.bags[1][2]=1 s.click("Offer finished item") expectPage(s,"Stock")
run(3)
assert(#B.search("")==1 and #C.search("")==0 and #B.db.quotes==0)
assert(B.search("")[1].channel=="WHISPER" and S.s.localOffers[1].delivered)
b.click("View order") b.click("Review matches") capturePage("Matches",b)
b.click("Review") b.click("Request trade") run(3)
s.click("Orders (1)") s.click("Approve") run(6,true)
assert(S.s.pin and B.s.pin and not B.commissions.active())
assert(not next(C.s.orders) and not next(S.s.orders) and not C.s.pin)
assert(S.pack(S.s.pin.terms)==B.pack(B.s.pin.terms))
b.click("Release") run(3)
assert(not S.s.pin and not B.s.pin and #B.db.history==0)
quiet()
check("Order response requires finished goods, stays direct, reserves identical terms and closes the buyer post")
fresh()
s=realmClient("Gold Leaf") b=realmClient("Silver")
S,B=s.A,b.A
run(7)
local ord=assert(S.commissions.post({key="903",qty=2},{},1000))
s.drop="^ZO " run(5)
assert(not next(B.s.orders))
s.drop=nil run(17)
local copy=assert(B.s.orders[S.ref(ord)])
local stale
for _,v in ipairs(history) do if v.data:match("^ZO ") then stale=v end end
assert(stale)
local lateUser=realmClient("Garnet") run(10)
assert(next(lateUser.A.s.orders))
S.commissions.close(ord) run(4)
deliver(stale) run(3)
assert(not next(B.s.orders) and not next(lateUser.A.s.orders))
assert(not B.commissions.respond(copy))
b.emit("CHAT_MSG_ADDON","AetherEx2","ZB 99 99,0,1 555","WHISPER","Gold Leaf-Test")
b.emit("CHAT_MSG_ADDON","AetherEx2",stale.data,"WHISPER","Garnet-Test")
assert(not next(B.s.orders) and not next(B.s.profiles))
quiet()
check("Order retries, late arrivals, cancellation and rejection of forged or delayed orders")
fresh()
s=realmClient("Smith") b=realmClient("Buyer")
S,B=s.A,b.A
run(8)
s.click("Sell") s.click("My profile")
s.click("Unspecified") s.click("Alchemy") s.click("General") s.click("Profile private")
capturePage("MyProfile",s)
s.click("Save profile")
assert(S.db.profile.share and S.db.profile[1]==3 and S.db.profile[3]==2)
b.click("Favourites") b.input(1,"901") b.click("Watch item")
assert(B.db.watch["901"])
b.click("X")
lot=listing(s,"Realm")
run(6)
assert(B.net.bell and B.net.bell:IsShown() and #B.s.notices==1 and #B.db.quotes==1)
assert(B.s.notices[1].text:match("Favourite"))
assert(B.facts("Smith-Test")[1]==3 and B.facts("Smith-Test")[3]==2)
B.open() b.click("Home") capturePage("HomeStock",b)
b.click("Favourites") capturePage("Favourites",b)
b.click("Find") b.click("Review") b.click("Seller profile")
capturePage("Seller",b)
b.click("Save seller") assert(B.db.sellers["smith-test"]=="Smith-Test")
b.click("Favourites") b.click("Sellers") b.click("Profile") b.click("Review")
expectPage(b,"Details")
b.click("Unwatch") assert(not B.db.watch["901"] and B.favourite(B.search("")[1]))
b.click("Settings") b.click("Notifications") capturePage("Notifications",b)
b.click("On") assert(B.db.alerts.favourite==false)
b.click("Back") b.click("Appearance") b.click("85%") assert(B.db.zoom==85)
b.click("Back") b.click("Network") b.click("Smart traffic") assert(B.db.regular)
b.click("Standard traffic") assert(not B.db.regular)
run(122)
assert(#B.db.quotes==1 and #B.s.notices==1 and B.net.realm.count()==1)
quiet()
check("Opt-in seller profile, favourite item and seller alerts, no duplicate quotes, zoom and traffic controls")
b.click("Browse") b.click("Filters")
b.click("All categories") b.click("Any quality") b.click("Poor") b.click("Common") b.click("Uncommon")
b.click("Any profession") b.click("Alchemy")
b.click("Any materials") b.click("Fee only")
b.click("All listings") b.input(1,"2g") b.input(2,"3g") b.input(3,"902")
capturePage("Filters",b)
b.click("Apply filters")
assert(#B.filtered("")==1)
local f=B.s.filters
for k,v in pairs({kind=3,job=4,quality=3,reagent="904",min=30000,max=20000,mats=2}) do
    local old=f[k] f[k]=v assert(#B.filtered("")==0,k) f[k]=old
end
b.click("Filters active") b.click("Reset filters")
b.click("Review")
b.Auctionator={API={v1={GetAuctionPriceByItemID=function(who,id)
    assert(who=="AetherExchange") return ({[901]=100000,[902]=5000})[id]
end}}}
b.click("Price check") expectPage(b,"Pricing")
local price=B.V.data.result
assert(price.savings==49700 and price.cost==30000 and price.profit==20300 and price.mats==30000)
b.input(2,"6g") b.click("Recalculate") assert(B.V.data.result.profit==-9700)
capturePage("Pricing",b)
b.input(4,"") b.click("Recalculate")
assert(not B.V.data.result.total and not B.V.data.result.savings and not B.V.data.result.profit)
b.click("Price history") capturePage("PriceChart",b)
b.click("Back") b.click("Back") expectPage(b,"Details")
assert(B.search("")[1].fee==20300)
check("Category, rarity, profession, fee and reagent filtering plus Auctionator savings, profit and unknowns")
local v=S.copy(lot) v.fee=22500
assert(S.save(v,lot)) assert(S.net.list(lot,"Realm")) run(6)
assert(#B.db.quotes==2 and B.db.quotes[1].fee==22500 and #B.s.notices==1)
S.withdraw(lot) run(6)
assert(not next(B.s.profiles) and not next(B.s.inbox))
b.click("Analytics") b.click("Profit calculator")
b.input(1,"3g") b.input(2,"4g") b.input(3,"8g") b.click("Calculate")
assert(B.V.data.profit==-10000)
b.click("Back") b.click("Settings") b.click("Market data") b.click("Pause price tracking")
b.click("Clear price history") b.click("Confirm erase")
assert(#B.db.quotes==0 and B.db.noQuotes)
quiet()
check("Price revisions, profile withdrawal, privacy controls and stand-alone profit calculator")
fresh()
s=realmClient("Seller") b=realmClient("Buyer")
S,B=s.A,b.A
run(8)
s.click("Sell") s.click("Bulk listings") s.click("Select") s.click("Select")
capturePage("Bulk",s)
s.click("Set quantities and fees") s.input(2,"1g") s.input(3,"3") s.input(4,"2g")
capturePage("BulkReview",s)
s.bags[2][2]=1 s.click("List selected (2)") assert(#S.s.localOffers==0)
s.bags[2][2]=5 s.click("List selected (2)") expectPage(s,"My stock")
run(7)
assert(#B.search("")==2 and #S.s.localOffers==2 and #B.db.quotes==2)
assert(not S.batch({["901"]={qty="1",fee="0"}},"Realm"))
capturePage("BulkStock",s)
local exp=S.s.localOffers[1]
now=now+901
run(4)
assert(#B.search("")==0 and exp.expired and not exp.route)
s.bags[2][2]=1 s.click("Relist  /  Realm") assert(exp.expired and not exp.route)
s.bags[2][2]=5 s.click("Relist  /  Realm")
run(18)
assert(exp.route.REALM and not exp.expired and #B.search("")==1)
assert(B.search("")[1].out.qty==3 and B.search("")[1].fee==20000)
quiet()
check("Bulk selection and stock recheck, independent listings, expiry and explicit same-audience relist")
fresh()
s=realmClient("Ledger")
S=s.A
local day=math.floor(now/86400)
local previous={history={{date=now-8*86400,item="901",quantity=1,fee=25000,outcome="Sale / Completed (self-reported)"}},drafts={}}
S.init(previous)
for i=1,105 do
    S.s.pending={source={},terms={out={key="901",qty=1},fee=1000},selling=true}
    S.outcome("Completed")
end
S.s.pending={source={},terms={out={key="901",qty=1},fee=90000},selling=false}
S.outcome("Completed")
local t,w,all=S.totals()
assert(t==105000 and w==105000 and all==130000 and #previous.history==100)
S.init(previous) assert(S.income()==130000)
now=now+86400
t,w,all=S.totals() assert(t==0 and w==105000 and all==130000)
s.click("Analytics") capturePage("Fees",s)
s.click("Sale history") s.click("Clear history") s.click("Confirm clear")
assert(S.income()==0 and #previous.history==0)
check("2.1 migration, UTC day roll, rolling week, lifetime beyond 100 outcomes and explicit clearing")

fresh()
s=realmClient("Artisan") b=realmClient("Visitor")
S,B=s.A,b.A
run(8)
local selected={}
for i=1,12 do
    local k=tostring(940+i)
    s.bags[#s.bags+1]={k,10}
    selected[k]={qty="2",fee=i.."g"}
end
assert(S.batch(selected,"Realm")==12)
for i=1,5 do assert(S.commissions.post({key=tostring(970+i),qty=1},{},1000)) end
assert(not S.commissions.post({key="980",qty=1},{},0))
run(40,true)
assert(#B.search("")==12 and #B.keys(B.s.orders)==5)
assert(B.net.realm.count()==1 and not next(B.s.posts))
b.click("Browse") capturePage("BrowseFull",b)
b.click(">") assert(B.V.offset==2)
b.click("Home") capturePage("HomeFull",b)
b.click("Order board") capturePage("BoardFull",b)
s.click("Sell") s.click("Bulk listings") capturePage("BagsFull",s)
s.mute=true run(145)
assert(#B.search("")==0 and not next(B.s.orders))
quiet()
check("Twelve listings and five simultaneous orders, reverse delivery, pagination and disconnected seller expiry")
fresh()
s=realmClient("Baker") b=realmClient("Shopper")
S,B=s.A,b.A
run(9)
lot=listing(s,"Realm",nil,{})
run(6)
local change=S.copy(lot) change.fee=8000
assert(S.save(change,lot)) assert(S.net.list(lot,"Realm"))
run(6)
assert(B.search("")[1].cheaper and #B.db.quotes==2)
b.click("Analytics") b.click("Price history")
assert(not B.V.data.mats)
b.click("Back") b.click("Settings") b.click("Market data") b.click("Pause price tracking")
assert(B.db.noQuotes)
S.withdraw(lot) run(3)
lot=listing(s,"Realm",nil,{}) run(6)
assert(#B.db.quotes==2)
local paused=assert(S.commissions.post({key="922",qty=1},{},1000))
run(7)
assert(next(B.s.orders))
now=now+901 run(3)
assert(not next(B.s.orders) and not S.commissions.active() and S.net.pause())
quiet()
check("Lower fee-only price indicator, pause tracking, order TTL and market pause after expiration")

-- 4.0 verification
do
fresh()
s=realmClient("Lily") b=realmClient("Ruby") c=realmClient("Pearl")
S,B,C=s.A,b.A,c.A
run(9)
local function first(t) return select(2,next(t)) end
b.click("Workbench") capturePage("Workbench",b)
b.click("New buy order") b.input(1,"901") b.input(3,"4g") b.input(4,"902") b.input(5,"3") b.click("Add material") b.click("Post Realm order")
local order=first(B.s.posts)
run(9,true)
assert(order and #S.db.demand==1 and S.db.demand[1].qty==1)
s.click("Workbench") s.click("Recipe scanner") s.click("Scan profession") capturePage("Recipes",s)
assert(S.s.known["901"] and not S.s.known["902"])
s.click("View order") s.click("Send quote") s.input(1,"5g") s.click("Submit quote") assert(not S.jobs4.busy())
s.input(1,"2g") capturePage("Quote",s)
s.bags[1]={"905",1}
s.drop="YQ" s.click("Submit quote") run(2) s.drop=nil
assert(S.jobs4.busy() and not B.jobs4.busy())
assert(C.jobs4.submit(first(C.s.orders),30000))
run(10,true) quiet()
assert(#B.keys(B.s.contracts)==2 and first(S.s.contracts).received)
assert(not C.jobs4.submit(first(C.s.orders),30000))
B.jobs4.receive(C.me(),"WHISPER","YQ 65 "..order.id.." 1 "..B.pack(order):gsub("3x902","5x902"),now)
assert(#B.keys(B.s.contracts)==2)
b.click("Quotes & queue") capturePage("Quotes",b)
b.click("Review quote") assert(B.V.data.q.other==S.me())
b.click("Private note") b.input(1,"Local|note") b.click("Save note")
assert(B.db.notes["lily-test"]=="Localnote")
b.click("Choose crafter") capturePage("ChooseCrafter",b)
assert(not B.V.data.q.reserved and B.commissions.active())
b.drop="YC" b.click("Confirm choice") run(3,true)
assert(first(B.s.contracts).reserved and not first(S.s.contracts).reserved)
b.drop=nil run(9,true)
assert(first(S.s.contracts).reserved and not C.jobs4.busy() and not B.commissions.active())
assert(not S.s.pin and not B.s.pin and not next(S.s.orders) and not next(C.s.orders))
assert(not S.net.realm.toggle() and not B.net.pause())
run(88) quiet()
assert(first(S.s.contracts).connected and first(B.s.contracts).connected)
check("Learned recipes, competing quotes, price ceiling, retry after lost quote and confirmation, single pre-craft reservation")
s.click("View job") capturePage("CraftJob",s)
s.click("Mark in progress") s.click("Offer stock")
assert(not first(S.s.contracts).lot and first(S.s.contracts).stage=="Working")
s.click("Materials") s.click("Float list") assert(S.shopping:IsShown() and S.shopping.rows[1].text:find("1 x"))
S.window:Hide() s.bags[2][2]=6 s.emit("BAG_UPDATE_DELAYED")
assert(S.shopping.rows[1].text=="All materials in bags")
S.open() s.click("Hide list") s.click("Back") s.click("View job")
s.bags[1]={"901",1} s.click("Offer stock")
run(6)
local job=first(S.s.contracts)
assert(job.lot and job.lot.fee==20000 and #B.search("")==1 and #C.search("")==0)
b.click("View job") capturePage("ReadyJob",b)
b.click("Review stock") b.click("Request trade") run(4)
assert(S.net.approve(job.lot,S.s.waiting[job.lot.id][1])) run(6)
assert(S.s.pin and B.s.pin and not S.jobs4.busy() and not B.jobs4.busy())
assert(S.pack(S.s.pin.terms)==B.pack(B.s.pin.terms) and S.s.pin.terms.fee==20000)
for _,m in ipairs(history) do assert(not m.data:find("Localnote")) end
quiet()
check("Working state, floating deficits, live bags, direct finished stock, matching two-sided hold and local notes")
s.emit("TRADE_SHOW") b.emit("TRADE_SHOW") s.emit("TRADE_CLOSED") b.emit("TRADE_CLOSED")
assert(S.s.pending and B.s.pending and #S.db.receipts==0)
S.outcome("Completed") B.outcome("Completed")
assert(S.db.receipts[1].partner==B.me() and S.db.receipts[1].mats[1].qty==3)
assert(s.AetherExchangeAccount[S.me()].earned==20000 and b.AetherExchangeAccount[B.me()].spent==20000)
S.open() B.open() S.V.go("Receipts") capturePage("Receipts",s) s.click("Receipt") capturePage("Receipt",s)
b.AetherExchangeAccount[S.me()]=s.AetherExchangeAccount[S.me()]
B.V.go("Account") capturePage("Account",b)
b.click("Exclude this character") assert(not b.AetherExchangeAccount[B.me()] and b.AetherExchangeAccount[S.me()])
b.click("Include this character") assert(b.AetherExchangeAccount[B.me()].bought==1)
B.clearLedger() assert(#B.db.receipts==0 and b.AetherExchangeAccount[B.me()].spent==0)
check("Personal receipts after explicit outcomes, cross-character totals, privacy opt-out and clearing")
end

do
fresh()
s=realmClient("Sage",{guild=true}) b=realmClient("Rune",{guild=true}) c=realmClient("Visitor")
S,B,C=s.A,b.A,c.A
local function first(t) return select(2,next(t)) end
run(10)
b.click("Workbench") b.click("Guild board") b.click("New guild order")
b.input(1,"903") b.input(3,"9g") b.click("Post guild order")
run(8,true)
local post=first(B.s.posts)
assert(post.guild and not B.commissions.active(true) and first(S.s.orders).guild and not next(C.s.orders))
assert(#S.db.demand==0 and #C.db.demand==0)
C.net.direct(B.me(),"ZI "..post.id) run(9)
for _,m in ipairs(history) do if m.data:find("1x903",1,true) then assert(m.ch=="GUILD") end end
s.click("Workbench") s.click("Guild board") capturePage("Guild",s)
b.click("View order") b.click("Supply plan") b.input(1,"2") capturePage("Plan",b)
b.click("Save plan") capturePage("Supply",b)
local p=B.db.supply[1]
assert(p.guild and not p.auto and p.days==2)
assert(S.jobs4.submit(first(S.s.orders),25000))
run(4) assert(first(B.s.contracts).fee==25000)
B.commissions.close(post) run(6)
assert(not next(S.s.orders) and not S.jobs4.busy())
p.due=now B.s.checkPlan=nil run(4)
assert(p.reminded and not B.commissions.active())
b.click("Post now") b.click("Confirm") run(4)
assert(first(B.s.posts).guild and not next(C.s.orders))
b.guildName="Changed" run(6)
assert(not B.commissions.active() and not B.crafting.reorder(p))
quiet()
check("Guild-only post, quote and withdrawal, no Realm data leak, reminder-only plan and guild change")
fresh()
s=realmClient("Crafter") b=realmClient("Client") S,B=s.A,b.A
run(8)
s.click("Workbench") s.click("My templates") s.click("New template")
s.GetCursorInfo=function() return "item",901,"|Hitem:901|h[Item 901]|h" end
s.ClearCursor=function() s.clears=(s.clears or 0)+1 end
S.V.fields[1]:run("OnReceiveDrag")
assert(S.key(S.V.data.out)=="901" and s.clears==1)
s.GetCursorInfo=function() return "item",999,"|Hitem:999|h[Item 999]|h" end
S.V.fields[4]:run("OnReceiveDrag") assert(S.V.data.mat=="" and s.clears==1)
s.input(3,"2g") s.click("Read recipe") s.click("Save template")
assert(#S.db.templates==1 and not next(S.s.catalogue) and #S.s.localOffers==0)
s.click("Manage") s.input(1,"2") s.click("Save reminder")
assert(S.s.lowStock[S.db.templates[1].id])
local notices=#S.s.notices
s.emit("BAG_UPDATE_DELAYED") assert(#S.s.notices==notices)
s.bags[1][2]=2 s.emit("BAG_UPDATE_DELAYED") s.bags[1][2]=1 s.emit("BAG_UPDATE_DELAYED")
assert(#S.s.notices==notices+1)
s.click("Publish") capturePage("Templates",s)
run(9,true) quiet()
assert(next(B.s.services) and not next(B.s.inbox) and not next(B.s.posts))
b.click("Workbench") b.click("Catalogues") capturePage("Catalogue",b)
b.click("View service") b.click("Draft Realm order")
assert(B.V.data.out=="901" and B.V.data.mats[1].qty==6 and not next(B.s.posts))
s.click("Unpublish") run(5) assert(not next(B.s.services))
s.click("Use") assert(S.key(S.V.data.out)=="901")
s.click("Cancel")
check("Drag input and rejection, private templates and restock crossings, catalogue publication, draft and withdrawal")
b.click("Post Realm order") b.click("View order") b.click("Supply plan") b.input(1,"1")
b.click("Reminder only") b.click("Save auto-post plan")
p=B.db.supply[1]
assert(p.auto and p.owner==B.me() and not p.guild)
p.due=now B.s.checkPlan=nil run(5)
assert(#B.keys(B.s.posts)==1 and p.due<=now)
B.commissions.close(first(B.s.posts)) run(5)
B.trade.open=true B.s.checkPlan=nil run(5) assert(not next(B.s.posts))
B.trade.open=false B.s.checkPlan=nil run(7)
assert(first(B.s.posts).fee==20000 and p.due>now+86000 and #B.keys(B.s.posts)==1)
B.commissions.close(first(B.s.posts)) run(33)
assert(not B.commissions.active())
s.C_TradeSkillUI=nil
s.GetNumTradeSkills=function() return 1 end
s.GetTradeSkillInfo=function() return "Item","optimal" end
s.GetTradeSkillItemLink=function() return "|Hitem:901|h[Thing]|h" end
s.GetTradeSkillNumMade=function() return 2,2 end
s.GetTradeSkillNumReagents=function() return 1 end
s.GetTradeSkillReagentInfo=function() return "Metal",nil,3 end
s.GetTradeSkillReagentItemLink=function() return "|Hitem:902|h[Metal]|h" end
assert(S.crafting.scan()==1 and S.s.known["901"])
assert(S.recipe({key="901",qty=4})[1].qty==6 and not S.recipe({key="901",qty=3}))
s.GetTradeSkillNumMade=function() return 1,3 end
assert(not S.recipe({key="901",qty=2}))
quiet()
check("Auto-post opt-in, duplicate and trade guards, one interval reset, legacy learned scan and uncertain yields")
end

do
fresh()
s=realmClient("Aster") b=realmClient("Jade") c=realmClient("Opal")
S,B,C=s.A,b.A,c.A
run(10)
b.click("Favourites") b.input(1,"901") b.click("Watch item") b.click("Alert") b.input(1,"2g") b.click("Save alert")
assert(B.db.targets["901"]==20000)
B.window:Hide()
lot=listing(s,"Realm") run(6)
assert(B.s.unread==0)
local o=assert(C.save({seller=C.me(),fee=18000,out={key="901",qty=1},mats={}}))
assert(C.net.list(o,"Realm")) run(6)
assert(B.s.unread==1 and B.badgeFrame:IsShown() and B.s.notices[1].text:find("Price alert"))
B.open() assert(B.s.unread==0 and not B.badgeFrame:IsShown())
b.click("Browse") b.click("Ready now") assert(#B.filtered("")==1)
b.GetMoney=function() return 500 end assert(#B.filtered("")==0)
b.GetMoney=function() return "SECRET" end assert(#B.filtered("")==0)
b.GetMoney=function() return 500000 end b.bags[2][2]=6
assert(#B.filtered("")==2)
b.click("Ready now")
local v=S.copy(lot) v.fee=12000 assert(S.save(v,lot)) assert(S.net.list(lot,"Realm")) run(7)
B.s.prices["902"]=2000
b.click("Best deals")
local list=B.filtered("")
assert(list[1].fee==18000 and list[1].best and list[1].total==18000 and list[2].total==24000 and not list[2].best)
capturePage("Best",b) b.click("Compact") capturePage("Compact",b)
b.click("Expand") b.click("Review") b.click("Compare offers") b.click("Compare")
b.click("Seller comparison") capturePage("Comparison",b)
b.click("Back") expectPage(b,"Compare")
assert(B.V.data.a.fee==18000 and B.V.data.b.fee==12000)
B.s.prices["902"]=nil
list=B.filtered("") assert(not list[1].best and not list[2].total)
B.grip:run("OnMouseDown","LeftButton")
b.GetCursorPosition=function() return 256,67.2 end run(1)
B.grip:run("OnMouseUp","LeftButton") assert(B.db.zoom==120)
quiet()
check("Fee alert threshold, launcher badge, money and bag readiness, material-inclusive ranking, unknown costs and resize")
local v=C.copy(o) v.fee=14000 assert(C.save(v,o)) assert(C.net.list(o,"Realm"))
assert(S.commissions.post({key="901",qty=4},{},12000))
run(9)
local m=B.marketStats()[1]
assert(m.key=="901" and m.wanted==4 and m.samples==2 and m.first==18000 and m.latest==14000)
local fee,n,observed,min=B.suggest(o,20000,0)
assert(fee==22000 and observed==16000 and n==2 and min==22000)
assert(B.V.margin(2500,10000)=="25.0%" and B.V.margin(0,0)=="Unknown")
b.click("Analytics") b.click("Market report") capturePage("Reports",b) b.click("Trend")
local hovered=false
for _,entry in ipairs(B.V.active) do
    if entry[1]=="choice" then
        local el=entry[2] el:run("OnEnter") assert(b.GameTooltip:IsOwned(el) and #b.GameTooltip.lines==1)
        el:run("OnLeave") assert(not b.GameTooltip:IsShown()) hovered=true
    end
end
assert(hovered)
B.V.pricing(o,true) b.input(2,"2g") b.click("Fee advice & margin") capturePage("Advice",b)
b.click("Try in calculator") assert(B.V.data.result.profit==2000 and B.V.data.fee=="2g 20s")
b.click("Settings") b.click("Network") b.click("Diagnostics") capturePage("Diagnostics",b)
assert(B.net.stats.sent>0 and B.net.stats.received>0 and B.net.stats.direct>0)
b.throttle=true B.net.direct(S.me(),"B") run(2)
assert(B.net.stats.held>=1)
b.rejectTo="Aster" B.net.direct(S.me(),"B") run(3)
assert(B.net.stats.failed>0)
check("Seven-day demand, fee-only change, median and cost floor, interactive graphs, margin trial and network counters")
end

do
fresh()
s=realmClient("Moon") b=realmClient("Star")
S,B=s.A,b.A
local function first(t) return select(2,next(t)) end
run(8)
local n=#history
run(160)
assert(#history==n and B.net.realm.count()==1 and S.net.realm.count()==1)
local template=assert(S.template({seller=S.me(),out={key="901",qty=1},fee=40000,mats={}}))
assert(S.crafting.share(template))
local order=assert(S.commissions.post({key="902",qty=2},{},30000))
run(12)
assert(next(B.s.services) and next(B.s.orders) and not next(B.s.inbox))
assert(B.jobs4.submit(first(B.s.orders),15000))
run(5)
s.drop="^YX " S.commissions.close(order)
run(21) assert(not B.jobs4.busy() and not S.jobs4.busy())
s.drop=nil
run(172)
assert(next(B.s.services) and not next(B.s.orders) and S.net.realm.count()==1)
s.drop="^ZT " S.crafting.share(template)
run(8) s.drop=nil run(66)
assert(not next(B.s.services))
quiet()
check("Quiet idle links, late catalogue, independent leases and recovery after dropped withdrawal messages")
local post=assert(B.commissions.post({key="901",qty=1},{},8000))
run(8)
local seen=first(S.s.orders)
assert(seen and seen.seller==B.me())
B.jobs4.receive(S.me(),"WHISPER","YQ 7 "..post.id.." 7000 "..B.pack(post):gsub("1x901","1x902"),now)
assert(not B.jobs4.busy())
local q=assert(S.jobs4.submit(seen,7000))
run(4) assert(B.jobs4.choose(first(B.s.contracts))) run(8)
assert(q.reserved and not B.commissions.post(post.out,post.mats,post.fee))
local ready=assert(S.jobs4.offer(q))
run(6)
assert(#B.search("")==1)
b.mute=true run(80)
assert(not S.jobs4.busy() and not B.jobs4.busy() and ready.status=="Needs review" and not ready.route)
run(33)
assert(#B.search("")==0 and not S.s.pin and not B.s.pin)
quiet()
check("Mismatched order rejected, duplicate craft prevented, disconnect expires job and clears direct stock")
end


-- Discord reports
do
fresh()
s=realmClient("Artisan",{guild=true}) b=realmClient("Reader",{guild=true}) c=realmClient("Vendor")
S,B,C=s.A,b.A,c.A
run(10)
local function field()
    for _,e in ipairs(B.V.active) do if e[1]=="reportText" then return e[2] end end
    error("No report box")
end
local function has(s,sub) return s:find(sub,1,true)~=nil end
local function report() return field():GetText() end
local function private()
    local text=report()
    for _,v in ipairs({"Artisan","Reader","Vendor","local-only","@","<@","https://","private-chat","item:","|H"}) do
        assert(not has(text,v),v.." leaked into report")
    end
    assert(#text<=1900)
end
B.db.notes["artisan-test"]="local-only"
B.net.error="private-chat"
B.window:Hide()
b.SlashCmdList.AETHEREXCHANGE(" report ")
expectPage(b,"Discord")
assert(has(report(),"Bug report") and has(report(),"71619") and has(report(),"connected"))
b.input(1,"I got disconnected after accepting a quote.")
capturePage("DiscordBug",b)
local text=report()
b.click("Remove network data") assert(not has(report()," connected  /") and has(report(),"disconnected after"))
b.click("Include network data") assert(text==report())
b.input(1,"message @everyone <@123> |Hitem:901|h[test]|h")
private()
b.input(1,"https://discord.com/api/webhooks/123/fake")
assert(has(report(),"[link removed]") and not has(report(),"fake"))
b.input(1,"test")
b.click("Select report")
local box=field()
assert(box.focused and box.selected and has(report(),"Note  test"))
box.text="different" box:run("OnTextChanged",true)
assert(has(report(),"Note  test"))
b.click("Back") expectPage(b,"Home")
assert(not box.focused and box.text=="")
check("Discord bug report, removable diagnostics, selection, manual copy and link or mention filtering")
local realm=listing(s,"Realm",nil,{})
assert(S.commissions.post({key="902",qty=17},{},1000,true))
assert(C.commissions.post({key="901",qty=3},{},12000))
local direct=assert(C.save({seller=C.me(),fee=90000,out={key="903",qty=1},mats={}}))
assert(C.net.list(direct,"One player",B.me()))
run(10)
assert(#B.search("")==2 and #B.keys(B.s.orders)==2)
b.click("Workbench") b.click("Market report") b.click("Discord report")
assert(has(report(),"Realm snapshot") and has(report(),"Item 901") and has(report(),"1 / 3") and has(report(),"2g 3s"))
assert(not has(report(),"Item 902") and not has(report(),"Item 903"))
private() capturePage("DiscordRealm",b)
local old=report()
S.withdraw(realm) run(6) assert(old==report())
b.click("Refresh data") assert(has(report(),"0 / 3") and not has(report(),"2g 3s"))
b.click("Back") expectPage(b,"Reports")
check("Realm snapshot uses live public quantities only, stays frozen until refresh and excludes direct and guild data")
B.V.showOffer(B.search("903")[1])
b.click("Report") assert(has(report(),"Trade issue") and has(report(),"Item 903"))
private()
b.click("Include player name") assert(has(report(),"Vendor-Test"))
b.click("Remove player name") private()
b.input(1,"Check this offer with a moderator.")
capturePage("DiscordTrade",b)
local sent=#history
b.click("Sales recap") private() assert(not has(report(),"moderator"))
b.click("Trade issue") private()
b.click("Back") expectPage(b,"Details")
assert(#history==sent)
B.s.pending={partner=S.me(),source={},terms={out={key="903",qty=2},mats={{key="902",qty=3}},fee=76543,rev=4,id=15},selling=true}
B.outcome("Completed")
B.V.go("Receipts") b.click("Receipt") b.click("Report trade")
private() assert(has(report(),"Sale receipt") and has(report(),"Revision 4"))
b.click("Back") b.click("Back") b.click("Discord report")
assert(has(report(),"Sales recap") and has(report(),"7g 65s 43c") and not has(report(),"Item 903"))
private() capturePage("DiscordSales",b)
b.SlashCmdList.AETHEREXCHANGE("report market") assert(has(report(),"Realm snapshot"))
b.click("Back") expectPage(b,"Receipts")
B.trade.open=true b.SlashCmdList.AETHEREXCHANGE("report") expectPage(b,"Receipts") B.trade.open=false
assert(#history==sent)
for _,m in ipairs(history) do assert(not has(m.data,"moderator") and not has(m.data,"AetherExchange 7.0.0")) end
check("Trade reports omit player by default, names opt in per report, sales recap is character-only and no report goes on the wire")
end

-- Version five
do
local function first(t) return select(2,next(t)) end
local function setup()
    fresh()
    s=realmClient("Forge",{guild=true}) b=realmClient("Moon",{guild=true}) c=realmClient("Scribe")
    S,B,C=s.A,b.A,c.A
    run(10)
end
local function stock(peer,id,qty,fee,mats)
    local a=peer.A
    local o=assert(a.save({out={key=id,qty=qty},mats=mats or {},fee=fee,seller=a.me()}))
    assert(a.net.list(o,"Realm")) return o
end
setup()
b.click("Market tools") capturePage("MarketTools",b)
b.click("Shopping lists")
b.input(1,"902") b.input(2,"5") b.click("Add item")
b.input(1,"901") b.input(2,"1") b.click("Add item")
b.click("Save list") b.input(1,"Weekly") b.click("Save list") capturePage("Saved",b)
assert(#B.db.shopping==1 and #B.db.shopping[1].rows==2)
b.click("Open") capturePage("Assistant",b)
local x=stock(s,"902",3,1200,{{key="903",qty=2}})
local y=stock(c,"902",2,1300)
local z=stock(c,"901",1,5000,{{key="903",qty=3}})
local other=realmClient("Shop") run(10)
stock(other,"902",5,3000) run(10)
local P=B.plus
local p=assert(P.optimize(B.s.wishes))
assert(p.unknown and #p.entries==1 and #p.missing==1 and p.cost==3000)
B.s.prices["903"]=100
b.click("Find cheapest lots") capturePage("PlanLots",b)
p=B.V.data.result assert(p.cost==8000 and #p.entries==3 and not p.unknown)
B.s.prices["903"]=110 b.click("Use this cart")
assert(#B.s.cart==0 and B.V.data.result.cost==8050)
B.s.prices["903"]=100 b.click("Recalculate")
b.click("Use this cart") capturePage("Cart",b)
assert(P.optimize({{key="902",qty=2}},B.s.cart).cost==3000)
local totals=P.cartStats(B.s.cart)
assert(totals.total==8000 and totals.fees==7500 and totals.plan.lines[1].missing==1)
b.click("Check materials") capturePage("CartNeeds",b) b.click("Back")
S.withdraw(x) run(5) assert(P.cartStats(B.s.cart).stale==1)
b.click("Browse") b.input(1,"902") b.click("Search") b.click("Recent") b.click("Search again")
assert(B.V.query=="902" and #B.db.recent==1)
b.click("Professions") capturePage("Professions",b) b.click("Alchemy")
assert(B.s.filters.job==2 and #B.filtered("")==0)
b.click("Clear") b.click("Review") b.click("Preview") capturePage("PreviewItem",b)
b.click("Back") expectPage(b,"Details")
quiet()
check("Whole-lot optimization across sellers, shared deficits, saved lists, recent searches, stale cart and profession filters")
b.click("Favourites") b.input(1,"901") b.click("Watch item") b.click("Alert") b.click("Fee only") b.input(1,"52s") b.click("Save alert")
assert(B.db.limits["901"]==5200 and not B.db.targets["901"])
local n=#B.s.notices run(6)
assert(n==#B.s.notices)
B.s.prices["903"]=50 run(5)
assert(B.s.notices[1].text:find("Total cost") and #B.s.notices==n+1)
run(8) assert(#B.s.notices==n+1)
B.V.go("Heat") capturePage("Heat",b)
for _,entry in ipairs(B.V.active) do if entry[1]=="choice" then
    local el=entry[2] el:run("OnEnter") assert(#b.GameTooltip.lines==2) el:click() break
end end
expectPage(b,"HeatCell") capturePage("HeatCell",b)
B.V.go("Sounds") b.PlaySound=function(id,channel) assert(channel=="SFX" and id>0) b.audio=id end
b.click("Journal") assert(b.audio) capturePage("SoundSettings",b)
b.click("Silent") b.audio=nil B.notify("matches","Quiet") assert(not b.audio)
B.V.go("Schedule") assert(not b.AetherExchangeDigest)
b.click("Enable snapshot export") capturePage("Schedule",b)
assert(b.AetherExchangeDigest:match("^AEX7:%d+:[A-F0-9]+$"))
local digest=b.AetherExchangeDigest:match("^AEX7:%d+:(.+)$"):gsub("..",function(h) return string.char(tonumber(h,16)) end)
assert(digest:find("Realm snapshot") and not digest:find("Scribe") and not digest:find("Moon"))
if saveDigest then saveDigest(b.AetherExchangeDigest) end
b.click("Disable snapshot export") assert(not b.AetherExchangeDigest)
check("Total-cost alert crossing, heatmap drilldown, sound controls and opt-in public-only snapshot export")
setup()
B.V.go("Projects") b.click("New project") b.click("Audience   /   Realm")
b.input(1,"901") b.input(2,"1") b.input(3,"3g") b.click("Add")
b.input(1,"902") b.input(2,"2") b.input(3,"4g") b.click("Add")
capturePage("ProjectEdit",b)
b.click("Publish guild project") b.click("Confirm publication") run(9,true)
local v=B.plus.mine()
assert(v.guild and not next(C.s.projects) and not next(C.s.orders) and next(S.s.projects))
S.V.go("Projects") capturePage("Projects",s)
s.click("View project") capturePage("GuildProject",s)
s.click("Quote entire set") s.input(1,"2g") s.input(2,"3g") capturePage("SetOffer",s)
s.click("Submit all quotes") run(7,true)
assert(#B.plus.sets(v)==1 and B.plus.sets(v)[1].total==50000)
b.click("Full quotes (1)") b.click("Review set") capturePage("SetReview",b)
b.click("Choose set") b.click("Confirm all choices") run(12,true)
assert(v.lines[1].status=="R" and v.lines[2].status=="R" and not next(B.s.posts))
assert(first(S.s.projects).lines[1].status=="R")
B.V.go("Tracker") b.click("Float tracker") assert(B.orderTracker:IsVisible()) capturePage("Tracker",b)
B.window:Hide() run(3) assert(B.orderTracker:IsVisible())
local q=first(S.s.contracts) local ready=assert(S.jobs4.offer(q))
run(6) local lot=B.search("")[1] assert(B.plus.add(lot) and B.net.request(lot))
run(5) assert(S.net.approve(ready,S.s.waiting[ready.id][1])) run(5)
assert(B.s.pin and B.s.pin.project and S.s.pin and B.s.pin.proof and S.s.pin.proof)
local idx=B.s.pin.terms.out.key=="901" and 1 or 2
assert(v.lines[idx].status=="H")
s.emit("TRADE_SHOW") b.emit("TRADE_SHOW") assert(not B.orderTracker:IsShown())
s.emit("TRADE_CLOSED") b.emit("TRADE_CLOSED")
S.outcome("Completed") run(4) assert(not S.db.receipts[1].both and not B.db.receipts[1])
B.outcome("Completed") run(6)
assert(B.db.receipts[1].both and S.db.receipts[1].both and #B.s.cart==0)
assert(B.db.records["forge-test"].both==1 and v.lines[idx].status=="D" and first(S.s.projects).lines[idx].status=="D")
assert(not next(C.s.projects))
B.open() B.V.go("ProofLog") capturePage("ProofLog",b)
B.plus.closeProject(v) run(6) assert(not next(S.s.projects) and not S.jobs4.busy())
quiet()
check("Guild audience, full-contract quote and acceptance, floating tracker, direct handover, two-sided receipt and project progress")
S.open() S.V.go("Receipts") s.click("Receipt") s.click("Record costs")
s.input(1,"1g") s.input(2,"1s") s.click("Save costs")
s.click("Overhead") s.input(1,"Travel") s.input(2,"30s") s.click("Add expense") s.click("Back")
local t=S.plus.ledger()
assert(t.profit==ready.fee+100-10000-3000 and t.unpriced==0)
capturePage("Business",s)
B.V.go("Community") b.input(1,"Forge") b.click("Look up") b.click("Trust seller")
assert(B.db.trust["forge-test"] and B.db.sellers["forge-test"])
capturePage("Person",b)
b.click("Block player") b.click("Confirm block") run(8)
assert(B.net.blocked(S.me()) and not B.net.tryAgain(S.me()) and not B.net.direct(S.me(),"B"))
stock(s,"903",1,4000) run(8)
assert(#B.search("")==0 and #C.search("")==1)
b.click("Unblock") assert(not B.plus.isBlocked(S.me()))
B.clearLedger() assert(not next(B.db.records) and not next(B.db.receipts))
check("Costed sales and overhead, private trust, blocklist enforcement, unblock and personal history clearing")
setup()
local v=assert(B.plus.publish({{out={key="901",qty=1},fee=3000,mats={}},{out={key="903",qty=1},fee=4500,mats={}}},false))
run(12) quiet()
assert(not v.guild and next(C.s.projects) and next(S.s.projects))
local before=first(S.s.projects)
local envelope
for _,m in ipairs(history) do if m.sender==b and m.data:match("^VM ") then envelope=m.data break end end
assert(envelope)
S.plus.receive(B.me(),"WHISPER",envelope:gsub(",O,",",D,"),now)
S.plus.receive(B.me(),"WHISPER",envelope.." 17,O,1,901,500",now)
assert(first(S.s.projects)==before and before.lines[1].status=="O")
S.plus.projectsTick(now+126)
assert(not next(S.s.projects))
S.plus.receive(B.me(),"WHISPER",envelope,now)
assert(next(S.s.projects))
assert(#S.plus.match()==2)
S.V.go("Matches5") capturePage("LiveMatches",s)
stock(s,"901",1,2500) run(8)
assert(#B.plus.match()==1 and B.plus.match()[1].lot.fee==2500)
assert(B.plus.closeProject(v)) run(9) assert(not next(S.s.projects) and not next(C.s.projects))
S.plus.receive(B.me(),"WHISPER",envelope,now)
assert(not next(S.s.projects))
s.C_TradeSkillUI.GetChildProfessionInfo=function() return {professionName="Smithing"} end
assert(S.crafting.scan()==1)
s.C_TradeSkillUI.GetRecipeSchematic=function() return {outputItemID=902,quantityMin=2,quantityMax=2,reagentSlotSchematics={{quantityRequired=3,reagents={{itemID=903}}}}} end
s.C_TradeSkillUI.GetChildProfessionInfo=function() return {professionName="Mining"} end
assert(S.crafting.scan()==1)
local chain=assert(S.plus.chain({key="901",qty=2},S.bags()))
assert(#chain.stages==2 and chain.stages[1].job=="Mining" and chain.stages[1].times==4 and chain.buy[1].qty==8)
S.V.go("Chain") s.input(1,"901") s.input(2,"2") s.click("Plan production") capturePage("Chain",s)
S.plus.learn("903",1,{{key="901",qty=1}},"Cycle")
assert(not S.plus.chain({key="901",qty=2},S.bags()))
check("Realm project sync, automatic matches in both directions, cross-profession chain, shared bags, fixed yields and cycle rejection")
end

do
fresh()
local b=realmClient("Skye") local B=b.A
local create=b.CreateFrame
b.CreateFrame=function(kind,...)
    local f=create(kind,...)
    if kind=="DressUpModel" then
        f.SetUnit=function(self,unit) self.unit=unit end
        f.TryOn=function(self,item) self.item=item end
    end
    return f
end
local function ring(n) return "|Hitem:"..n.."|h[Ring]|h" end
local slot,probes
b.GetInventoryItemLink=function(unit,i) slot=i return ring(930+i) end
b.C_Item.GetItemInfo=function(n)
    return "Ring "..n,ring(n),4,65,1,"Armor","",1,"INVTYPE_FINGER",12345,0,4
end
b.C_Item.GetItemStats=function(link)
    probes=(probes or 0)+1 return {ITEM_MOD_AGILITY_SHORT=link==ring(925) and 20 or 9}
end
B.V.go("Equipment",{row={key="925",qty=1}})
assert(slot==11 and B.model5.unit=="player" and B.model5.item==ring(925) and probes>=2)
b.click("Switch slot") assert(slot==12)
capturePage("RingStats",b)
b.C_Item.GetItemStats=function() error("No stats") end
b.GetInventoryItemLink=function() return "SECRET" end
B.refresh() B.V.go("Sounds") assert(not B.model5:IsShown())
b.click("Custom file") b.input(1,"../file.ogg")
local played=0
b.PlaySoundFile=function(path,channel)
    assert(path=="Interface\\AddOns\\MySounds\\Chime.ogg" and channel=="SFX")
    played=played+1 return true
end
b.click("Use custom sound") assert(played==0 and B.db.sound~=4)
b.input(1,"MySounds/Chime.ogg") b.click("Preview") capturePage("CustomSound",b)
b.click("Use custom sound") B.plus.sound("proof")
assert(played==3 and B.db.sound==4)
B.V.discord("trade") b.click("Other issue") assert(B.V.data.base:find("Changed terms"))
quiet()
check("Native try-on, both ring slots, stat deltas, unreadable gear, custom audio validation and moderator reason")
end
do
local function hold(disabled)
    fresh()
    s=realmClient("Forge") b=realmClient("Moon")
    S,B=s.A,b.A
    if disabled then B.V.go("Community") b.click("Disable confirmations") end
    run(10)
    local lot=listing(s,"Realm",nil,{}) run(8)
    assert(B.net.request(B.search("")[1])) run(4)
    assert(S.net.approve(lot,S.s.waiting[lot.id][1])) run(6)
    assert(S.s.pin and B.s.pin)
end
hold()
S.net.stop(S.s.pin) run(6)
assert(not S.s.pin and not B.s.pin and S.db.records["moon-test"].cancelled==1 and B.db.records["forge-test"].cancelled==1)
hold()
now=now+301 S.tick(now) B.tick(now)
assert(not S.s.pin and not B.s.pin and S.db.records["moon-test"].expired==1 and B.db.records["forge-test"].expired==1)
check("Cancellation counted once by each side and expired reservations recorded separately")
local function close()
    s.emit("TRADE_SHOW") b.emit("TRADE_SHOW") s.emit("TRADE_CLOSED") b.emit("TRADE_CLOSED")
end
hold()
local p=S.s.confirmations[S.s.pin.proof]
local vc="VC "..p.ticket.." B "..p.raw
close()
S.outcome("Completed")
S.plus.proof("Stranger-Test",vc,now)
S.plus.proof(B.me(),vc.."0",now)
S.plus.proof(B.me(),vc:gsub(" B L "," S L "),now)
assert(not S.db.receipts[1].both)
s.drop="^VC " b.drop="^VC " B.outcome("Completed") run(4)
assert(not S.db.receipts[1].both)
s.drop=nil b.drop=nil run(13)
assert(S.db.receipts[1].both and B.db.receipts[1].both)
S.plus.proof(B.me(),vc,now)
assert(S.db.records["moon-test"].both==1)
hold(true) assert(not B.s.pin.proof) close()
S.outcome("Completed") B.outcome("Completed") run(32)
assert(not S.db.receipts[1].both and not B.db.receipts[1].both and not next(B.s.confirmations))
for _,m in ipairs(history) do assert(m.sender~=b or not m.data:match("^V[CK] ")) end
quiet()
check("Receipts reject wrong player, role, terms and duplicate credit, recover loss, respect opt-out")
end

-- Version six
local function start6()
    fresh()
    s=realmClient("Forge",{guild=true}) b=realmClient("Moon",{guild=true}) c=realmClient("Scribe")
    S,B,C=s.A,b.A,c.A run(12)
end
local function stock6(peer,id,qty,fee,mats)
    local a=peer.A
    local o=assert(a.save({out={key=id,qty=qty},mats=mats or {},fee=fee,seller=a.me()}))
    assert(a.net.list(o,"Realm")) return o
end
do
start6()
s.click("Guided setup") s.click("Simple") capturePage("Setup6",s)
s.click("Continue") s.click("Large cards") s.click("Continue") s.click("Finish setup")
assert(S.db.simple6 and S.db.setup6 and not S.db.compact)
s.click("Shopping") s.click("Show advanced tools") capturePage("Hub6",s)
s.click("Shortcuts") s.click("Deal finder") s.click("Cart") s.click("Home")
assert(S.db.pins6[1]=="Deals6" and S.db.pins6[2]=="Cart")
s.click("Open my shop") s.input(1,"Emberstone") s.input(2,"Weekends") s.input(3,"Armour and supplies")
s.click("Status   /   Available") s.click("Publish Realm shop") assert(S.s.shop6 and S.s.shop6.state==2)
capturePage("MyShop6",s)
s.click("Price tiers") s.input(1,"902") s.input(2,"5") s.input(3,"1g") s.input(4,"5") s.input(5,"20") s.input(6,"Trade pack")
s.click("Save preset") s.click("Use") s.click("Calculate price") capturePage("Tiers6",s)
assert(S.V.data.preview.fee==40000)
s.click("List Realm lot") run(8)
assert(#B.six.shops()==1 and #C.six.shops()==1)
b.click("Storefronts") capturePage("Stores6",b) b.click("Visit shop") b.click("Favourite shop")
capturePage("Store6",b)
assert(B.db.sellers["forge-test"] and #B.six.stock(B.six.shops()[1])==1)
b.click("Review") assert(B.V.data.o.fee==40000)
assert(not S.six.openShop({title="a^b"}))
S.six.closeShop() run(6) assert(#B.six.shops()==0)
quiet()
check("Setup, simple and advanced sidebar, pins, storefront publication and closing, saved price tiers and favourites")
S.V.go("Guild6") capturePage("Guild6",s) s.click("Guild storefront") s.input(4,"10")
s.click("Publish Guild shop") run(6)
assert(S.s.shop6.guild and #B.six.shops(true)==1 and #C.six.shops()==0)
s.click("Price tiers") s.input(1,"901") s.input(3,"1g") s.click("Audience   /   Realm")
s.click("Calculate price") assert(S.V.data.preview.fee==9000)
s.click("List Guild lot") run(5)
assert(#B.six.stock(B.six.shops(true)[1])==1 and #C.search("")==1)
B.V.go("Guild6") b.click("Raid consumables") b.input(1,"901,902") capturePage("Raid6",b)
b.click("Prepare requirements")
assert(B.V.data.guild and B.V.data.rows[1].out.qty==9 and B.V.data.rows[2].out.qty==5)
b.click("Publish guild project") b.click("Confirm publication") run(5)
assert(not next(C.s.projects))
B.V.go("Export6") B.db.exports6.Guild=true B.db.exports6.Merchant=true B.six.exports(now,true)
assert(b.AetherExchangeMerchantDigest and b.AetherExchangeGuildDigest and not b.AetherExchangePriceDigest)
if saveExtra then saveExtra("Guild",b.AetherExchangeGuildDigest) saveExtra("Merchant",b.AetherExchangeMerchantDigest) end
capturePage("Export6",b)
quiet()
check("Guild-only storefront and discounts, raid shortages, private project and separate merchant and guild exports")
end

do
start6()
B.V.go("Rounds6") b.click("Start auction") b.input(1,"901") b.input(2,"1") b.input(3,"8g")
b.click("Private bids") capturePage("NewRound6",b)
b.click("Publish Realm auction") local o=B.s.round6 assert(o and not o.sealed)
run(8) assert(S.s.bids6["moon-test"] and C.s.bids6["moon-test"])
S.V.go("Rounds6") capturePage("Rounds6",s) s.click("View bids") s.input(1,"4g") s.click("Submit bid") run(7)
assert(C.s.bids6["moon-test"].low6==40000)
assert(C.jobs4.submit(C.s.bids6["moon-test"],30000)) run(7)
local list=B.six.bids(o)
assert(#list==2 and list[1].fee==30000 and not B.jobs4.choose(list[1]))
b.click("View bids") capturePage("Auction6",b)
run(169)
assert(not S.jobs4.submit(S.s.bids6["moon-test"],20000))
b.click("Select") b.click("Confirm") run(9)
assert(not B.s.round6 and list[1].reserved and not S.jobs4.busy())
local _,won=next(C.s.contracts)
assert(won.reserved and C.jobs4.offer(won)) run(4)
local offer=B.search("")[1] assert(offer.fee==30000 and B.net.request(offer))
run(4) assert(C.net.approve(won.lot,C.s.waiting[won.lot.id][1])) run(5)
assert(B.s.pin and C.s.pin and B.s.pin.terms.fee==30000)
quiet()
check("Open auction broadcasts low fee, blocks early selection and late bids, accepts buyer choice and checks stock at handover")
start6()
local a=assert(B.six.start({key="901",qty=1},{{key="902",qty=2}},85000,1,true))
run(7)
local bid=assert(S.jobs4.submit(S.s.bids6["moon-test"],23456))
run(7)
assert(not C.s.bids6["moon-test"].low6 and #B.six.bids(a)==1)
for _,m in ipairs(history) do if m.to==c.name then assert(not m.data:find("23456")) end end
S.jobs4.cancel(bid) run(4)
assert(#B.six.bids(a)==0)
B.commissions.close(a) run(6)
assert(not next(S.s.bids6) and not next(C.s.bids6))
B.V.go("Health6") b.click("Check versions") run(6) capturePage("Health6",b)
assert(B.s.caps6["forge-test"] and B.s.caps6["scribe-test"])
quiet()
check("Sealed bids omit competing fees, withdrawal and cancellation propagate, capability checks identify active peers")
end
do
start6()
B.db.exports6.Price=true B.db.targets["901"]=2000
stock6(s,"901",1,1000)
stock6(s,"902",3,1200)
stock6(c,"902",2,400)
local d=realmClient("Other") run(10) stock6(d,"902",5,2500) run(8)
B.six.exports(now,true)
assert(b.AetherExchangePriceDigest)
if saveExtra then saveExtra("Price",b.AetherExchangePriceDigest) end
local wishes={{key="901",qty=1},{key="902",qty=3}}
local X=B.six
local more=assert(B.plus.optimize(wishes,nil,3))
assert(#more.entries==2 and more.entries[1].seller==more.entries[2].seller)
wishes[2].qty=5
local cheap=assert(B.plus.optimize(wishes))
assert(#cheap.entries==3 and cheap.cost==2600)
local fast=assert(B.plus.optimize(wishes,nil,2))
assert(#fast.entries==2 and fast.cost==3500)
B.V.go("PlanLots",{rows=wishes}) b.click("Lowest cost") b.click("Fewest trades") capturePage("Plan6",b)
B.s.prices["901"]=10000 B.s.prices["902"]=700
B.V.go("Deals6") assert(#X.deals()>=2) capturePage("Deals6",b)
b.click("Browse") b.input(1,"Item 90") local field=B.V.fields[1] field:SetFocus() field:run("OnUpdate",.16)
B.V.fields[1]:run("OnTabPressed") assert(B.V.query:match("Item 90%d"))
B.command("mini") assert(B.small6:IsShown() and not B.window:IsShown())
B.small6.buttons[1]:click() assert(not B.small6:IsShown() and B.V.page=="Details")
B.V.go("Notify6") b.click("Prices") capturePage("Notify6",b)
B.s.cart=cheap.entries
S.withdraw(S.s.localOffers[1]) run(5)
B.V.go("Cart") b.click("Alternatives") capturePage("Replace6",b) b.click("Replace")
assert(B.plus.cartStats(B.s.cart).stale==0)
quiet()
check("All three shopping routes, estimated discounts, alert exports, live completion, mini market and stale-lot replacements")
end

do
start6()
assert(B.crafting.scan()==1)
B.s.prices["901"]=12000 B.s.prices["902"]=250
B.db.quotes={{at=now,key="901",qty=1,fee=9000,realm=true},{at=now-3*86400,key="901",qty=2,fee=10000,realm=true},
    {at=now-20*86400,key="901",qty=1,fee=7200,realm=true}}
B.db.demand={{at=now,key="901",qty=15}}
local X=B.six
local plan=X.crafts()[1]
assert(plan.cost==1500 and plan.profit==10500 and plan.want==15 and plan.plan.short and plan.fee==12000)
B.V.go("Crafts6") capturePage("Crafts6",b) b.click("Breakdown") capturePage("Batch6",b)
b.click("Draft finished stock") assert(B.V.page=="Edit" and B.V.data.fee=="1g 20s")
B.V.go("Economy6") capturePage("Economy6",b) b.click("Rising") b.click("Price trends")
assert(X.history("901",7).n==2 and X.history("901",30).n==3)
capturePage("Graph7",b) b.click("7 days") capturePage("Graph30",b)
B.V.go("Gaps6") capturePage("Gaps6",b) B.V.go("Hours6") capturePage("Hours6",b)
B.db.receipts={{at=now,out={key="901",qty=4},sold=true,fee=8000,partner="Forge-Test",both=true,mats={}},
    {at=now,out={key="901",qty=2},sold=true,fee=6000,partner="Forge-Test",mats={}},
    {at=now,out={key="903",qty=1},fee=1000,partner="Scribe-Test",mats={},project=12,guild="Glass",ticket=123,id=31,both=true}}
assert(X.restock()[1].need==5 and X.customers()[1].n==2 and X.customers("Glass")[1].both==1)
B.V.go("Restock6") capturePage("Restock6",b) B.V.go("Customers6") capturePage("Customers6",b)
B.V.go("Receipt",{r=B.db.receipts[3]}) b.click("Report trade")
assert(B.V.data.base:find("Hold #123") and not B.V.data.base:find("Scribe"))
B.V.go("Receipt",{r=B.db.receipts[3]}) b.click("Buy again") assert(B.V.data.rows[1].key=="903")
assert(X.badge(9)=="New" and X.badge(50)=="50+" and X.badge(502)=="500+")
quiet()
check("Profit, bag shortfalls, daily median trends, profession demand, restock, returning customers, guild contributions and receipt references")
start6()
local lot=listing(s,"Realm",nil,{}) run(8)
assert(B.net.request(B.search("")[1])) run(4)
assert(S.net.approve(lot,S.s.waiting[lot.id][1])) run(5)
local prior=B.db.recovery6
assert(prior and S.db.recovery6 and not B.six.recoveries())
local saved=B.copy(B.db)
b.mute=true S.net.stop(S.s.pin) run(3)
local back=realmClient("Moon",{guild=true})
local new=back.A
new.init(saved)
assert(not new.s.pin and not new.s.pending and new.six.recoveries())
assert(S.net.list(lot,"Realm")) run(15)
local r,freshLot=new.six.recoveries()
assert(freshLot and r.ticket==prior.ticket and not new.net.pending)
new.V.go("Recovery6") capturePage("Recovery6",back)
back.click("Review fresh offer") assert(not new.net.pending and new.V.page=="Details")
new.clearLedger() assert(not new.db.recovery6)
quiet()
check("Interrupted reservation restores only a matching review reminder, never a hold or automatic request")
end

do
start6()
stock6(s,"901",1,13100,{{key="902",qty=2}})
listing(c,"Realm",nil,{})
local private=assert(S.save({out={key="903",qty=1},mats={},fee=456789,seller=S.me()}))
assert(S.net.list(private,"Guild"))
run(7)
S.V.go("Offline6") s.click("Enable board export") capturePage("Offline6",s)
s.emit("PLAYER_LOGOUT")
local raw=s.AetherExchangeBoardDigest
assert(raw:match("^BOARD7:%d+:[A-F0-9]+$"))
local body=raw:match(":(%x+)$"):gsub("..",function(x) return string.char(tonumber(x,16)) end)
assert(body:find("Forge%-Test") and body:find("13100") and not body:find("456789") and not body:find("Scribe"))
if saveExtra then saveExtra("Board",raw) end
s.click("Disable board export") s.emit("PLAYER_LOGOUT") assert(not s.AetherExchangeBoardDigest)
assert(not S.six.openShop({title="Mal|formed"}))
local v=assert(S.six.openShop({title="Copper",desc="Blades",hours="Saturday"}))
run(10)
local old
for _,m in ipairs(history) do if m.sender==s and m.data:match("^W6") then old=m.data end end
assert(old and B.s.stores6["forge-test"])
S.six.closeShop() run(6)
B.six.receive("Forge-Test","WHISPER",old,now)
assert(not B.s.stores6["forge-test"])
quiet()
check("Offline board snapshot requires opt-in, excludes guild and other sellers, clears on disable and rejects stale storefronts")
end

-- Version seven
local function start7()
    fresh()
    s=realmClient("Forge",{guild=true}) b=realmClient("Moon",{guild=true}) c=realmClient("Scribe")
    S,B,C=s.A,b.A,c.A run(12)
end
local function stock7(peer,id,qty,fee,mats)
    local a=peer.A
    local o=assert(a.save({out={key=id,qty=qty},mats=mats or {},fee=fee,seller=a.me()}))
    assert(a.net.list(o,"Realm")) return o
end


do
start7()
lot=stock7(s,"902",5,12500)
run(8)
local O=B.search("902")[1]
local t=assert(B.seven.offer(O,3,5000,{{key="903",qty=1}}))
assert(not B.seven.offer(O,4,6000,{},t))
run(3)
local u=assert(S.s.talks[next(S.s.talks)])
assert(u.selling and not u.mine and u.terms.mats[1].qty==1)
assert(S.seven.offer(lot,2,7000,{},u)) run(3)
assert(t.seq==2 and not t.mine)
assert(B.seven.respond(t,true)) run(3)
assert(u.accept and not S.s.pin and not B.s.pin)
assert(S.seven.publishDeal(u)) run(5)
local o=assert(B.seven.agreed(t))
assert(o.fee==7000 and o.out.qty==2 and #o.mats==0 and #C.search("")==0)
assert(B.net.request(o)) run(4)
assert(S.net.approve(lot,S.s.waiting[lot.id][1])) run(5)
local p=S.s.pin
assert(p and B.s.pin and S.seven.reference(p)==B.seven.reference(B.s.pin))
assert(S.seven.meet(p,2,"Forge",42,1234,5555))
run(3)
assert(B.s.pin.other7==2 and B.s.pin.there7.x==1234)
assert(B.seven.meet(B.s.pin,2,"Forge",42,1234,5555))
run(4)
assert(p.other7==2 and p.state7==2)
quiet()
check("Negotiated quantities, material changes, agreed private stock, matched reference and two ready signals")
end
do
start7()
local p=assert(B.seven.plan("902",7,1500,1,false,nil,"Restock"))
local g=assert(B.seven.plan("901",1,0,7,true,"Forge","Raid"))
run(8)
assert(#S.seven.requests(false)==2 and #C.seven.requests(false)==1)
assert(S.seven.supply(S.seven.requests(false)[2],3,1000)) run(6)
local o=B.seven.fills(p)[1]
assert(o and B.seven.reserve(p,o)) run(4)
assert(S.net.approve(S.s.localOffers[1],S.s.waiting[o.id][1])) run(5)
assert(B.s.pin.fill7==p and p.done==0)
B.closeReview(B.s.pin) B.outcome("Completed")
run(5)
assert(p.done==3 and C.seven.requests(false)[1].done==3)
local r=C.seven.requests(false)[1]
assert(not C.seven.supply(r,5,1000) and not C.seven.supply(r,4,1501))
assert(C.seven.supply(r,4,1500)) run(5)
o=assert(B.seven.fills(p)[1])
assert(B.seven.reserve(p,o)) run(4)
assert(C.net.approve(C.s.localOffers[1],C.s.waiting[o.id][1])) run(4)
B.closeReview(B.s.pin) B.outcome("Completed") run(6)
assert(p.done==7 and #C.seven.requests(false)==0 and p.credits["Forge-Test"]==3)
quiet()
check("Two independent suppliers, partial fulfillment, overfill and price caps, guild-only assignments and buyer-recorded progress")
end


do
start7()
local Y=B.seven
lot=stock7(s,"902",4,8000)
run(7)
b.click("My exchange") capturePage("Desk7",b) b.click("Merchant") b.click("Accessibility")
capturePage("Prefs7",b) b.click("Off") assert(B.db.prefs7.large)
b.click("My exchange") b.click("Traffic") capturePage("Network7",b)
B.V.go("Home") b.click("Buy an item") b.click("Basket  /  0") assert(Y.mode=="Cart") b.click("Basket  /  0")
b.click("Review") b.click("Negotiate") b.input(1,"2") b.input(2,"22s") capturePage("Propose7",b)
b.click("Send proposal") run(4)
s.click("Negotiations (1)") s.click("Review terms") capturePage("Terms7",s)
s.click("Decline") run(4)
local t=Y.talks()[1]
assert(t.endState=="Declined" and not Y.respond(t,true))
local o=B.search("902")[1]
t=assert(Y.offer(o,1,1000,{})) run(3)
Y.receive("Scribe-Test","WHISPER","UA "..t.id.." 1 "..B.pack(t.terms),now)
assert(not t.accept)
S.withdraw(lot) run(5)
assert(not Y.current(t) and not Y.respond(t,true))
quiet()
check("Fantasy Glass navigation, drawer, accessibility, proposal rejection, changed listings and wrong partner safety")
end
do
start7()
local Y=B.seven
local lot=stock7(s,"902",3,2400)
run(8)
local o=B.search("902")[1]
B.db.quotes={}
for i=0,11 do table.insert(B.db.quotes,{at=now-86400*math.floor(i/3),key="902",qty=1,fee=1000-i*10,realm=true}) end
B.db.supplies["902"]={rows={{key="901",qty=1}},yield=3,job=2}
B.s.prices["901"]=250
B.db.goals7.budget=5000 B.s.wishes={{key="902",qty=3}}
assert(Y.signal(o)=="High" and Y.craft(o):find("Craft costs less") and #Y.picks()==1)
local _,room=Y.budget(2400) assert(room==2600)
B.V.go("Picks7") capturePage("Picks7",b) b.click("Craft or buy") capturePage("Value7",b)
b.click("Back") b.click("Fill shopping list") assert(#B.s.cart==1)
B.command("checkout") capturePage("Checkout7",b) b.click("Confirm & reserve") run(4)
S.V.go("Line7") capturePage("Line7",s)
assert(S.net.approve(lot,S.s.waiting[lot.id][1])) run(6)
b.click("Meeting point") b.click("Inn") capturePage("Meet7",b) b.click("On my way") run(3)
assert(S.s.pin.there7.label=="Inn")
assert(not Y.waypoint({map=1}))
b.C_Map={SetUserWaypoint=function(p) b.marker=p end}
b.UiMapPoint={CreateFromCoordinates=function(map,x,y) return {map,x,y} end}
assert(Y.waypoint({map=42,x=5000,y=1200}) and b.marker[2]==.5)
B.closeReview(B.s.pin) B.outcome("Completed")
assert(#B.s.wishes==0 and #B.s.cart==0 and B.db.receipts[1].ref7)
local tip={lines={},AddLine=function(self,s) table.insert(self.lines,s) end}
Y.tooltip(tip,0,2) assert(#tip.lines==3)
B.command("bag") assert(B.V.page=="Edit" and #B.s.localOffers==0)
b.bags[2][1]="901" B.command("bag") assert(B.V.page=="Bags")
quiet()
check("Personal deals, trend data sufficiency, recipe comparison, budget, cart fill, checkout, optional waypoint and rechecked bag slot")
end
do
start7()
local Y=S.seven
S.command("products") s.input(1,"902") s.input(2,"3") s.input(3,"20s") s.click("Save product")
assert(Y.catalog("903",1,1000))
S.plus.saveList("Raid night",{{key="902",qty=3},{key="903",qty=1}})
s.click("Brand & offers") s.click("Alchemist") s.input(1,"Metalwork") s.input(2,"20") s.input(4,"10")
capturePage("Brand7",s) s.click("Save & start promotion") capturePage("Products7",s)
s.click("Bundles") s.input(1,"10") s.click("Create from list") s.click("Quote") s.click("Calculate")
capturePage("Quote7",s)
assert(S.V.data.t.total==5040)
S.db.receipts={{at=now,out={key="902",qty=2},sold=true,fee=1000,partner=B.me(),mats={}}}
local p=S.db.packs7[1]
assert(Y.quote(p.rows,10,"One player","Moon").total==4536)
S.db.prefs7.untilTime=now
assert(not Y.sell(p.rows,10,"Realm",nil,S.V.data.t))
s.click("Calculate") s.click("List   /   Realm") run(7)
assert(#B.search("")==2)
S.V.go("Sales7") capturePage("Sales7",s) s.click("Set targets")
s.input(1,"2g") s.input(2,"3g") s.input(3,"15g") s.click("Save targets")
assert(S.db.goals7.weekly==150000)
S.V.go("Honours7") capturePage("Honours7",s)
assert(S.six.openShop({title="Moonlit metals"})) run(7)
B.V.go("Stores6") b.click("Visit shop") capturePage("Store7",b)
assert(B.s.incoming7["Rforge-test"].style==3 and B.s.incoming7["Rforge-test"].badge=="Metalwork")
quiet()
check("Catalogue persistence fields, bundled lots, expiry, loyalty, ranked sales, goals, achievements and merchant banners")
end
do
start7()
B.plus.saveList("Flasks",{{key="902",qty=5},{key="903",qty=2}})
B.command("raid") capturePage("Raid7",b) b.click("Use weekly") b.click("Publish weekly targets") run(7)
capturePage("Standing7",b)
local Y=B.seven
assert(#S.seven.requests(true)==2 and #C.seven.requests(true)==0)
S.V.go("Needs7") capturePage("Needs7",s) s.click("Supply") s.click("Donate") s.click("Calculate")
capturePage("Supply7",s) s.click("Offer private lot") run(5)
local r
for _,v in ipairs(B.db.plans7) do if #Y.fills(v)>0 then r=v end end
assert(r)
B.V.go("Fill7",{r=r}) b.click("Review fill") b.click("Confirm & reserve") run(4)
local o=S.s.localOffers[1]
assert(S.net.approve(o,S.s.waiting[o.id][1])) run(4)
B.closeReview(B.s.pin) S.closeReview(S.s.pin) S.outcome("Completed") B.outcome("Completed")
S.V.go("Leaders7") s.click("Share my total") run(6)
assert(Y.leaders()[1].score==r.qty and #C.seven.leaders()==0)
local id=r.id r.ends=now run(6)
assert(id~=r.id and r.done==0)
quiet()
check("Guild raid templates, donations, private fulfillment, opt-in leaderboard and recurring cycle reset")
end
do
start7()
local lots={}
for i,k in ipairs({"901","902","903"}) do lots[i]=stock7(s,k,1,5000) end
run(12)
assert(#B.search("")==3)
S.withdraw(lots[2]) run(6)
assert(#B.search("")==2 and (S.net.stats.deltas or 0)>0)
S.net.realm.receive(B.me(),"WHISPER","ZF",now) run(6)
assert(#B.search("")==2)
quiet()
check("Compact Realm removal, unchanged exact revisions and full snapshot repair")
end
do
start7()
local d=S.db.exports6
stock7(s,"902",3,10000) stock7(c,"903",1,1500)
assert(S.six.openShop({title="Dusty Goods"}))
assert(S.six.start({key="901",qty=1},{},100000,10,true))
assert(S.seven.plan("902",4,500,7,true,"Moon","Guild flasks"))
run(12)
S.V.go("Export6") s.click("More schedules") capturePage("Exports7",s)
for _,k in ipairs({"Listing","Store","Auction","Supply","Weekly"}) do
    d[k]=true S.six.exports(now,true)
    local raw=assert(s["AetherExchange"..k.."Digest"],k)
    if saveExtra then saveExtra(k,raw) end
    d[k]=nil S.six.exports(now,true)
    assert(not s["AetherExchange"..k.."Digest"])
end
quiet()
check("Five extra Discord exports are opt-in, audience-specific and clear independently")
end


do
start7()
B.db.profile[1]=2
B.plus.learn("901",1,{{key="902",qty=4}},"Alchemy")
lot=stock7(s,"902",3,1200)
run(6)
assert(B.seven.picks()[1].reason=="Profession supply")
local o=B.search("902")[1]
local t=assert(B.seven.offer(o,2,500,{}))
run(4)
local u=S.s.talks[next(S.s.talks)]
assert(u)
local raw="UO "..u.id.." 1 "..u.untilTime.." "..S.pack(u.terms)
S.seven.receive(B.me(),"WHISPER",raw,now)
assert(u.seq==1 and #S.seven.talks()==1)
local backup=now now=u.untilTime+1
assert(not S.seven.respond(u,true) and not B.seven.current(t))
now=backup
for i=1,2 do
    local change=S.copy(lot) change.fee=1300+i
    assert(S.save(change,lot)) assert(S.net.list(lot,"Realm")) run(6)
end
assert(B.search("902")[1].repost7 and #B.db.quotes==2)
local c,_,risk=B.seven.signal(B.search("902")[1]) assert(risk and c=="Check outlier")
for _,r in ipairs(B.db.quotes) do r.at=now-4*86400 end
B.db.quotes[3]=B.copy(B.db.quotes[1])
assert(not B.six.rating(B.search("902")[1]).ref)
quiet()
check("Scanned profession names, replay and expiry rejection, rapid repricing warning, stale price reference exclusion")
end
do
start7()
local r=assert(B.seven.plan("902",3,2300,1,false,nil,"Ore"))
run(5)
local v=S.seven.requests(false)[1]
local o=assert(S.seven.supply(v,2,500)) run(4)
assert(B.seven.reserve(r,B.seven.fills(r)[1])) run(3)
assert(S.net.approve(o,S.s.waiting[o.id][1])) run(4)
assert(not B.seven.restart(r) and not B.seven.remove(r))
B.closeReview(B.s.pin) B.outcome("Cancelled") run(5)
assert(r.done==0 and not next(r.credits))
B.seven.pause(r) run(8)
assert(#S.seven.requests(false)==0 and not S.seven.supply(v,1,0))
assert(B.seven.post(r)) run(5)
local d=B.copy(B.db)
B.init(d)
assert(#B.db.plans7==1 and not next(B.s.live7))
quiet()
check("Cancel preserves quantity, pause withdraws stale offers, saved orders reload privately without holds")
end
do
start7()
S.db.board6=true
local o=stock7(s,"902",2,3500)
run(6)
assert(S.six.board())
S.withdraw(o) run(6)
local raw,n=S.six.board()
assert(n==0 and raw:find("0A2D$"))
s.rejectTo=b.name S.net.direct(B.me(),"B") run(4)
assert(S.net.blocked(B.me()))
s.rejectTo=nil
run(35)
B.net.realm.refresh(now)
run(15)
assert(not S.net.blocked(B.me()) and S.net.realm.has(B.me()))
quiet()
check("Empty public export clears old stock, and a new guild hello safely reopens a rejected route")
end
