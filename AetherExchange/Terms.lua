local _,A=...
local floor=math.floor
A.MAX=99999999999
A.slots=6
function A.int(n,lo,hi)
    return type(n)=="number" and n>=lo and n<=hi and n==floor(n)
end
function A.trim(s) return (s or ""):match("^%s*(.-)%s*$") end
function A.copy(t)
    if type(t)~="table" then return t end
    local c={}
    for k,v in pairs(t) do c[k]=A.copy(v) end
    return c
end
function A.amount(n)
    if not A.int(n,0,9007199254740991) then return "?" end
    local g,s,c=floor(n/10000),floor(n/100)%100,n%100
    local t={}
    if g>0 then t[#t+1]=g.."g" end
    if s>0 then t[#t+1]=s.."s" end
    if c>0 or n==0 then t[#t+1]=c.."c" end
    return table.concat(t," ")
end
function A.money(text)
    local s=A.trim(text):lower()
    if s=="0" then return 0 end
    local n,count=0,0
    for _,part in ipairs({{"g",10000},{"s",100},{"c",1}}) do
        local v,rest=s:match("^(%d+)%s*"..part[1].."%s*(.*)$")
        if v then
            if #v>11 then return end
            n=n+tonumber(v)*part[2]
            count=count+1
            s=rest
        end
    end
    if count>0 and s=="" and A.int(n,0,A.MAX) then return n end
end
function A.person(name)
    if type(name)~="string" or #name>96 then return end
    local char,realm=name:match("^([%a\128-\255 ]+)%-([%w'\128-\255%-]+)$")
    if char and not char:find("^ ") and not char:find(" $") and not char:find("  ") and #char<=48 and realm:find("[%w\128-\255]") then return name end
end
-- Keep enchant, gems, random suffix/seed, bonuses and all opaque trailing
-- fields. Viewer level/spec are not properties of the exchanged item.
function A.key(raw)
    if type(raw)~="string" or #raw>512 then return end
    raw=A.trim(raw)
    local link=raw:match("^|c%x%x%x%x%x%x%x%x|Hitem:([%d:%-]+)|h%[[^|%c]+%]|h|r$")
        or raw:match("^|cnIQ%d+:|Hitem:([%d:%-]+)|h%[[^|%c]+%]|h|r$")
        or raw:match("^|Hitem:([%d:%-]+)|h%[[^|%c]+%]|h$")
    local s=link or raw:match("^item:([%d:%-]+)$") or raw:match("^([%d:%-]+)$")
    if not s or #s>220 then return end
    local fields={}
    for part in (s..":"):gmatch("([^:]*):") do
        if part~="" and (not part:match("^%-?%d+$") or #part>11) then return end
        local n=tonumber(part) or 0
        if math.abs(n)>4294967295 or #fields>=64 then return end
        fields[#fields+1]=n==0 and "" or tostring(n)
    end
    if not A.int(tonumber(fields[1]),1,2147483647) then return end
    if #fields>=9 then fields[9]="" end
    if #fields>=10 then fields[10]="" end
    return (table.concat(fields,":"):gsub(":+$",""))
end
function A.row(raw,quantity)
    local key=A.key(raw)
    if not key then return nil,"Use a valid item ID, item string or complete item link." end
    if not A.int(quantity,1,99999) then return nil,"Use a whole quantity from 1 to 99999." end
    local info=A.resolve(key)
    if not info or info.key~=key or not info.name then
        return nil,"Item #"..key.." is unknown or not cached. Inspect the item, then retry."
    end
    return {key=key,qty=quantity}
end
function A.title(row,link)
    local i=A.resolve(row.key)
    return (i and ((link and i.link) or i.name)) or ("#"..row.key)
end
function A.showItem(row,link)
    return row.qty.."x "..A.title(row,link)
end
function A.list(rows,link)
    local out={}
    for _,r in ipairs(rows) do out[#out+1]=A.showItem(r,link) end
    return #out>0 and table.concat(out,", ") or "No materials"
end
function A.valid(o)
    if type(o)~="table" or not A.person(o.seller) then return nil,"Use Character-Realm for the seller." end
    if not A.int(o.fee,0,A.MAX) then return nil,"Set a fee such as 25g 1c, or 0." end
    if type(o.out)~="table" or type(o.mats)~="table" or #o.mats>12 then return nil,"Use one output and up to 12 materials." end
    local function check(r)
        if type(r)~="table" or type(r.key)~="string" or A.key(r.key)~=r.key then return nil,"Invalid item." end
        return A.row(r.key,r.qty)
    end
    local ok,err=check(o.out)
    if not ok then return nil,err end
    local seen={}
    for _,m in ipairs(o.mats) do
        ok,err=check(m)
        if not ok then return nil,err end
        if seen[m.key] then return nil,"Combine duplicate material quantities." end
        seen[m.key]=true
    end
    return true
end
function A.ref(o) return o.seller:lower().."/"..o.id end
local function packed(row) return row.qty.."x"..row.key end
function A.pack(o)
    local parts={"L",o.seller:gsub(" ","~"),o.id,o.rev,o.checked,o.expires,o.mode or "A",o.untilTime or 0,
        o.buyer and o.buyer:gsub(" ","~") or "-",o.fee,packed(o.out)}
    for _,m in ipairs(o.mats) do parts[#parts+1]=packed(m) end
    return table.concat(parts," ")
end
local function decimal(token)
    if token and #token<=13 and token:match("^%d+$") then return tonumber(token) end
end
function A.decode(raw,now,source)
    if type(raw)~="string" or #raw>4096 or raw:find("[%c|]") then return nil,"Invalid marketplace payload." end
    local t={}
    for w in raw:gmatch("%S+") do t[#t+1]=w end
    if t[1]~="L" or #t<11 or #t>23 then return nil,"Unrecognized market record." end
    local o={seller=t[2]:gsub("~"," "),id=decimal(t[3]),rev=decimal(t[4]),checked=decimal(t[5]),expires=decimal(t[6]),
        mode=t[7],untilTime=decimal(t[8]),buyer=t[9]:gsub("~"," "),fee=decimal(t[10]),mats={}}
    if not A.person(o.seller) or (source and source:lower()~=o.seller:lower()) or not A.int(o.id,1,999999999999) or not A.int(o.rev,1,99999999)
        or not A.int(o.checked,now-900,now+3) or not A.int(o.expires,now+1,now+903)
        or o.expires-o.checked~=900 then return nil,"Invalid or expired offer. Ask for fresh terms." end
    if o.mode=="H" then
        if not A.person(o.buyer) or not A.int(o.untilTime,now+1,math.min(o.expires,now+303)) then return nil,"Invalid or expired hold." end
    elseif (o.mode~="A" and o.mode~="W") or o.untilTime~=0 or o.buyer~="-" then
        return nil,"Invalid stock state."
    else o.untilTime=nil o.buyer=nil end
    for i=11,#t do
        local q,key=t[i]:match("^(%d+)x([%d:%-]+)$")
        if not key or A.key(key)~=key then return nil,"Malformed item data." end
        local row={key=key,qty=decimal(q)}
        if i==11 then o.out=row else o.mats[#o.mats+1]=row end
    end
    local ok,err=A.valid(o)
    if not ok then return nil,err end
    return o
end
-- Calculate the minimum actual bag stacks needed, without assuming the
-- player will consolidate partial stacks. A shortage is not a spare item.
function A.plan(rows,bags)
    local p={slots=0,lines={},known=true,short=false}
    for _,r in ipairs(rows) do
        local item=A.resolve(r.key)
        local size=item and item.stack
        local bag=bags and bags[r.key]
        local have=bags and (bag and bag.count or (not bags.unknown and 0 or nil))
        local need=r.qty
        local n=0
        if bag then
            local stacks=A.copy(bag.stacks)
            table.sort(stacks,function(a,b) return a>b end)
            for _,v in ipairs(stacks) do
                if need<=0 then break end
                need=need-v
                n=n+1
            end
        end
        if not A.int(size,1,9999999) then p.known=false
        elseif need>0 then n=n+math.ceil(need/size) end
        p.slots=p.slots+n
        if have and have<r.qty then p.short=true end
        p.lines[#p.lines+1]={row=r,have=have,missing=have and math.max(0,r.qty-have),slots=n}
    end
    return p
end
function A.capacity(o,bags,selling)
    local buyer=A.plan(o.mats,not selling and bags or nil)
    local seller=A.plan({o.out},selling and bags or nil)
    local state="Fits by stack count"
    if buyer.slots>A.slots or seller.slots>A.slots then state="Does not fit one trade"
    elseif not seller.known or not buyer.known or not bags or (bags.unknown and not selling) then state="Check capacity manually" end
    return state,buyer,seller
end
-- Evaluate the marginal cost. Shared materials cancel before prices are required.
function A.difference(left,right,prices)
    local delta,keys={},{}
    local function sum(rows,sign)
        for _,m in ipairs(rows) do
            if not delta[m.key] then delta[m.key]=0 keys[#keys+1]=m.key end
            delta[m.key]=delta[m.key]+sign*m.qty
        end
    end
    sum(left.mats,-1) sum(right.mats,1)
    local total=right.fee-left.fee
    for _,k in ipairs(keys) do
        if delta[k]~=0 then
            if not prices[k] then total=nil
            elseif total then
                local room=9007199254740991-math.abs(total)
                if prices[k]>math.floor(room/math.abs(delta[k])) then return nil,keys,delta,"Value exceeds the exact copper limit." end
                total=total+delta[k]*prices[k]
            end
        end
    end
    return total,keys,delta
end
