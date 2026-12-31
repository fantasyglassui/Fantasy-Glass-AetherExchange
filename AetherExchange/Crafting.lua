local _,A=...
local N,C=A.net,A.commissions
local F={}
A.crafting=F
local function hidden(x) return issecretvalue and issecretvalue(x) end
local function guild()
    if not N.guild() then return end
    local v=A.call(GetGuildInfo,"player")
    if not hidden(v) and type(v)=="string" and #v>0 then return v end
end
function F.sameGuild(o) return o.guildName and o.guildName==guild() end
function F.sendGuild(o,now)
    o.guildName=o.guildName or guild()
    if not F.sameGuild(o) then return end
    if N.send("GUILD",nil,"YB "..A.pack(o),false,function()
        return F.sameGuild(o) and A.s.posts[o.id]==o and o.expires>A.now()
    end) then o.broadcast=now N.dirty=true return true end
end
function F.clearGuild()
    for k,o in pairs(A.s.orders) do if o.guild then A.s.orders[k]=nil end end
end
function F.receiveGuild(who,data,now)
    if not N.guild() then return end
    local id=data:match("^YW (%d+)$")
    if id and #id<=12 then
        local k=who:lower().."/"..id
        if A.s.orders[k] and A.s.orders[k].guild then A.s.orders[k]=nil N.dirty=true end
        if #A.keys(A.s.guildClosed)<600 then A.s.guildClosed[k]=now+905 end
        return
    end
    local raw=data:match("^YB (L .+)$")
    if not raw then return end
    local o=A.decode(raw,now,who)
    if not o or o.mode~="A" or o.rev~=1 or A.pack(o)~=raw then return end
    local k=A.ref(o)
    if A.s.guildClosed[k] then return end
    local old=A.s.orders[k]
    if old then
        if old.guild and A.pack(old)==raw then old.lease=now+130 end
        return
    end
    if #A.keys(A.s.orders)>=400 then return end
    o.guild=true o.guildName=guild() o.lease=now+130
    if not o.guildName then return end
    A.s.orders[k]=o N.dirty=true
    A.notify("order","Guild order   /   "..A.showItem(o.out))
end
function F.guildRequest(now)
    for _,o in pairs(A.s.posts) do if o.guild and (o.broadcast or 0)+12<=now then F.sendGuild(o,now) end end
end
-- Catalogue entries describe capabilities, never current stock.
local function dirty()
    A.s.catRevision=A.newID() N.dirty=true
end
function F.share(t)
    if A.s.catalogue[t.id] then A.s.catalogue[t.id]=nil dirty() return true end
    if not N.realm.enabled() then return nil,"Enable Realm first." end
    if #A.keys(A.s.catalogue)>=6 then return nil,"Unpublish a service first. Six can be active." end
    local now=A.now()
    local o={seller=A.me(),out=A.copy(t.out),fee=t.fee,mats=A.copy(t.mats),id=A.newID(),rev=1,
        mode="A",checked=now,expires=now+900}
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    A.s.catalogue[t.id]=o dirty()
    return true
end
function F.clearServices(key)
    for k,o in pairs(A.s.services) do if o.seller:lower()==key then A.s.services[k]=nil N.dirty=true end end
end
function F.publish(p,now,send)
    if not p.modern then return end
    local rev=A.s.catRevision
    if rev and (next(A.s.catalogue) or p.shared) and (p.catSent~=rev or now-(p.catAt or 0)>=65) then
        local ids={}
        for _,o in pairs(A.s.catalogue) do ids[#ids+1]=o.id end
        table.sort(ids)
        if send(p,"ZT "..rev.." "..(#ids>0 and table.concat(ids,",") or "-"),function()
            return rev==A.s.catRevision
        end) then
            p.catSent=rev p.catAt=now
            if #ids>0 then p.shared=true p.emptySent=nil
            elseif p.emptySent==rev then p.shared=nil
            else p.emptySent=rev end
            return true
        end
    end
    if p.cat and p.catUntil>now then
        for id in pairs(p.cat) do
            if not A.s.services[p.key.."/"..id] and now-(p.fetchCat[id] or 0)>=15 then
                if send(p,"ZV "..id,function() return p.cat and p.cat[id] end) then
                    p.fetchCat[id]=now return true
                end
            end
        end
    end
end
function F.receive(p,data,now,send)
    if not p.modern then return end
    local rev,ids=data:match("^ZT (%d+) ([%d,%-]+)$")
    if rev then
        rev=tonumber(rev)
        if not A.int(rev,1,999999999999) or #ids>78 or (p.catRev and
            (p.catRev>rev or p.catRev==rev and p.catRaw~=ids)) then return end
        local selected,n={},0
        if ids~="-" then
            for raw in (ids..","):gmatch("([^,]*),") do
                local id=tonumber(raw)
                if not A.int(id,1,999999999999) or tostring(id)~=raw or selected[id] or n>=6 then return end
                selected[id]=true n=n+1
            end
        end
        for id in pairs(p.cat or {}) do
            if not selected[id] then A.s.services[p.key.."/"..id]=nil N.dirty=true end
        end
        p.seen=now p.cat=selected p.catUntil=now+135 p.catRev=rev p.catRaw=ids p.fetchCat={}
        return
    end
    local id=tonumber(data:match("^ZV (%d+)$"))
    if id then
        for k,o in pairs(A.s.catalogue) do
            if o.id==id and o.expires>now then
                p.sentCat=p.sentCat or {}
                if (p.sentCat[id] or 0)+9>now then return end
                if send(p,"ZU "..A.pack(o),function() return A.s.catalogue[k]==o and o.expires>A.now() end) then
                    p.sentCat[id]=now
                end
                break
            end
        end
        return
    end
    local raw=data:match("^ZU (L .+)$")
    if not raw or not p.cat or p.catUntil<=now then return end
    id=tonumber(raw:match("^L %S+ (%d+) "))
    if not id or not p.cat[id] or not p.fetchCat[id] then return end
    local o=A.decode(raw,now,p.name)
    if not o or o.mode~="A" or o.rev~=1 or A.pack(o)~=raw or #A.keys(A.s.services)>=300 then return end
    A.s.services[A.ref(o)]=o N.dirty=true
end
-- Manual recipe scan. Cache only learned output keys for this session.
local function fixedRecipe(spec)
    if spec.quantityMin~=spec.quantityMax then return end
    local rows={}
    for _,slot in ipairs(spec.reagentSlotSchematics or {}) do
        if slot.required~=false then
            local options=slot.reagents
            if not options or #options~=1 or not options[1].itemID then return end
            rows[#rows+1]={key=tostring(options[1].itemID),qty=slot.quantityRequired}
        end
    end
    return rows,spec.quantityMin
end
local function legacyRows(found,multiplier)
    local rows={}
    local count=GetTradeSkillNumReagents(found)
    if not A.int(count,1,12) then return end
    for j=1,count do
        local _,_,qty=GetTradeSkillReagentInfo(found,j)
        local r=A.row(GetTradeSkillReagentItemLink(found,j),qty*multiplier)
        if not r then return end
        rows[#rows+1]=r
    end
    return rows
end
local function inspectRecipes()
    local api=C_TradeSkillUI
    local keys,ambiguous={},{}
    local prof=api and A.call(api.GetChildProfessionInfo)
    local job=type(prof)=="table" and prof.professionName or A.call(GetTradeSkillLine)
    if hidden(job) or type(job)~="string" then job="Craft" end
    if api and (A.call(api.IsTradeSkillLinked) or A.call(api.IsTradeSkillGuild) or A.call(api.IsNPCCrafting)) then return end
    local recipes=api and (A.call(api.GetAllRecipeIDs) or A.call(api.GetFilteredRecipeIDs))
    if type(recipes)=="table" then
        for _,id in ipairs(recipes) do
            local info=A.call(api.GetRecipeInfo,id)
            if info and info.learned then
                local spec=A.call(api.GetRecipeSchematic,id,false)
                local key=spec and spec.outputItemID and A.key(tostring(spec.outputItemID))
                if key then
                    if keys[key] then ambiguous[key]=true end
                    keys[key]=id A.db.supplies[key]=nil
                    local rows,yield=fixedRecipe(spec)
                    if rows and not ambiguous[key] then A.plus.learn(key,yield,rows,job) end
                end
            end
        end
    end
    local legacy={}
    local function scan(count,link,info)
        if not count or not link or not info then return end
        local n=A.call(count)
        if not A.int(n,1,10000) then return end
        for i=1,n do
            local name,kind=A.call(info,i)
            if name and kind~="header" and kind~="subheader" then
                local k=A.key(A.call(link,i))
                if k and legacy[k] then
                    A.db.supplies[k]=nil
                elseif k and not keys[k] then
                    legacy[k]=true A.db.supplies[k]=nil
                    keys[k]=i
                    if link==GetTradeSkillItemLink then
                        local lo,hi=A.call(GetTradeSkillNumMade,i)
                        if lo and lo==hi then
                            local rows=A.call(legacyRows,i,1)
                            if rows then A.plus.learn(k,lo,rows,job) end
                        end
                    end
                end
            end
        end
    end
    scan(GetNumTradeSkills,GetTradeSkillItemLink,GetTradeSkillInfo)
    scan(GetNumCrafts,GetCraftItemLink,GetCraftInfo)
    return keys
end
function F.scan()
    local keys=A.call(inspectRecipes)
    if not keys or not next(keys) then return nil,"Open your own profession, expand recipes and scan again." end
    for k,v in pairs(keys) do A.s.known[k]=v end
    return #A.keys(keys)
end
function A.legacyRecipe(out)
    if not GetNumTradeSkills or not GetTradeSkillItemLink or not GetTradeSkillNumMade then return end
    if C_TradeSkillUI and (A.call(C_TradeSkillUI.IsTradeSkillLinked) or A.call(C_TradeSkillUI.IsTradeSkillGuild) or A.call(C_TradeSkillUI.IsNPCCrafting)) then return end
    local n=GetNumTradeSkills()
    if not A.int(n,1,10000) then return end
    local found
    for i=1,n do
        if A.key(GetTradeSkillItemLink(i))==out.key then
            if found then return end
            found=i
        end
    end
    if not found then return end
    local lo,hi=GetTradeSkillNumMade(found)
    if not A.int(lo,1,99999) or hi~=lo or out.qty%lo~=0 then return end
    local rows=legacyRows(found,out.qty/lo)
    if not rows then return end
    local link=A.call(GetTradeSkillRecipeLink,found)
    return rows,tonumber(type(link)=="string" and link:match("enchant:(%d+)") or nil)
end
function F.plan(o,days,auto)
    if not A.int(days,1,90) or #A.db.supply>=24 then return nil,"Use 1 to 90 days and at most 24 plans." end
    if o.guild and not F.sameGuild(o) then return nil,"Guild unavailable." end
    for _,v in ipairs(A.db.supply) do if v.out.key==o.out.key then return nil,"Remove the existing plan first." end end
    local p={out=A.copy(o.out),mats=A.copy(o.mats),fee=o.fee,days=days,auto=auto==true,
        due=A.now()+days*86400,guild=o.guild,guildName=o.guildName,owner=A.me()}
    table.insert(A.db.supply,1,p)
    return p
end
function F.reorder(p)
    if p.owner~=A.me() or (p.guild and not F.sameGuild(p)) then return nil,"Check your character and guild." end
    for _,q in pairs(A.s.contracts) do
        if q.buying and q.o.out.key==p.out.key then return nil,"This craft is already in the queue." end
    end
    if A.s.pin or A.s.pending or N.pending or A.trade.open or (TradeFrame and TradeFrame:IsShown()) then return nil,"Finish the current deal first." end
    local o,why=C.post(p.out,p.mats,p.fee,p.guild)
    if not o then return nil,why end
    p.due=A.now()+p.days*86400 p.reminded=nil
    return o
end
function F.tick(now)
    local s=A.s
    if now<(s.nextCraft or 0) then return end
    s.nextCraft=now+2
    for k,t in pairs(s.guildClosed) do if t<=now then s.guildClosed[k]=nil end end
    for k,t in pairs(s.sampled) do if t<=now then s.sampled[k]=nil end end
    for _,o in pairs(s.posts) do
        if o.guild then
            if not F.sameGuild(o) then C.close(o)
            elseif now-(o.broadcast or 0)>=55 then F.sendGuild(o,now) end
        end
    end
    for k,o in pairs(s.orders) do if o.guild and not F.sameGuild(o) then s.orders[k]=nil N.dirty=true end end
    for k,o in pairs(s.catalogue) do if now>=o.expires then s.catalogue[k]=nil dirty() end end
    for k,o in pairs(s.services) do if now>=o.expires then s.services[k]=nil N.dirty=true end end
    if not s.checkPlan or s.checkPlan<=now then
        s.checkPlan=now+30
        for _,p in ipairs(A.db.supply) do
            if p.due<=now then
                if p.auto and N.active() and not N.realm.locked() and not A.trade.open and F.reorder(p) then
                    A.notify("supply","Supply order posted   /   "..A.showItem(p.out))
                elseif not p.reminded then
                    p.reminded=true A.notify("supply","Supply order due   /   "..A.showItem(p.out))
                end
            end
        end
    end
end
