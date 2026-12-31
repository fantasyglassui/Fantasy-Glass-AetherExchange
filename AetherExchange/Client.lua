local _,A=...
function A.call(f,...)
    if type(f)~="function" then return end
    local ok,a,b,c,d,e,g,h,i,j,k,l,m=pcall(f,...)
    if ok then return a,b,c,d,e,g,h,i,j,k,l,m end
end
local function hidden(v)
    return issecretvalue and issecretvalue(v)
end
function A.now() return GetServerTime and GetServerTime() or time() end
-- Forever can return a surname as the second UnitName value and the
-- game sender as "First Last". Keep the same local realm on both paths.
local function homeRealm()
    for _,fn in ipairs({GetNormalizedRealmName or false,GetRealmName or false}) do
        local v=A.call(fn)
        if not hidden(v) and type(v)=="string" and v~="" then
            local realm=v:gsub("%s","")
            if A.person("X-"..realm) then return realm end
        end
    end
    local id=A.call(GetRealmID)
    if not hidden(id) and A.int(id,1,9999999) then return "Realm"..id end
end
function A.fullName(unit)
    local name,realm=A.call(UnitFullName,unit)
    if hidden(name) or hidden(realm) then return end
    if not name then name,realm=A.call(UnitName,unit) end
    if hidden(name) or hidden(realm) or type(name)~="string" then return end
    if A.person(name) then return name end
    local home=homeRealm()
    local first,last=A.call(UnitName,unit)
    if hidden(first) or hidden(last) then return end
    if home and type(first)=="string" and type(last)=="string" and last~="" and
        not first:find(" ",1,true) and last:gsub("%s",""):lower()~=home:lower() and
        (unit=="player" or realm==last or name==first.." "..last) then
        local sep=Constants and Constants.CharacterNameSeparatorConsts and Constants.CharacterNameSeparatorConsts.CHARACTERNAME_SURNAME_SEPARATOR
        local _,_,_,toc=A.call(GetBuildInfo)
        if sep==" " or toc==16001 then
            local whole=A.person(first.." "..last.."-"..home)
            if whole then return whole end
        end
    end
    if (not realm or realm=="") and (unit=="player" or unit=="target") then realm=home end
    if type(realm)=="string" and realm~="" then return A.person(name.."-"..realm:gsub("%s","")) end
    if unit=="NPC" and name:match("^[%a\128-\255]+$") then return name end
end
function A.me() return A.call(A.fullName,"player") end
function A.partner(text)
    local name=A.trim(text)
    if not name:find("-",1,true) then
        local mine=A.me()
        local realm=mine and mine:match("^[^%-]+%-(.+)$")
        if realm then name=name.."-"..realm end
    end
    return A.person(name)
end
local infoCache={}
local function readItem(key)
    if type(key)~="string" or not key:match("^%d+") then return end
    local id=tonumber(key:match("^%d+"))
    local query=key:find(":",1,true) and ("item:"..key) or id
    local name,link,quality,level,_,class,subclass,size,slot,icon,_,classID=A.call((C_Item and C_Item.GetItemInfo) or GetItemInfo,query)
    if hidden(link) or hidden(name) or hidden(size) or hidden(icon) then return end
    if type(name)~="string" or name=="" or A.key(link)~=key then
        if not name and C_Item then A.call(C_Item.RequestLoadItemDataByID,id) end
        return
    end
    local data={key=key,name=name,link=link,stack=size,icon=icon}
    if not hidden(quality) then data.quality=quality end
    if not hidden(level) then data.level=level end
    if not hidden(slot) then data.slot=slot end
    if not hidden(classID) then data.classID=classID end
    if not hidden(class) then data.class=class end
    infoCache[key]=data
    return data
end
function A.resolve(key)
    if infoCache[key] then return infoCache[key] end
    return A.call(readItem,key)
end
local function readBags(allowLocked)
    local bags={}
    local c=C_Container
    if not c or not c.GetContainerItemInfo or not c.GetContainerNumSlots then return end
    local last=NUM_BAG_SLOTS or 4
    if Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag and Enum.BagIndex.ReagentBag==last+1 and
        (NUM_REAGENTBAG_SLOTS or 0)>0 then last=last+1 end
    for bag=0,last do
        local n=c.GetContainerNumSlots(bag)
        if hidden(n) or not A.int(n,0,200) then return end
        for slot=1,n do
            local info=c.GetContainerItemInfo(bag,slot)
            if hidden(info) then return end
            if info then
                local bound=info.isBound
                if bound==nil and ItemLocation and C_Item and C_Item.IsBound then
                    local loc=ItemLocation:CreateFromBagAndSlot(bag,slot)
                    bound=C_Item.IsBound(loc)
                end
                if hidden(bound) or hidden(info.isLocked) or hidden(info.hyperlink) or hidden(info.stackCount) then return end
                if bound==false and (allowLocked or info.isLocked==false) and not info.hasLoot then
                    local key=A.key(info.hyperlink)
                    if key and A.int(info.stackCount,1,99999) then
                        local r=bags[key] or {key=key,count=0,stacks={}}
                        r.count=r.count+info.stackCount
                        r.stacks[#r.stacks+1]=info.stackCount
                        bags[key]=r
                    else bags.unknown=true end
                elseif bound==nil or info.isLocked==nil then bags.unknown=true end
            end
        end
    end
    return bags
end
function A.bags(allowLocked) return A.call(readBags,allowLocked) end
-- Only an unambiguous, fixed-yield schematic from the player's own open
-- profession is eligible for prefill. The seller reviews it before saving.
local function readRecipe(out)
    local c=C_TradeSkillUI
    if not c or not c.GetAllRecipeIDs or not c.GetRecipeInfo or not c.GetRecipeSchematic then return end
    for _,key in ipairs({"IsTradeSkillLinked","IsTradeSkillGuild","IsNPCCrafting"}) do
        if c[key] and c[key]() then return end
    end
    local found,id
    for _,rid in ipairs(c.GetAllRecipeIDs() or {}) do
        local info=c.GetRecipeInfo(rid)
        if info and info.learned then
            local sch=A.call(c.GetRecipeSchematic,rid,false)
            if sch and tostring(sch.outputItemID)==out.key and sch.quantityMin==sch.quantityMax
                and A.int(sch.quantityMin,1,out.qty) and out.qty%sch.quantityMin==0 then
                if found then return end
                found={} id=rid
                for _,slot in ipairs(sch.reagentSlotSchematics or {}) do
                    if slot.required~=false then
                        local choices=slot.reagents
                        if not choices or #choices~=1 or not choices[1].itemID or not slot.quantityRequired then return end
                        local row=A.row(tostring(choices[1].itemID),slot.quantityRequired*out.qty/sch.quantityMin)
                        if not row then return end
                        found[#found+1]=row
                    end
                end
            end
        end
    end
    if found and #found>0 and #found<=12 then return found,id end
end
function A.recipe(out)
    local rows,id=A.call(readRecipe,out)
    if rows then return rows,id end
    if A.legacyRecipe then return A.call(A.legacyRecipe,out) end
end
local function readSlot(linkFn,infoFn,i)
    local link=linkFn(i)
    local name,icon,n=infoFn(i)
    if hidden(link) or hidden(name) or hidden(icon) or hidden(n) then return end
    if link==nil and name==nil and icon==nil and (n==nil or n==0) then return false end
    local key=A.key(link)
    if not key or not A.resolve(key) or not name or not A.int(n,1,99999) then return end
    return {key=key,qty=n}
end
local function readSide(linkFn,infoFn,moneyFn)
    local side={slots={}}
    local n=A.call(moneyFn)
    if not hidden(n) then side.money=n end
    for i=1,A.slots do side.slots[i]=A.call(readSlot,linkFn,infoFn,i) end
    return side
end
function A.snapshot()
    return {partner=A.call(A.fullName,"NPC"),fresh=true,events=A.eventsOK==true,
        give=readSide(GetTradePlayerItemLink,GetTradePlayerItemInfo,GetPlayerTradeMoney),
        get=readSide(GetTradeTargetItemLink,GetTradeTargetItemInfo,GetTargetTradeMoney)}
end
