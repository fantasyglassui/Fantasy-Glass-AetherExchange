local _,A=...
local V,P=A.V,A.plus
local pages=V.pages
local function scope(v) return v.guild and "Guild project" or "Realm contract" end
local function order(o,mine) V.go("Commission",{tab="Requests",o=o,mine=mine}) end
pages.Matches5=function(d)
    local list={}
    for _,m in ipairs(P.match()) do if not d.mode or d.mode==(m.lot and "Buy" or "Sell") then list[#list+1]=m end end
    V.header("Live matches","Check the original order and price before responding. Matches never reserve or send offers.")
    for i,t in ipairs({"All","Buy","Sell"}) do
        V.btn(405+(i-1)*116,0,109,t,function() d.mode=t~="All" and t or nil V.offset=1 A.refresh() end,(d.mode or "All")==t)
    end
    if #list==0 then P.empty("No live matches","Post a buy order to find sellers automatically. To see buyers, keep finished stock in bags or scan your professions.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local m=list[i]
        local o=m.lot or m.order
        local y=P.row(i,first,o.out,m.label.."   /   "..o.seller)
        V.text(355,y+1,222,24,(m.lot and "Fee   " or "Budget   ")..A.amount(o.fee),"gold")
        V.timer(355,y+29,223,o)
        V.btn(588,y+12,148,m.lot and "Review stock" or "View order",function()
            if m.lot then V.showOffer(o,"Find gear","Matches5") else order(o) end
        end,true)
    end
    P.footer() P.link(147,369,155,"Scan recipes","Recipes") P.link(315,369,152,"Projects","Projects")
end
pages.Projects=function()
    V.header("Projects & contracts","Coordinate multiple buy orders. Reserve and review each line in a separate trade.")
    V.btn(536,0,210,"New project",function() V.go("BuildProject",{rows={}}) end,true)
    local list={}
    for _,v in pairs(A.s.projects) do if not v.closed then list[#list+1]=v end end
    table.sort(list,function(a,b) if a.mine~=b.mine then return a.mine==true end return a.id>b.id end)
    if #list==0 then P.empty("Coordinate a craft","Post a Realm contract or a guild project for two to five items. Crafters can quote the whole set or individual jobs.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local v=list[i]
        local done,active=0,0
        for _,l in ipairs(v.lines) do
            if l.status=="D" then done=done+1 elseif l.status=="R" or l.status=="H" then active=active+1 end
        end
        local y=P.row(i,first,v.lines[1].out,scope(v).."   /   "..(v.mine and "Your project" or v.seller))
        V.text(349,y+2,227,23,done.."/"..#v.lines.." delivered    /    "..active.." active","gold")
        V.timer(349,y+29,219,v,true)
        V.btn(580,y+12,153,"View project",function() V.go("Project",{key=A.ref(v)}) end)
    end
    P.footer() P.link(146,369,155,"Guild board","Guild") P.link(313,369,159,"Quotes & queue","Queue")
end
local function add(d,r)
    if #d.rows>=5 then V.say("Five items per project.") return end
    for _,v in ipairs(d.rows) do if v.out.key==r.out.key then V.say("Already added. Combine matching quantities.") return end end
    d.rows[#d.rows+1]={out=A.copy(r.out),mats=A.copy(r.mats),fee=r.fee} d.confirm=nil
    return true
end
pages.BuildProject=function(d)
    V.header("New project","One maximum fee per item. Use a saved template to include a material list.")
    V.btn(501,0,245,d.guild and "Audience   /   Guild only" or "Audience   /   Realm",function() d.guild=not d.guild d.confirm=nil A.refresh() end)
    V.small(0,62,250,"FINISHED ITEM","gold") V.small(260,62,78,"QUANTITY","gold") V.small(344,62,129,"MAXIMUM FEE","gold")
    V.drop(V.input(0,83,249,d.item,function(v) d.item=v end),function(v) d.item=v end)
    V.input(259,83,74,d.qty or "1",function(v) d.qty=v end,nil,5)
    V.input(342,83,139,d.fee,function(v) d.fee=v end,nil,24)
    V.btn(491,83,98,"Add",function()
        local r,err=A.row(d.item,tonumber(d.qty or 1))
        if not r then V.say(err) return end
        local fee=A.money(d.fee)
        if not fee then V.say("Enter a maximum fee such as 3g or 0.") return end
        if add(d,{out=r,fee=fee,mats={}}) then d.item="" d.qty="1" d.fee="" A.refresh() end
    end)
    V.btn(599,83,147,"Add template",function() V.sub("PickTemplate") end)
    if #d.rows==0 then P.empty("Add finished items","Manual lines are fee-only. Use Add template for buyer materials. Check the audience and terms before publishing.") end
    for i,r in ipairs(d.rows) do
        local y=123+(i-1)*47
        V.bar(0,y,746,44,"base") V.icon(5,y+4,r.out,36)
        V.colourItem(49,y,265,44,r.out)
        V.text(324,y,139,44,A.amount(r.fee),"gold")
        V.btn(472,y+7,140,#r.mats.." materials",function() V.sub("ProjectTerms",{row=r}) end)
        V.btn(620,y+7,117,"Remove",function() table.remove(d.rows,i) d.confirm=nil A.refresh() end)
    end
    V.back("Projects")
    V.btn(474,369,272,d.confirm and "Confirm publication" or "Publish "..(d.guild and "guild project" or "Realm contract"),function()
        if A.trim(d.item)~="" or A.trim(d.fee)~="" then V.say("Add or clear the unfinished line first.") return end
        if #d.rows<2 then V.say("Add at least two different outputs.") return end
        if not d.confirm then d.confirm=true A.refresh() V.say("Review audience, fees and materials. Each line will publish for 15 minutes.") return end
        local v,why=P.publish(d.rows,d.guild)
        if v then V.go("Project",{key=A.ref(v)}) else d.confirm=nil A.refresh() V.say(why) end
    end,true)
end
pages.PickTemplate=function(d)
    V.header("Choose project terms","The template fee becomes your maximum. Buyer materials are exchanged at handover.")
    V.returnButton(d)
    local list=A.db.templates
    if #list==0 then P.empty("No templates yet","Save reusable terms in the Sell editor first.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local t=list[i]
        local y=P.row(i,first,t.out,#t.mats.." material types")
        V.text(358,y,180,53,A.amount(t.fee),"gold")
        V.btn(573,y+12,159,"Add terms",function() if add(d.values,t) then V.restore(d) end end)
    end
end
pages.ProjectTerms=function(d)
    V.header(A.showItem(d.row.out),"Maximum fee    "..A.amount(d.row.fee).."     /     Materials at handover")
    V.returnButton(d)
    local list=d.row.mats
    local first,last=V.pager(608,369,#list,6)
    if #list==0 then V.text(0,110,390,30,"Fee only","dim") end
    for i=first,last do local r=list[i] local y=63+(i-first)*49 V.icon(5,y,r,40) V.text(58,y,666,40,A.showItem(r)) end
end
pages.Project=function(d)
    local v=A.s.projects[d.key]
    V.back("Projects")
    if not v or v.closed then V.header("Project closed","Open the queue for outstanding reservations.") return end
    V.header(scope(v).."   /   "..v.seller,"The buyer reports progress. Wait for a confirmed reservation before crafting.")
    V.timer(605,7,139,v,true)
    for i,l in ipairs(v.lines) do
        local o=P.order(v,l)
        local y=P.row(i,1,l.out,P.states[l.status]..(l.status=="O" and not o and "    /    Syncing" or ""))
        V.text(360,y,188,52,"Up to "..A.amount(l.fee),"gold")
        if o then V.btn(570,y+11,164,"View order",function() order(o,v.mine) end)
        elseif l.status=="R" then P.link(570,y+11,164,"View queue","Queue")
        elseif l.status=="H" then P.link(570,y+11,164,"Orders","Requests") end
    end
    if v.mine then
        V.btn(121,369,170,d.confirm and "Confirm close" or "End project",function()
            if not d.confirm then d.confirm=true A.refresh() V.say("Closing cancels unfilled orders and outstanding crafting reservations.") return end
            local ok,err=P.closeProject(v)
            if not ok then V.say(err) else V.go("Projects") end
        end)
        V.btn(523,369,223,"Full quotes ("..#P.sets(v)..")",function() V.sub("FullQuotes",{key=d.key}) end,true)
    else
        V.btn(524,369,222,"Quote entire set",function() V.sub("SetOffer",{key=d.key,fees={},rev=v.rev}) end,true)
    end
    P.link(302,369,177,"Quotes & queue","Queue")
end
pages.SetOffer=function(d)
    local v=A.s.projects[d.key]
    V.returnButton(d)
    if not v or v.rev~=d.rev then V.header("Contract changed","Return to the project to check open jobs.") return end
    V.header("Quote the full set","Review each line. Each job is accepted independently and requires a separate trade.")
    for i,l in ipairs(v.lines) do
        local o=P.order(v,l)
        local y=P.row(i,1,l.out,o and ("Materials    "..A.list(o.mats)) or "Order unavailable")
        local idx=i
        V.btn(351,y+10,135,"Full terms",function()
            if o then V.sub("ProjectTerms",{row=o}) else V.say("Check the project again.") end
        end)
        V.input(495,y+10,235,d.fees[i] or A.amount(l.fee),function(t) d.fees[idx]=t end)
    end
    V.btn(514,369,232,"Submit all quotes",function()
        local fees={}
        for i,l in ipairs(v.lines) do fees[i]=A.money(d.fees[i] or A.amount(l.fee)) end
        local ok,err=P.quoteSet(v,fees)
        if ok then V.go("Queue") else V.say(err) end
    end,true)
end
pages.FullQuotes=function(d)
    local v=A.s.projects[d.key]
    V.returnButton(d)
    if not v or v.closed then V.header("Project closed") return end
    V.header("Complete sets","Sorted by total fees. Confirmations arrive separately. Check every job in the queue.")
    local list=P.sets(v)
    if #list==0 then P.empty("No complete set yet","Review individual quotes in the queue. Buyers can select different crafters for different items.") end
    local first,last=V.pager(608,369,#list,5)
    for i=first,last do
        local row=list[i]
        local y=64+(i-first)*58
        V.bar(0,y,746,55,"base")
        V.text(10,y,310,53,row.who,"aqua") V.text(336,y,192,53,A.amount(row.total),"gold")
        V.btn(540,y+12,190,"Review set",function() V.sub("ReviewSet",{v=v,row=row}) end)
    end
end
pages.ReviewSet=function(d)
    V.returnButton(d)
    V.header(d.row.who,"Total fees   "..A.amount(d.row.total).."    /    Competing quotes close as jobs confirm.")
    for i,q in ipairs(d.row.quotes) do
        local y=P.row(i,1,q.o.out,"You provide   "..A.list(q.o.mats))
        V.text(356,y,176,53,A.amount(q.fee),"gold")
        V.btn(545,y+11,186,"Check materials",function() V.sub("ProjectTerms",{row=q.o}) end)
    end
    V.btn(509,369,237,d.confirm and "Confirm all choices" or "Choose set",function()
        if not d.confirm then d.confirm=true A.refresh() return end
        local ok,err=P.chooseSet(d.v,d.row)
        if ok then V.go("Queue") else V.say(err) end
    end,true)
end
