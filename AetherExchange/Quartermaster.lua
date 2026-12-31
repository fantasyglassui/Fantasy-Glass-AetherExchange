local _,A=...
local Y,P,V,X=A.seven,A.plus,A.V,A.six
local pages,field,link=V.pages,X.field,P.link
local function result(page,ok,err)
    if ok then V.go(page) else V.say(err or "Check plan details.") end
end
local daily={[0]="Once",[1]="Daily",[7]="Weekly"}
local function scope(r) return r.guild and "Guild" or "Realm" end
local function pace(r)
    return r.done.." / "..r.qty.."   "..daily[r.days].."   "..(r.unit==0 and "Donation" or A.amount(r.unit).."/ea")
end
local function target(d,r)
    V.sub("Plan7",{item=r.key,qty=r.qty,unit=A.amount(r.unit),days=r.days,guild=r.guild and true,assign=r.assign,label=r.label})
end
pages.Plan7=function(d)
    d.days=d.days or (d.guild and 7 or 0)
    V.header(d.guild and "Guild quartermaster" or "Standing purchase order","One-time plans last 24 hours. Recurring targets reset on schedule while active. Resume sharing after login.")
    field(0,64,302,"ITEM LINK OR ID",d.item,function(v) d.item=v end,512)
    field(313,64,146,"TOTAL UNITS",d.qty or 1,function(v) d.qty=v end,5)
    field(470,64,276,"MAX PER UNIT   /   0 FOR DONATIONS",d.unit,function(v) d.unit=v end,25)
    field(0,134,361,"TITLE   /   SHARED",d.label,function(v) d.label=v end,32)
    if d.guild then
        field(372,134,374,"ASSIGN TO GUILD MEMBER   /   OPTIONAL",d.assign,function(v) d.assign=v end,90)
    end
    V.btn(0,204,206,"Audience   /   "..scope(d),function() d.guild=not d.guild d.assign=nil A.refresh() end)
    V.btn(216,204,207,"Repeat   /   "..daily[d.days],function() d.days=({[0]=1,[1]=7,[7]=0})[d.days] A.refresh() end)
    V.text(0,251,742,82,"Suppliers can offer part of the target. Review each whole lot before reserving. Only a recorded purchase reduces the remaining quantity. Assignments are visible to your guild.","dim")
    V.returnButton(d)
    V.btn(504,369,242,"Publish "..scope(d).." order",function()
        result("Standing7",Y.plan(d.item,tonumber(d.qty or 1),A.money(d.unit),d.days,d.guild,d.assign,d.label))
    end,true)
end
pages.Standing7=function()
    V.header("My purchase orders","Progress reflects your recorded purchases. Six live orders per audience. Click a title to reuse its settings.")
    local list=A.db.plans7
    if #list==0 then P.empty("What do you need?","Request an item once, replenish it daily, or set up a weekly guild target. Suppliers can fill it in parts.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=P.row(i,first,r,scope(r).."   "..pace(r))
        V.choice(50,y,283,49,function() target(nil,r) end)
        V.text(344,y,195,25,r.label~="" and r.label or r.assign or scope(r),"gold")
        local filled=r.done==r.qty
        V.small(344,y+26,201,filled and "Filled" or Y.active(r) and (#Y.fills(r).." matching lots") or "Paused","aqua")
        V.btn(551,y+11,181,"Manage order",function() V.sub("Fill7",{r=r}) end,true)
    end
    link(0,369,129,"My exchange","Desk7")
    V.btn(141,369,150,"New order",function() V.sub("Plan7") end,true)
    link(303,369,142,"Supply board","Needs7") link(456,369,136,"Guild prep","Raid7")
end
pages.Fill7=function(d)
    local r=d.r
    local list=Y.fills(r)
    V.header(A.title(r).."   /   "..pace(r),(r.label or "").."   "..scope(r).."   /   "..(r.assign or "Any supplier").."   /   "..math.max(0,math.ceil((r.ends-A.now())/3600)).." h left")
    if #list==0 then
        local t={}
        for _,name in ipairs(A.keys(r.credits)) do t[#t+1]=name.." x"..r.credits[name] end
        P.empty(r.done==r.qty and "Target met" or "No eligible lots",#t>0 and table.concat(t,", ") or "Matches must fit the remaining quantity, require no materials and stay within your unit cap.")
    end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local o=list[i] local k=o.seller:lower()
        local y=P.row(i,first,o.out,o.seller.."   /   "..A.amount(o.fee))
        V.btn(348,y+11,185,A.db.suppliers7[k] and "Preferred" or "Prefer supplier",function() A.db.suppliers7[k]=not A.db.suppliers7[k] or nil A.refresh() end)
        V.btn(546,y+11,186,"Review fill",function() V.go("Checkout7",{o=o,r=r}) end,true)
    end
    V.returnButton(d)
    local live=A.s.live7[r.id]
    V.btn(115,369,135,live and "Pause" or "Resume",function()
        if live then Y.pause(r) A.refresh() else result("Standing7",Y.post(r)) end
    end)
    V.btn(260,369,160,d.again and "Reset & post" or "New cycle",function()
        if d.again then result("Standing7",Y.restart(r)) else d.again=true A.refresh() V.say("Starts at zero and publishes with a new ID.") end
    end)
    V.btn(431,369,160,d.remove and "Confirm delete" or "Remove",function()
        if d.remove then result("Standing7",Y.remove(r)) else d.remove=true A.refresh() end
    end)
end
pages.Needs7=function(d)
    V.header(d.guild and "Guild requests" or "Supply board","Other players' active requests. Only offer unlocked stock that fits one handover.")
    local list=Y.requests(d.guild)
    if #list==0 then P.empty("No active requests","Standing orders from connected players and guild members appear here.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local r=list[i]
        local y=P.row(i,first,{key=r.key,qty=r.qty-r.done},r.owner.."   /   "..scope(r))
        V.text(332,y+1,256,25,pace(r),"gold")
        V.small(332,y+26,257,r.assign and "Assigned   /   "..r.assign or r.label,"aqua")
        if not r.assign or r.assign:lower()==A.me():lower() then
            V.btn(600,y+10,134,"Supply",function() V.sub("Supply7",{r=r,n=r.qty-r.done,unit=A.amount(r.unit)}) end,true)
        end
    end
    link(0,369,124,"My exchange","Desk7") link(134,369,152,"My orders","Standing7")
    V.btn(298,369,152,d.guild and "All requests" or "Guild only",function() d.guild=not d.guild V.offset=1 A.refresh() end)
    link(462,369,131,"Guild prep","Raid7")
end
pages.Supply7=function(d)
    local r=d.r
    V.header("Supply   /   "..r.owner,scope(r).."   /   "..r.label.."    "..pace(r))
    V.icon(9,65,r,63)
    V.colourItem(91,65,640,35,{key=r.key,qty=r.qty-r.done})
    local b=A.bags()
    V.small(91,104,650,"Unlocked in bags   /   "..(b and b[r.key] and b[r.key].count or 0),"aqua")
    field(0,156,203,"UNITS TO OFFER",d.n,function(v) d.n=v d.total=nil end,5)
    field(218,156,235,"FEE PER UNIT",d.unit,function(v) d.unit=v d.total=nil end,24)
    V.btn(470,177,115,"Donate",function() d.unit="0" d.total=nil A.refresh() end)
    V.btn(594,177,152,"Calculate",function()
        local n,u=tonumber(d.n),A.money(d.unit)
        if not A.int(n,1,r.qty-r.done) or not A.int(u,0,r.unit) then V.say("Check quantity and fee.") return end
        d.total=u*n A.refresh()
    end)
    V.text(0,232,739,79,d.total and ("Private listing   /   "..d.n.." units   /   Total "..A.amount(d.total)..". The buyer reviews and requests it. You approve the hold separately.") or "Set the partial or full quantity. Calculate before sending a private listing.","gold")
    V.returnButton(d)
    if d.total then V.btn(493,369,253,"Offer private lot",function()
        if not d.total then V.say("Calculate the fee again.") return end
        result("My stock",Y.supply(r,tonumber(d.n),A.money(d.unit)))
    end,true) end
end
function Y.template(list,unit)
    local rows=list.rows
    if not X.guild() or not A.int(unit,0,A.MAX) or #rows==0 or #rows>6 or not X.validText(list.name,32) or #A.db.plans7+#rows>30 then return nil,"Use 1-6 items, a short name, a valid cap and available guild slots." end
    local n=0
    for _,r in pairs(A.s.live7) do if r.guild then n=n+1 end end
    if n+#rows>6 then return nil,"Pause existing guild plans to make room." end
    for _,row in ipairs(rows) do
        if not A.row(row.key,row.qty) or row.qty*unit>A.MAX then return nil,"Check item data and fee limits." end
    end
    local added={}
    for _,row in ipairs(rows) do
        local r,err=Y.plan(row.key,row.qty,unit,7,true,nil,list.name)
        if not r then for _,v in ipairs(added) do Y.remove(v) end return nil,err end
        added[#added+1]=r
    end
    return true
end
pages.Raid7=function()
    V.header("Guild quartermaster","Use a saved shopping list as a weekly raid template. Guild members can donate or supply part of each target.")
    local list=A.db.shopping
    if #list==0 then P.empty("Prepare for the next raid","In Shopping lists, add up to six supplies and save the list. Or assign one item to a crafter below.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local l=list[i] local y=65+(i-first)*58
        V.bar(0,y,746,54,"base") V.text(10,y+1,526,24,l.name,"gold") V.small(10,y+26,512,A.list(l.rows))
        V.btn(550,y+10,181,"Use weekly",function() V.sub("Template7",{l=l,fee="0"}) end)
    end
    link(0,369,122,"My orders","Standing7")
    V.btn(131,369,120,"Assign",function() V.sub("Plan7",{guild=true}) end,true)
    link(263,369,142,"Shopping lists","Wishes") link(418,369,172,"Contributions","Leaders7")
    V.btn(545,0,201,"Guild requests",function() V.go("Needs7",{guild=true}) end)
end
pages.Template7=function(d)
    V.header("Weekly   /   "..d.l.name,"Each line becomes a guild request. A zero cap requests donations only.")
    for i=1,math.min(6,#d.l.rows) do
        local row=d.l.rows[i] local y=59+(i-1)*41
        V.icon(2,y,row,36) V.colourItem(51,y,674,35,row)
    end
    field(0,309,386,"CAP PER UNIT FOR EACH ITEM",d.fee,function(v) d.fee=v end,24)
    V.returnButton(d)
    V.btn(480,369,266,"Publish weekly targets",function() result("Standing7",Y.template(d.l,A.money(d.fee))) end,true)
end
pages.Leaders7=function()
    local pref=A.db.prefs7
    V.header("Guild contributions","Units supplied in seven days. Opt-in totals are self-reported from retained supply receipts and are cosmetic.")
    local list=Y.leaders()
    local first,last=V.pager(608,369,#list,5)
    if #list==0 then P.empty("No shared totals","Enable trade history and choose Share my total to publish your count to your current guild.") end
    for i=first,last do
        local r=list[i] local y=65+(i-first)*58 local k=r.owner:lower()
        V.bar(0,y,746,53,"base") V.text(16,y,357,53,i.."    "..r.owner,"aqua")
        V.text(390,y,130,53,r.score.." units","gold")
        if r.owner~=A.me() then
            V.btn(548,y+11,180,A.db.suppliers7[k] and "Preferred" or "Prefer supplier",function() A.db.suppliers7[k]=not A.db.suppliers7[k] or nil A.refresh() end)
        end
    end
    link(0,369,142,"Guild prep","Raid7")
    V.btn(157,369,222,pref.share and "Hide my total" or "Share my total",function()
        if not A.db.keepHistory and not pref.share then V.say("Turn on history first.") return end
        pref.share=not pref.share Y.mark(true) A.refresh()
    end)
    link(393,369,196,"Guild discounts","MyShop6")
end
