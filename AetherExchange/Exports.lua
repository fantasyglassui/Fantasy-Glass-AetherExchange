local _,A=...
local V,X=A.V,A.six
local kinds={"Merchant","Guild","Price","Listing","Store","Auction","Supply","Weekly"}
local function save(k,when,lines)
    local text
    if lines then
        lines[1]="AetherExchange 7.0.0  /  "..k.." summary  /  "..(A.call(date,"%Y-%m-%d %H:%M",when) or tostring(when)).." local time"
        local raw=table.concat(lines,"\n")
        text="AEX7:"..when..":"..raw:gsub(".",function(c) return string.format("%02X",c:byte()) end)
    end
    _G["AetherExchange"..k.."Digest"]=text
end
function X.priceHit(o,cost)
    if A.db.exports6.Price and o.channel=="REALM" and A.plus.lot(o) then
        A.s.priceHit6={key=o.out.key,qty=o.out.qty,total=cost,at=A.now(),expires=o.expires}
    end
end
function X.exports(now,force)
    local s,d=A.s,A.db.exports6
    if not force and s.nextExport and now<s.nextExport then return end
    s.nextExport=now+45
    for _,k in ipairs(kinds) do save(k) end
    if d.Merchant and A.db.keepHistory then
        local today,week=A.totals()
        local count=0
        for _,r in ipairs(A.db.receipts) do
            if r.sold and math.floor(r.at/86400)>=math.floor(now/86400)-6 then count=count+1 end
        end
        save("Merchant",now,{"","Seven UTC days of recorded sale fees","Fees  "..A.amount(week),"Recent sale receipts  "..count})
    end
    local project=A.plus.mine()
    if d.Guild and project and project.guild and project.guildName==X.guild() and project.expires>now then
        local rows={"","Guild project #"..project.id}
        for _,l in ipairs(project.lines) do
            rows[#rows+1]="Item "..l.out.key.." x"..l.out.qty.."  /  "..A.plus.states[l.status]
        end
        save("Guild",now,rows)
    end
    if d.Listing and A.net.realm.enabled() then
        local rows={"","My Realm lots","Recheck availability in game"}
        for _,o in ipairs(s.localOffers) do
            if o.route and o.route.REALM and o.status=="Available" and A.available(o,now) and #rows<7 then
                rows[#rows+1]="Item "..o.out.key.." x"..o.out.qty.."  /  "..A.amount(o.fee).."  /  Materials "..#o.mats
            end
        end
        if #rows>3 then save("Listing",now,rows) end
    end
    local shop=s.shop6
    if d.Store and shop and not shop.guild and X.visible(shop) then
        save("Store",now,{"","Realm storefront","Shop  "..shop.title,"Merchant  "..A.me(),"Stock lots  "..#X.stock(shop)})
    end
    local auction=s.round6
    if d.Auction and auction and auction.auction>now and A.net.realm.enabled() then
        save("Auction",now,{"","Realm reverse auction","Item "..auction.out.key.." x"..auction.out.qty,
            "Budget  "..A.amount(auction.fee),"Ends  "..auction.auction})
    end
    if d.Supply and X.guild() then
        local rows={"","Guild preparation","Recorded units / target"}
        for _,r in ipairs(A.db.plans7) do
            if r.guild==X.guild() and s.live7[r.id] and #rows<9 then rows[#rows+1]="Item "..r.key.."  /  "..r.done.." / "..r.qty end
        end
        if #rows>3 then save("Supply",now,rows) end
    end
    if d.Weekly and A.net.realm.enabled() then
        local rows={"","Weekly Realm gazette","Public asks / requested units"}
        local map=X.pulse()
        local keys=A.keys(map)
        table.sort(keys,function(a,b) return map[a].asks+map[a].want>map[b].asks+map[b].want end)
        for _,k in ipairs(keys) do
            local r=map[k]
            if #rows<7 and r.asks+r.want>0 then rows[#rows+1]="Item "..k.."  /  "..r.asks.." / "..r.want end
        end
        if #rows>3 then save("Weekly",now,rows) end
    end
    local hit=s.priceHit6
    if d.Price and hit and hit.expires>now and A.net.realm.enabled() then
        save("Price",hit.at,{"","Public Realm price alert","Item "..hit.key.." x"..hit.qty,"Observed lot cost  "..A.amount(hit.total)})
    end
end
local f=CreateFrame("Frame")
f:RegisterEvent("PLAYER_LOGOUT")
V.pages.Export6=function(d)
    V.header("Discord exports","Select only reports you want to share. Each schedule needs its own preview and confirmation in the sender.")
    local opts={{"Realm","Public listings and buy orders. No seller names."},{"Merchant","Private sale fees and receipt count for seven UTC days."},
        {"Guild","Your guild project item IDs, quantities and progress."},{"Price","Latest public lot matching a fee or total alert. No names."}}
    V.btn(519,0,227,d.more and "Standard reports" or "More schedules",function() d.more=not d.more A.refresh() end)
    if d.more then opts={{"Listing","Up to four active public lots and fee totals."},{"Store","Public shop name, your character name and lot count."},
        {"Auction","Active reverse auction budget and closing time."},{"Supply","Guild quantities requested and received."},{"Weekly","Top public items by asks and demand this week."}} end
    for i,opt in ipairs(opts) do
        local key=opt[1]
        local on=key=="Realm" and A.db.exportRealm or A.db.exports6[key]
        local y=58+(i-1)*51
        V.bar(0,y,746,48,"base")
        V.text(11,y,116,48,key,"gold")
        V.text(137,y,425,48,opt[2])
        V.btn(581,y+9,152,on and "Enabled" or "Off",function()
            if key=="Realm" then A.db.exportRealm=not on A.plus.export()
            else
                A.db.exports6[key]=not on
                if key=="Price" then A.s.priceHit6=nil end
                X.exports(A.now(),true)
            end
            A.refresh()
        end,on)
    end
    V.small(0,320,741,"Reload or log out to update disk. Stop the sender first to disable delivery. Trade disputes are manual only.","aqua")
    A.plus.link(0,369,110,"Home","Home")
    A.plus.link(124,369,209,"Sender instructions","Schedule")
    V.btn(507,369,239,"Manual Discord report",function() V.discord() end)
end

-- Separate opt-in snapshot for the optional community board. Never include direct or guild listings.
function X.board()
    local now=A.now()
    local rows={}
    if A.net.realm.enabled() then
        for _,o in ipairs(A.s.localOffers) do
            if o.route and o.route.REALM and o.status=="Available" and A.available(o,now) then
                local name=A.title(o.out):gsub("[%c|]"," ")
                local line={o.id,o.rev,o.out.key,o.out.qty,o.fee,name}
                for _,m in ipairs(o.mats) do line[#line+1]=m.key.."x"..m.qty end
                rows[#rows+1]=table.concat(line,"|")
            end
        end
    end
    if #rows==0 and not (A.db.board6 and A.net.realm.enabled()) then return end
    local body=A.me().."\n"..(#rows>0 and table.concat(rows,"\n") or "-")
    return "BOARD7:"..now..":"..body:gsub(".",function(c) return string.format("%02X",c:byte()) end),#rows
end
f:SetScript("OnEvent",function()
    if A.db and A.s then
        X.exports(A.now(),true)
        AetherExchangeBoardDigest=nil
        if A.db.board6 then AetherExchangeBoardDigest=X.board() end
    end
end)
V.pages.Offline6=function()
    V.header("Offline community board","Optional companion. The live Realm market works independently.")
    local body,n=X.board()
    local steps={
        "List ready stock on Realm. Only your character name and public stock terms are eligible. "..(n or 0).." lots now.",
        "Enable the export and reload before the listings expire. The board reads a copy from your character's AetherExchange.lua file.",
        "Open the private community board in your browser, sign in and select your file. Check the preview before publishing. Remove stale listings there.",
        "A published snapshot lasts up to 48 hours. Reconfirm stock and price in game. The board cannot hold items, prove a trade or send anything in WoW."
    }
    for i,t in ipairs(steps) do
        local y=59+(i-1)*74
        V.bar(0,y,746,69,"base") V.center(0,y,47,69,tostring(i),"gold","GameFontNormalLarge")
        V.text(55,y,680,69,t)
    end
    A.plus.link(0,369,120,"Home","Home")
    V.btn(408,369,338,A.db.board6 and "Disable board export" or "Enable board export",function()
        A.db.board6=not A.db.board6 AetherExchangeBoardDigest=A.db.board6 and body or nil A.refresh()
    end,A.db.board6)
end
