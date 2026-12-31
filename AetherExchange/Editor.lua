local _,A=...
local V=A.V
local pages=V.pages
local function number(s)
    if s and s:match("^%d+$") then return tonumber(s) end
end
local function identity(key)
    local info=A.resolve(key)
    return info and info.link or key
end
function V.edit(stock,old,again,fromBags)
    local data={tab=stock and "My stock" or "Requests",stock=stock,old=not again and old or nil,
        seller=stock and A.me() or old and old.seller or "",out=old and identity(old.out.key) or "",
        quantity=old and tostring(old.out.qty) or "1",fee=old and A.amount(old.fee) or "0",
        mats=old and A.copy(old.mats) or {},mat="",n="1",rev=old and old.rev,
        recipe=old and old.recipe,autoRecipe=stock and old and old.recipe~=nil}
    if fromBags then V.go("Bags",{tab=data.tab,edit=data,field="out"}) else V.go("Edit",data) end
end
function V.useTarget(d,field)
    local yes=A.call(UnitIsPlayer,"target")
    if (issecretvalue and issecretvalue(yes)) or not yes then
        V.say("Target another player or type their name and realm.") return
    end
    local name=A.call(A.fullName,"target")
    if not A.person(name) or name==A.me() then
        V.say("The target's full name is unavailable. Type Character-Realm instead.") return
    end
    d[field]=name
    A.refresh()
    V.say("Check the character and realm before continuing.","aqua")
end
local function item(d)
    return A.row(d.out,number(d.quantity))
end
local function add(d)
    local m,err=A.row(d.mat,number(d.n))
    if not m then V.say(err) return end
    for i,other in ipairs(d.mats) do
        if other.key==m.key then
            if other.qty+m.qty>99999 then V.say("This quantity would exceed 99999.") return end
            other.qty=other.qty+m.qty
            d.recipe=nil d.autoRecipe=nil d.manualRecipe=nil d.mat="" d.n="1" V.offset=math.ceil(i/4)
            A.refresh()
            V.say("Combined matching materials. Check the new total before saving.","aqua")
            return
        end
    end
    if #d.mats>=12 then V.say("Up to twelve materials per checklist.") return end
    d.recipe=nil d.autoRecipe=nil d.manualRecipe=nil
    d.mats[#d.mats+1]=m
    d.mat="" d.n="1"
    V.offset=math.ceil(#d.mats/4)
    A.refresh()
end
local function prefill(d)
    if not d.stock or (#d.mats>0 and not d.autoRecipe) or A.trim(d.mat)~="" then return end
    local out=item(d)
    local rows,id
    if out then rows,id=A.recipe(out) end
    if rows then d.mats=rows d.recipe=id d.autoRecipe=true d.manualRecipe=nil
    elseif d.autoRecipe then d.mats={} d.recipe=nil d.autoRecipe=nil d.manualRecipe=true end
end
local function save(d)
    if A.trim(d.mat)~="" then V.say("Add the material line or clear it before saving.") return end
    local out,err=item(d)
    if not out then V.say(err) return end
    local o={seller=A.partner(d.seller),out=out,fee=A.money(d.fee),mats=d.mats,rev=d.rev,recipe=d.recipe}
    if d.order then
        local ok,why=A.commissions.post(out,d.mats,o.fee,d.guild)
        if not ok then V.say(why) return end
        V.go("Board",{tab="Requests",mine=true}) V.say(d.guild and "Order posted to your guild for 15 minutes." or "Order posted on Realm for 15 minutes.","aqua")
        return
    end
    if d.stock then
        if d.manualRecipe and not d.confirmLines then
            prefill(d)
            d.confirmLines=true A.refresh()
            V.say("Item or quantity changed. Check the materials, then save again to confirm.") return
        end
        local bags=A.bags()
        if not bags or not bags[out.key] or bags[out.key].count<out.qty then
            V.say("Select an unlocked, unbound finished item from your bags.") return
        end
        local draft,why=A.save(o,d.old)
        if not draft then V.say(why) return end
        V.stockView(draft)
        V.say("Private draft saved. Check the terms and confirm that the finished item can be traded.","aqua")
    else
        local plan,why=A.private(o,d.old)
        if not plan then V.say(why) return end
        A.request(plan)
        V.showOffer(plan,"Requests")
    end
end
pages.Edit=function(d)
    local function assign(k)
        return function(v)
            d[k]=v
            if k=="out" or k=="quantity" then
                if d.autoRecipe then d.manualRecipe=true end
                d.confirmLines=nil
                if d.recipe or (#d.mats==0 and d.stock) then d.manualRecipe=true end
                d.recipe=nil
            end
        end
    end
    local function pick(field)
        V.go("Bags",{tab=d.tab,edit=d,field=field})
    end
    V.small(0,0,322,d.stock and "Item to sell  (link or ID)" or "Item you receive  (link or ID)","gold")
    V.small(333,0,60,"Quantity","gold")
    V.small(510,0,229,"Fee  (for example 25g 1s 2c or 0)","gold")
    local function ready()
        prefill(d) A.refresh()
        V.focus(V.fields[3])
        if d.stock and not d.recipe then V.say("Review the materials. Use Read recipe with your profession open, or enter them yourself.") end
    end
    V.drop(V.input(0,20,325,d.out,assign("out"),ready),assign("out"))
    local amount=V.input(333,20,64,d.quantity,assign("quantity"),ready)
    if d.stock then amount.aexNext=function()
        if d.manualRecipe or (#d.mats==0 and A.trim(d.out)~="") then ready() else V.focus(V.fields[3]) end
    end end
    V.btn(405,20,89,"Bags",function() pick("out") end)
    V.input(510,20,236,d.fee,assign("fee"))
    if d.stock then
        V.btn(0,61,156,d.replace and "Replace lines?" or "Read recipe",function()
            if #d.mats>0 and not d.replace then d.replace=true A.refresh() V.say("Press again to replace the materials.") return end
            d.replace=nil
            local out,err=item(d)
            if not out then V.say(err) return end
            local mats,id=A.recipe(out)
            if not mats then V.say("Open your profession. Use custom materials for uncertain yields, choices or unavailable recipes.") return end
            d.mats=mats d.recipe=id d.autoRecipe=true d.manualRecipe=nil d.mat="" V.offset=1 A.refresh()
        end)
        V.text(170,57,576,39,d.recipe and ("Recipe #"..d.recipe.."   /   Review these quantities before saving.") or
            "Open your profession to fill in a recipe, or add materials below.","aqua")
    elseif d.order then
        V.text(0,56,746,43,(d.guild and "Guild only" or "Realm order").."    /    Set your maximum fee and the materials you will give in the final trade.","aqua")
    else
        V.text(0,61,172,30,"Seller and realm","aqua")
        V.input(174,61,226,d.seller,assign("seller"),nil,96)
        V.btn(408,61,109,"Use target",function() V.useTarget(d,"seller") end)
        V.small(528,68,217,"A name alone uses your realm.")
    end
    V.bar(0,102,746,1,"border")
    V.small(0,112,331,d.stock and "Material you receive  (link or ID)" or "Material you give  (link or ID)","gold")
    V.small(333,112,80,"Quantity","gold")
    V.drop(V.input(0,133,325,d.mat,assign("mat"),function() add(d) end),assign("mat"))
    V.input(333,133,64,d.n,assign("n"),function() add(d) end)
    V.btn(405,133,89,"Bags",function() pick("mat") end)
    V.btn(509,133,237,"Add material",function() add(d) end)
    if #d.mats==0 then
        V.text(0,191,742,49,"Add the materials for one lot. Leave this list empty for a fee-only sale.","dim")
    end
    local first,last=V.pager(608,328,#d.mats,4)
    for i=first,last do
        local index=i
        local r=d.mats[i]
        local y=175+(i-first)*37
        V.icon(0,y,r,29)
        V.text(39,y,314,29,A.title(r))
        V.small(355,y+6,109,"#"..r.key)
        local function adjust(delta)
            if not A.int(r.qty+delta,1,99999) then V.say("Use Remove to delete a material. The maximum quantity is 99999.") return end
            r.qty=r.qty+delta d.recipe=nil d.autoRecipe=nil A.refresh()
        end
        V.btn(475,y,32,"-",function() adjust(-1) end,false,28)
        V.center(510,y,78,28,tostring(r.qty),"aqua")
        V.btn(590,y,32,"+",function() adjust(1) end,false,28)
        V.btn(640,y,106,"Remove",function()
            d.recipe=nil d.autoRecipe=nil table.remove(d.mats,index) A.refresh()
        end,false,28)
    end
    V.small(0,330,588,d.guild and "Guild only for 15 minutes. Only trade for a finished item." or d.order and "Public on Realm for 15 minutes. Only trade for a finished item." or d.stock and "Your draft stays private until you share it." or
        "This checklist stays on your screen. Agree with the seller before trading.")
    V.btn(0,369,115,"Cancel",function() if d.order then V.go("Board",{tab="Requests"}) else V.go(d.stock and "My stock" or "Requests") end end)
    if d.stock then
        V.btn(126,369,175,"Save template",function()
            if A.trim(d.mat)~="" then V.say("Add or clear the material line first.") return end
            local out,why=item(d)
            if not out then V.say(why) return end
            if d.manualRecipe and not d.confirmLines then
                prefill(d) d.confirmLines=true A.refresh() V.say("Check materials and save again to confirm.") return
            end
            local t,err=A.template({seller=A.me(),out=out,mats=d.mats,fee=A.money(d.fee),recipe=d.recipe})
            if not t then V.say(err) return end
            V.go("Templates") V.say("Private template saved.","aqua")
        end)
    end
    V.btn(533,369,213,d.guild and "Post guild order" or d.order and "Post Realm order" or d.stock and "Save private draft" or "Review private deal",function() save(d) end,true)
end
pages.Bags=function(d)
    V.header(d.field=="out" and "Choose a finished item" or "Choose a material")
    local function search() V.offset=1 A.refresh() end
    local box=V.input(0,39,433,d.query,function(t) d.query=t end,search)
    V.focus(box)
    V.btn(442,39,111,"Search",search)
    V.btn(562,39,184,"Back to terms",function() V.go("Edit",d.edit) end)
    local bags=A.bags()
    local list={}
    for key,r in pairs(bags or {}) do
        if key~="unknown" then
            local info=A.resolve(key)
            local q=A.trim(d.query):lower()
            if info and (info.name:lower():find(q,1,true) or key==A.key(q)) then list[#list+1]=r end
        end
    end
    table.sort(list,function(a,b)
        local x,y=A.title(a),A.title(b)
        if x==y then return a.key<b.key end
        return x<y
    end)
    V.small(0,80,742,"UNLOCKED AND UNBOUND     /     VERIFY TRADABILITY BEFORE SHARING","gold")
    local first,last=V.pager(608,370,#list,6)
    if #list==0 then V.text(0,115,740,54,"No eligible items found. Check your bags, clear the search or retry after item data loads.","dim") end
    for i=first,last do
        local r=list[i]
        local y=101+(i-first)*43
        V.bar(0,y,746,40,i%2==0 and "base" or "deep")
        V.icon(5,y+3,r,34)
        V.text(48,y,307,40,A.title(r))
        V.small(358,y+11,173,"Item  "..r.key)
        V.text(533,y,102,40,r.count.." in bags","aqua")
        V.btn(642,y+5,97,"Choose",function()
            d.edit[d.field]=identity(r.key)
            if d.field=="out" then
                d.edit.recipe=nil d.edit.confirmLines=nil
                prefill(d.edit)
            end
            V.go("Edit",d.edit)
            V.focus(V.fields[d.field=="out" and 2 or #V.fields])
            V.say(d.field=="out" and "Set the quantity and fee. Check any materials filled in from your profession." or "Enter the amount and press Enter to add it.","aqua")
        end)
    end
end
