local _,A=...
local V,N=A.V,A.net
local pages=V.pages
local function recent(x,y) return (x.sequence or 0)>(y.sequence or 0) end
local function selectItem(key)
    A.s.filters={} V.query=key V.go("Find gear")
end
function V.cycle(x,y,w,list,target,k,fn)
    local index=target[k] or 1
    V.btn(x,y,w,list[index],function()
        local step=IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
        target[k]=(index-1+step)%#list+1
        if fn then fn() end
        A.refresh()
    end)
end
function V.watch(key)
    if not A.key(key) then return end
    if A.db.watch[key] then A.db.watch[key]=nil A.db.targets[key]=nil A.db.limits[key]=nil
    else A.db.watch[key]=true end
    A.refresh()
end
local function watchSeller(who)
    local key=who:lower()
    A.db.sellers[key]=not A.db.sellers[key] and who or nil
    A.refresh()
end
function V.profile(who,own)
    if not who then V.say("Character name unavailable.") return end
    V.go("Profile",{who=who,own=own,tab=own and "My stock" or "Favourites",
        profile=own and A.copy(A.db.profile),prior=V.page,values=V.data})
end
local function profileLabel(p)
    local fields={}
    for i=1,2 do
        if (p[i] or 1)>1 and (i==1 or p[1]~=p[2]) then fields[#fields+1]=A.jobs[p[i]] end
    end
    if p[3] then fields[#fields+1]=A.specialties[p[3]] end
    return #fields>0 and table.concat(fields,"   /   ") or "No published profession details"
end
pages.Filters=function(d)
    local f=d.filters
    V.header("Browse filters","Click to cycle through choices. Shift-click to go back. Enter fees in gold, silver or copper.")
    local jobs=A.copy(A.jobs)
    jobs[1]="Any profession"
    local fields={{"Item category",A.kinds,"kind"},{"Quality",A.rarity,"quality"},
        {"Seller profession",jobs,"job"},{"Materials",{"Any materials","Fee only","Materials required"},"mats"},
        {"Sort by",{"Item and fee","Lowest fee","Most recent","Lowest unit fee"},"sort"}}
    for i,row in ipairs(fields) do
        local x=((i-1)%3)*253
        local y=70+math.floor((i-1)/3)*80
        V.small(x,y,236,row[1],"gold")
        V.cycle(x,y+23,239,row[2],f,row[3])
    end
    V.small(506,150,236,"Favourites","gold")
    V.btn(506,173,239,f.saved and "Saved items or sellers" or "All listings",function() f.saved=not f.saved A.refresh() end)
    local function apply()
        local lower=A.money(d.low)
        local upper=A.money(d.high)
        if (A.trim(d.low)~="" and not lower) or (A.trim(d.high)~="" and not upper) or
            (lower and upper and lower>upper) then V.say("Check the fee range. Try 5g or 20s.") return end
        f.min=lower f.max=upper
        local mat=A.trim(d.mat)
        f.reagent=mat~="" and (A.key(mat) or mat:lower()) or nil
        A.s.filters=f V.go("Find gear")
    end
    for i,r in ipairs({{"Minimum lot fee","low"},{"Maximum lot fee","high"},{"Required material or ID","mat"}}) do
        local x=(i-1)*253
        V.small(x,230,238,r[1],"gold")
        V.input(x,253,239,d[r[2]],function(v) d[r[2]]=v end,apply)
    end
    V.text(0,305,740,40,"Profession filters use details sellers choose to share with their Realm listings.","dim")
    V.back("Find gear")
    V.btn(121,369,150,"Reset filters",function() A.s.filters={} V.go("Find gear") end)
    V.btn(551,369,195,"Apply filters",apply,true)
end
function V.filters()
    local f=A.s.filters
    V.go("Filters",{tab="Find gear",filters=A.copy(f),mat=f.reagent,low=f.min and A.amount(f.min),high=f.max and A.amount(f.max)})
end
pages.Favourites=function(d)
    local people=d.people
    V.header(people and "Favourite sellers" or "Shopping list")
    V.btn(460,0,133,"Items",function() V.go("Favourites") end,not people)
    V.btn(601,0,145,"Sellers",function() V.go("Favourites",{people=true}) end,people)
    V.small(0,45,709,people and "CHARACTER NAME    /    INCLUDE REALM FOR OTHER REALMS" or "ITEM LINK OR ID    /    RECEIVE ALERTS WHEN A MATCH ARRIVES","aqua")
    local function add()
        if people then
            local who=A.partner(d.value or "")
            if not who or who:lower()==(A.me() or ""):lower() then V.say("Enter another player's name.") return end
            A.db.sellers[who:lower()]=who
        else
            local key=A.key(d.value)
            if not key then V.say("Use an item link or item ID.") return end
            A.db.watch[key]=true A.resolve(key)
        end
        d.value="" A.refresh()
    end
    V.input(0,67,523,d.value,function(v) d.value=v end,add)
    V.btn(533,67,213,people and "Save seller" or "Watch item",add,true)
    local store=people and A.db.sellers or A.db.watch
    local keys=A.keys(store)
    local first,last=V.pager(608,371,#keys,5)
    if #keys==0 then
        V.inset(0,124,746,191,"aqua")
        V.image(1,24,163,103)
        V.text(155,165,550,32,people and "Keep your regular crafters here" or "Be first to see a matching lot","gold","GameFontNormalLarge")
        V.text(155,204,546,68,"Save a favourite from any listing or add one above. You can change alerts in Settings.","dim")
    end
    local listings=A.search("")
    for i=first,last do
        local key=keys[i]
        local who=people and store[key]
        local count,low=0,nil
        for _,o in ipairs(listings) do
            if (people and o.seller:lower()==key) or (not people and o.out.key==key) then
                count=count+1 low=math.min(low or o.fee,o.fee)
            end
        end
        local y=113+(i-first)*49
        V.bar(0,y,746,46,"base")
        if not people then V.icon(6,y+5,{key=key},35) end
        V.text(people and 12 or 48,y,people and 286 or 217,46,who or A.title({key=key}))
        if not people then V.btn(425,y+8,84,(A.db.targets[key] or A.db.limits[key]) and "Edit alert" or "Alert",function() V.alertFor(key) end) end
        local x=people and 314 or 273
        V.small(x,y+3,149,count..(count==1 and " lot" or " lots"),"aqua")
        V.small(x,y+23,149,low and A.amount(low) or "No offers")
        V.btn(516,y+8,109,people and "Profile" or "Find",function()
            if people then V.profile(who) else selectItem(key) end
        end)
        V.btn(632,y+8,107,"Remove",function() store[key]=nil if not people then A.db.targets[key]=nil A.db.limits[key]=nil end A.refresh() end)
    end
    V.btn(0,369,160,"Materials",function() V.materials("Favourites") end)
    V.btn(171,369,160,"Notifications",function() V.go("Alerts",{tab="Settings"}) end)
end
pages.Profile=function(d)
    local who=d.who
    V.header(who,d.own and "Choose two professions and a speciality. Click a field to cycle or Shift-click to reverse." or profileLabel(A.facts(who)))
    if d.own then
        local p=d.profile
        for i,label in ipairs({"Primary profession","Second profession","Speciality"}) do
            local x=(i-1)*253
            V.small(x,90,235,label,"gold")
            V.cycle(x,115,239,i==3 and A.specialties or A.jobs,p,i)
        end
        V.btn(0,178,250,p.share and "Share with Realm listings" or "Profile private",function() p.share=not p.share A.refresh() end,p.share)
        V.text(0,231,740,76,"Sharing is optional. Your choices are self-reported and visible to compatible players only while you have Realm stock. No skill ranks or bag contents are sent.","dim")
        V.btn(550,369,196,"Save profile",function()
            A.db.profile=A.copy(p) A.commissions.profileChanged() V.go(d.prior,d.values) V.say("Seller profile saved.","aqua")
        end,true)
    else
        local list={}
        for _,o in ipairs(A.search("")) do if o.seller:lower()==who:lower() then list[#list+1]=o end end
        V.small(0,61,410,"AVAILABLE STOCK    /    "..#list,"gold")
        V.btn(482,53,264,"Trust, history & blocking",function() V.sub("Person",{who=who}) end)
        V.btn(388,4,156,"Private note",function() V.noteFor(who) end)
        V.btn(555,4,191,A.db.sellers[who:lower()] and "Remove favourite" or "Save seller",function() watchSeller(who) end)
        local first,last=V.pager(608,369,#list,5)
        if #list==0 then V.text(0,119,740,55,"No current listings from this player.","dim") end
        for i=first,last do
            local o=list[i]
            local y=90+52*(i-first)
            V.bar(0,y,746,49,"base") V.icon(7,y+5,o.out,39)
            V.text(54,y,310,48,A.showItem(o.out))
            V.text(381,y,203,48,A.amount(o.fee),"gold")
            V.btn(610,y+9,125,"Review",function() V.showOffer(o,"Favourites") end)
        end
    end
    V.btn(0,369,109,"Back",function() V.go(d.prior,d.values) end)
end
pages.Notices=function()
    V.header("Market activity","Recent events from this session. Set popup preferences in Settings.")
    local rows=A.s.notices
    local first,last=V.pager(608,369,#rows,6)
    if #rows==0 then V.text(0,116,700,46,"No new activity yet.","dim") end
    for i=first,last do
        local r=rows[i]
        local y=62+49*(i-first)
        V.bar(0,y,746,46,"base")
        V.small(11,y+13,83,math.floor((A.now()-r.time)/60).."m ago","aqua")
        V.text(96,y,634,46,r.text)
    end
    V.back("Home")
    V.btn(122,369,165,"Clear activity",function() A.s.notices={} A.refresh() end)
end
pages.Alerts=function()
    A.plus.link(558,0,188,"Sound settings","Sounds")
    V.header("Notifications","Quiet popups appear outside the exchange. Review recent events on Home under Activity.")
    for i,s in ipairs({{"Favourite items and sellers","favourite"},{"New buyer requests and direct offers","request"},
        {"Confirmed reservations","hold"},{"Crafting orders","order"},{"Other new listings","stock"},
        {"Price limits","price"},{"Restock reminders","restock"},{"Recurring supply orders","supply"}}) do
        local k=s[2]
        local on=A.db.alerts[k]~=false and (k~="stock" or A.db.alerts[k])
        local y=55+(i-1)*38
        V.bar(0,y,746,36,"base") V.text(16,y,530,36,s[1])
        V.btn(580,y+3,152,on and "On" or "Off",function() A.db.alerts[k]=not on A.refresh() end,on)
    end
    V.back("Settings")
end
pages.Looks=function()
    V.header("Appearance","The window follows Fantasy Glass UI when it is available. Scale is limited by your screen size.")
    V.text(0,78,650,32,"Window scale","gold","GameFontNormalLarge")
    for i,scale in ipairs({75,85,90,100,110,120}) do
        V.btn((i-1)*125,130,120,scale.."%",function() A.db.zoom=scale A.fit() A.refresh() end,A.db.zoom==scale)
    end
    V.btn(0,270,235,A.db.noBadge and "Show minimap badges" or "Hide minimap badges",function() A.db.noBadge=not A.db.noBadge A.updateBadge() A.refresh() end)
    V.text(0,200,730,55,"Drag the lower right corner to resize. Use /aex reset to recentre the window. Tray ownership and the two-arrow icon are unchanged.","dim")
    V.back("Settings")
end
pages.Data=function(d)
    V.header("Market data","Price observations stay on this character. You can clear them without affecting sale records.")
    V.btn(0,80,259,A.db.noQuotes and "Resume price tracking" or "Pause price tracking",function()
        A.db.noQuotes=not A.db.noQuotes A.refresh()
    end)
    V.btn(276,80,249,d.confirm and "Confirm erase" or "Clear price history",function()
        if not d.confirm then d.confirm=true A.refresh() return end
        A.db.quotes={} A.db.demand={} d.confirm=nil A.refresh()
    end)
    V.text(0,155,740,60,#A.db.quotes.." / 600 observed prices retained. Private and direct listings are excluded.","dim")
    V.back("Settings")
end
