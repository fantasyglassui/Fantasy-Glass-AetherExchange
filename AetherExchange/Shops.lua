local _,A=...
local V,X,P=A.V,A.six,A.plus
local link,field,pages=P.link,X.field,V.pages
local function scope(v) return v.guild and "Guild" or "Realm" end
pages.MyShop6=function(d)
    local shop=A.s.shop6
    d.form=d.form or A.copy(A.db.shop6)
    local v=d.form
    V.header("My storefront",shop and "Published to "..scope(shop)..". Closing the storefront leaves individual listings active." or
        "Open for 15 minutes. Your two profile professions and matching live stock appear in this shop.")
    link(355,0,186,"Banner & offers","Brand7")
    V.btn(554,0,192,"Edit professions",function() V.profile(A.me(),true) end)
    field(0,58,415,"SHOP NAME",v.title,function(t) v.title=t end,32)
    field(427,58,319,"OPENING HOURS / TIME ZONE",v.hours,function(t) v.hours=t end,30)
    field(0,117,746,"DESCRIPTION    /    NO LINKS OR PRIVATE INFORMATION",v.desc,function(t) v.desc=t end,88)
    V.btn(0,188,216,"Status   /   "..X.status[v.state or 1],function() v.state=(v.state or 1)%3+1 A.refresh() end)
    V.btn(225,188,215,"Shop   /   "..scope(v),function() v.guild=not v.guild or nil A.refresh() end)
    V.btn(449,188,297,v.share and "Share confirmed count" or "Keep my count private",function() v.share=not v.share A.refresh() end,v.share)
    if v.guild then
        field(0,227,215,"GUILD DISCOUNT %",v.cut or 0,function(t) v.cut=t end,2)
        V.text(229,233,509,50,"Applies when pricing new guild lots under Price tiers. Existing fees stay fixed.","aqua")
    else
        V.text(0,228,735,56,"Local badge   /   "..X.badge(X.sales()).."     /     "..X.sales().." partner confirmations. Shared counts are seller claims.","dim")
    end
    link(0,309,172,"Price tiers","Tiers6") link(183,309,176,"Customers","Customers6")
    link(371,309,182,"Restock","Restock6") link(565,309,181,"My stock","My stock")
    link(0,369,100,"Home","Home")
    link(108,369,144,"Storefronts","Stores6")
    if shop then V.btn(261,369,177,"Close shop",function() X.closeShop() A.refresh() end) end
    V.btn(446,369,300,(shop and "Update " or "Publish ")..scope(v).." shop",function()
        local ok,why=X.openShop(v)
        if ok then V.go("MyShop6") V.say("Shop published. List items separately for the same audience.","aqua") else V.say(why) end
    end,true)
end
pages.Stores6=function(d)
    V.header(d.guild and "Guild suppliers" or "Storefronts","Shop names, badges and hours are self-reported. Check exact listing terms before buying.")
    V.btn(373,0,178,d.guild and "All shops" or "Guild suppliers",function() d.guild=not d.guild V.offset=1 A.refresh() end)
    link(562,0,184,"My storefront","MyShop6",true)
    local list=X.shops(d.guild)
    if #list==0 then P.empty("No matching shops","Other merchants appear here when they open a storefront. Browse can still show individual listings.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local v=list[i]
        local y=62+(i-first)*59
        V.bar(0,y,746,55,"base")
        V.text(10,y,274,27,v.title,"gold")
        V.small(10,y+27,277,v.seller)
        V.text(296,y,302,27,scope(v).."   /   "..X.status[v.state].."   /   "..#X.stock(v).." lots","aqua")
        V.small(296,y+27,294,A.jobs[v.job].."    /    "..A.jobs[v.job2])
        V.btn(598,y+11,138,"Visit shop",function() V.sub("Store6",{who=v.seller}) end)
    end
    link(0,369,124,"Home","Home") link(137,369,178,"Guild economy","Guild6") link(326,369,163,"Browse","Find gear")
end
pages.Store6=function(d)
    V.returnButton(d)
    local v=A.s.stores6[d.who:lower()]
    if not X.visible(v) then V.header("This shop is closed","Check live listings for remaining stock.") return end
    local f=A.s.incoming7[(v.guild and "G" or "R")..d.who:lower()]
    local style=f and f.untilTime>A.now() and f.style or 0
    V.bar(0,0,746,54,"base")
    V.image(style>0 and (style-1)%3+1 or 2,2,1,51)
    V.text(62,0,465,29,v.title..(style>0 and f.badge~="" and "    /    "..f.badge or ""),"gold","GameFontNormalLarge")
    V.small(62,33,678,v.seller.."    /    "..scope(v).."    /    "..X.status[v.state].."    /    "..(v.hours~="" and v.hours or "No hours listed"),"aqua")
    V.btn(536,0,210,A.db.sellers[v.seller:lower()] and "Remove favourite" or "Favourite shop",function()
        local k=v.seller:lower() A.db.sellers[k]=not A.db.sellers[k] and v.seller or nil A.refresh()
    end)
    V.text(0,54,739,39,v.desc,"text")
    V.small(0,99,737,(A.seven.styles[style] and A.seven.styles[style].."   /   " or "")..A.jobs[v.job].."   /   "..A.jobs[v.job2].."     /     "..(v.claim>0 and "Seller claims "..v.claim.." confirmed ("..X.badge(v.claim)..")" or "No shared badge")..
        (v.guild and "    /    "..v.cut.."% on eligible new lots" or ""),"gold")
    local list=X.stock(v)
    local first,last=V.pager(608,369,#list,4)
    if #list==0 then P.empty("No live lots","The storefront is open. Stock must be listed separately.") end
    for i=first,last do
        local o=list[i]
        local y=P.row(i,first,o.out,#o.mats.." material types",124)
        V.text(350,y,208,50,"Fee   "..A.amount(o.fee),"gold")
        V.btn(569,y+11,164,"Review",function() V.showOffer(o,"Find gear","Stores6") end,true)
    end
    V.btn(120,369,174,"Seller details",function() V.sub("Person",{who=v.seller}) end)
    V.btn(306,369,190,"Request a craft",function() V.newOrder(v.guild) end)
    V.say("Displayed fees are final. A craft request publishes to the selected audience.","dim")
end
pages.Tiers6=function(d)
    V.header("Price tiers","Publish a whole lot at one fixed fee. Bulk discounts apply first, then eligible guild discounts.")
    local function edit(k) return function(t) d[k]=t d.preview=nil end end
    field(0,59,305,"ITEM LINK OR ID",d.item,edit("item"))
    field(316,59,103,"QUANTITY",d.qty or 1,edit("qty"),5)
    field(431,59,315,"BASE FEE PER UNIT",d.unit,edit("unit"),24)
    field(0,124,172,"BULK STARTS AT",d.turn or 5,edit("turn"),5)
    field(184,124,150,"DISCOUNT %",d.off or 0,edit("off"),2)
    field(347,124,399,"PRESET NAME",d.name,edit("name"),28)
    V.btn(0,196,204,"Audience   /   "..scope(d),function() d.guild=not d.guild d.preview=nil A.refresh() end)
    V.btn(217,196,161,"Save preset",function()
        local ok,why=X.preset(d)
        if ok then V.go("Presets6") else V.say(why) end
    end)
    link(390,196,161,"Load preset","Presets6")
    V.btn(563,196,183,"Calculate price",function()
        local t,why=X.price(d)
        if not t then V.say(why) return end
        t.scope=scope(d) d.preview=t A.refresh()
    end,true)
    local t=d.preview
    if t then
        V.inset(0,247,746,100,"aqua")
        V.icon(13,270,t.out,50)
        V.text(78,256,648,36,A.showItem(t.out).."    /    "..A.amount(t.fee).." total","gold","GameFontNormalLarge")
        V.text(78,296,648,32,t.bulk.."% bulk    /    "..t.guildCut.."% guild    /    "..scope(d).."    /    No buyer materials","aqua")
        V.btn(477,369,269,"List "..scope(d).." lot",function()
            local ok,msg=X.list(d,t)
            if ok then V.go("My stock") else V.say(msg) end
        end,true)
    else V.text(0,257,727,75,"For member prices, open a guild storefront first. Review the calculated lot before listing it. One active listing per exact variant.","dim") end
    link(0,369,175,"My storefront","MyShop6")
end
pages.Presets6=function()
    V.header("Saved price presets","Choose a preset to review a fresh listing. No price changes are automatic.")
    local list=A.db.presets6
    if #list==0 then P.empty("No presets yet","Give a price tier a name and save it here.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local v=list[i]
        local y=P.row(i,first,{key=v.item,qty=tonumber(v.qty) or 1},v.name)
        V.text(352,y,159,51,v.unit.." each","gold")
        V.btn(517,y+10,99,"Use",function() V.go("Tiers6",A.copy(v)) end,true)
        V.btn(625,y+10,110,"Delete",function() table.remove(list,i) A.refresh() end)
    end
    link(0,369,166,"Price tiers","Tiers6")
end
pages.Customers6=function(d)
    local guild=d.guild and X.guild()
    V.header(d.guild and "Guild contributions" or "Customer history",d.guild and
        "Your guild project receipts by supplier. Check partner confirmations separately." or
        "Completed sales from the last 100 receipts. Multiple sales identify returning buyers.")
    local list=d.guild and not guild and {} or X.customers(guild)
    local first,last=V.pager(608,369,#list,5)
    if #list==0 then P.empty("No receipts yet","Record completed trades with history enabled to see your own totals.") end
    for i=first,last do
        local r=list[i]
        local y=62+(i-first)*58
        V.bar(0,y,746,54,"base")
        V.text(12,y+1,273,27,r.who,"aqua")
        V.small(12,y+28,270,r.n.." trades    /    "..r.both.." both confirmed")
        V.text(302,y,275,52,r.units.." units    /    "..A.amount(r.fees),"gold")
        V.btn(582,y+11,151,"Receipts",function() V.sub("ProofLog",{who=r.who}) end)
    end
    link(0,369,201,d.guild and "Guild economy" or "My storefront",d.guild and "Guild6" or "MyShop6")
end
pages.Guild6=function()
    V.header("Guild economy",X.guild() or "Join a guild to share projects and publish guild listings.")
    local actions={
        {"Guild suppliers",function() V.go("Stores6",{guild=true}) end},{"Guild storefront",function()
            local form=A.copy(A.db.shop6) form.guild=true V.go("MyShop6",{form=form})
        end},{"Guild stock",function() V.go("Guild",{stock=true}) end},
        {"Request material",function() V.newOrder(true) end},{"Raid consumables",function() V.go("Raid6",{players="10",uses="1",fee="0"}) end},
        {"Guild project",function() V.go("BuildProject",{guild=true,rows={}}) end},{"Track projects",function() V.go("Projects") end},
        {"Contributions",function() V.go("Customers6",{guild=true}) end},{"Member prices",function() V.go("Tiers6",{guild=true}) end}
    }
    for i,r in ipairs(actions) do
        local x,y=(i-1)%3*252,69+math.floor((i-1)/3)*94
        V.inset(x,y,242,81,i<4 and "gold" or "aqua")
        V.btn(x+12,y+21,218,r[1],r[2],i==1,38)
    end
    link(0,369,134,"Home","Home") link(146,369,165,"Guild board","Guild")
end
pages.Raid6=function(d)
    V.header("Raid consumables","Enter two to five item IDs separated by spaces. Quantities subtract items already in your bags.")
    field(0,63,738,"ITEM IDS",d.ids,function(t) d.ids=t end,150)
    field(0,135,162,"PLAYERS",d.players,function(t) d.players=t end,2)
    field(175,135,197,"UNITS PER PLAYER",d.uses,function(t) d.uses=t end,3)
    field(386,135,353,"MAX FEE PER MISSING LOT",d.fee,function(t) d.fee=t end,24)
    V.text(0,225,711,72,"Review each shortage before publication. A single missing item opens a guild order. Larger batches must still fit one trade per line.","dim")
    link(0,369,193,"Guild economy","Guild6")
    V.btn(488,369,258,"Prepare requirements",function()
        local n,u,fee=tonumber(d.players),tonumber(d.uses),A.money(d.fee)
        local rows,seen={},{}
        local bags=A.bags()
        if not bags or bags.unknown then V.say("Cannot check bags.") return end
        if not A.int(n,1,40) or not A.int(u,1,999) or not fee then V.say("Check raid size, units and fee.") return end
        for id in (d.ids or ""):gmatch("[^,%s]+") do
            local k=A.key(id)
            if not k or seen[k] or #A.keys(seen)>=5 then V.say("Choose up to five different items.") return end
            seen[k]=true
            local qty=n*u-(bags[k] and bags[k].count or 0)
            if qty>0 then rows[#rows+1]={out={key=k,qty=qty},fee=fee,mats={}} end
        end
        if #rows==0 then V.say(next(seen) and "No shortages." or "Enter at least one item.") return end
        if #rows==1 then
            V.go("Edit",{order=true,guild=true,tab="Requests",seller=A.me(),out=rows[1].out.key,quantity=tostring(rows[1].out.qty),fee=A.amount(fee),mats={},mat="",n="1"})
        else V.go("BuildProject",{rows=rows,guild=true}) end
    end,true)
end
