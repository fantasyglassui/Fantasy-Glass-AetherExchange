local _,A=...
local Y,N,P,X=A.seven,A.net,A.plus,A.six
Y.styles={"Master Craftsman","Supplier","Alchemist","Arms Dealer","Quartermaster","Entrepreneur"}
-- Session-only attribution. Allow one real price change per minute for the same
-- seller / variant / audience. No seller identifiers enter price history.
function Y.sample(o,now)
    local log=A.s.reposts7
    local k=o.seller:lower().."/"..o.out.key.."/"..tostring(o.channel)
    local old=log[k]
    if old and now-old.at<60 then
        old.n=old.n+1
        if old.n==2 and old.fee~=o.fee then return true end
        o.repost7=old.n>=3
        if o.repost7 then N.stats.reposts=(N.stats.reposts or 0)+1 end
        return false
    end
    log[k]={at=now,n=1,fee=o.fee}
    return true
end
function Y.signal(o,h)
    h=h or X.history(o.out.key,7)
    local days,prev,last=0
    for i=1,7 do
        local p=h.points[i]
        if p then days=days+1 prev=last last=i end
    end
    local risk=o.repost7 or o.duplicate6 or X.rating(o,{[o.out.key]=h}).risk
    local trend
    if days>=3 and h.n>=5 and h.first>0 and last>=6 then
        local pct=math.floor(100*(h.last/h.first-1)+.5)
        risk=risk or math.abs(pct)>70
        trend=math.abs(pct)<5 and "Steady" or pct>0 and "Rising" or "Falling"
        if not risk then
            local v=h.last+(h.last-h.points[prev].price)/(last-prev)
            trend=trend.."   /   Next day ~"..X.money(math.max(0,math.min(v,h.last*1.2)))
        end
    end
    return risk and "Check outlier" or days>=4 and h.n>=12 and last>=6 and "High" or days>=2 and h.n>=4 and last>=6 and "Medium" or "Low",
        trend or "Too few recent days to forecast",risk,h.n
end
function Y.budget(fee)
    local gold=A.call(GetMoney)
    if issecretvalue and issecretvalue(gold) or type(gold)~="number" then gold=nil end
    local n=A.db.goals7.budget
    local spent=0
    for _,r in ipairs(A.db.receipts) do
        if not r.sold and math.floor(r.at/86400)==math.floor(A.now()/86400) then spent=spent+r.fee end
    end
    local room=n and n-spent-fee
    return "After fees   /   Purse "..X.money(gold and gold-fee).."    /    "..(room and ("Daily budget "..X.money(room)) or "No daily limit"),room
end
function Y.craft(o)
    local recipe=A.db.supplies[o.out.key]
    local buy=X.rating(o).total
    if not recipe or not buy then return "No comparable priced recipe" end
    local cost=A.valuation(recipe.rows)
    if not cost then return "Price the missing reagents" end
    cost=cost*math.ceil(o.out.qty/recipe.yield)
    return "Craft "..X.money(cost).."   /   Buy "..X.money(buy).."   /   "..(cost<buy and "Craft costs less" or cost==buy and "Same estimate" or "Buy costs less")
end
function Y.picks()
    local scores,cache,list={},{},{}
    local function boost(k,n,label)
        local r=scores[k] or {n=0,label=label}
        r.n=r.n+n scores[k]=r
    end
    for _,r in ipairs(A.s.wishes) do boost(r.key,12,"Shopping list") end
    for _,v in pairs(A.db.supplies) do
        local job=type(v.job)=="number" and A.jobs[v.job] or v.job
        if job and job~="Unspecified" and (A.jobs[A.db.profile[1]]==job or A.jobs[A.db.profile[2]]==job) then
            for _,r in ipairs(v.rows) do boost(r.key,4,"Profession supply") end
        end
    end
    for _,r in ipairs(A.db.receipts) do if not r.sold then boost(r.out.key,2,"Bought before") end end
    for _,o in ipairs(A.search("")) do
        if P.lot(o) then
            local t=X.rating(o,cache)
            local r=scores[o.out.key]
            local fav=A.favourite(o)
            local trust=A.db.suppliers7[o.seller:lower()]
            local confidence,trend,risk=Y.signal(o,cache[o.out.key])
            local deal=not risk and t.save and t.save>0
            local n=(r and math.min(20,r.n) or 0)+(fav and 10 or 0)+(trust and 6 or 0)+(deal and 5 or 0)
            if n>0 then list[#list+1]={o=o,reason=r and r.label or fav and "Favourite" or trust and "Preferred" or "Price drop",
                score=n,confidence=confidence,trend=trend,risk=risk,save=deal and t.save} end
        end
    end
    table.sort(list,function(a,b) if a.score==b.score then return A.ref(a.o)<A.ref(b.o) end return a.score>b.score end)
    return list
end
function Y.completed(pin)
    if pin.selling then return end
    local t=pin.terms
    for i,r in ipairs(A.s.wishes) do
        if r.key==t.out.key then
            r.qty=r.qty-t.out.qty
            if r.qty<=0 then table.remove(A.s.wishes,i) A.notify("request","Shopping list   /   "..A.title(r).." complete") end
            break
        end
    end
end
function Y.autofill()
    local rows=A.copy(A.s.wishes)
    for _,e in ipairs(A.s.cart) do
        local o=P.get(e)
        if o then
            for i,r in ipairs(rows) do
                if r.key==o.out.key then
                    r.qty=r.qty-o.out.qty
                    if r.qty<=0 then table.remove(rows,i) end
                    break
                end
            end
        end
    end
    if #rows==0 then return nil,"Nothing left on the current list." end
    local plan,err=P.optimize(rows,A.s.cart,1)
    if not plan then return nil,err end
    if #plan.entries+#A.s.cart>32 then return nil,"Cart full." end
    for _,e in ipairs(plan.entries) do A.s.cart[#A.s.cart+1]=e end
    return true,#plan.missing.." unmatched item types. Review each whole lot."
end
function Y.catalog(key,qty,unit)
    local row,err=A.row(key,qty)
    if not row then return nil,err end
    if not A.int(unit,0,A.MAX) or unit*qty>A.MAX then return nil,"Invalid unit fee." end
    local list=A.db.catalog7
    for _,r in ipairs(list) do if r.key==row.key then r.qty=qty r.unit=unit return true end end
    if #list>=48 then return nil,"Remove a product first." end
    row.unit=unit table.insert(list,1,row) return true
end
function Y.pack(label,rows,discount)
    if not X.validText(label,32) or A.trim(label)=="" or #rows<2 or #rows>6 or #A.db.packs7>=12 or not A.int(discount,0,90) then
        return nil,"Use a named list with 2-6 products, 0-90% off and up to 12 bundles."
    end
    local items={}
    for _,r in ipairs(rows) do
        local product
        for _,v in ipairs(A.db.catalog7) do if v.key==r.key then product=v end end
        if not product or product.unit*r.qty>A.MAX then return nil,"Add each product to your catalogue first." end
        items[#items+1]={key=r.key,qty=r.qty,unit=product.unit}
    end
    table.insert(A.db.packs7,1,{name=label,rows=items,cut=discount})
    return true
end
function Y.quote(rows,off,scope,who)
    if not A.int(off,0,90) or #rows==0 or #rows>6 then return nil,"Check the bundle." end
    local prefs=A.db.prefs7
    local promo=prefs.untilTime and prefs.untilTime>A.now() and prefs.promo or 0
    local shop=A.s.shop6
    local guild=scope=="Guild" and shop and X.visible(shop) and shop.guild and shop.cut or 0
    local loyalty=0
    if scope=="One player" then
        who=A.partner(who)
        if not who or who==A.me() or N.blocked(who) then return nil,"Choose a reachable customer." end
        if A.db.keepHistory then
            for _,r in ipairs(A.db.receipts) do
                if r.sold and r.partner:lower()==who:lower() then loyalty=prefs.loyalty or 0 break end
            end
        end
    else who=nil end
    local lots,total,seen={},0,{}
    local bags=A.bags()
    for _,r in ipairs(rows) do
        if seen[r.key] or not bags or not bags[r.key] or bags[r.key].count<r.qty then return nil,"Check unlocked stock for "..A.title(r) end
        seen[r.key]=true
        local fee=r.unit*r.qty
        for _,cut in ipairs({off,promo,guild,loyalty}) do fee=math.floor(fee*(100-cut)/100+.5) end
        local o={seller=A.me(),out={key=r.key,qty=r.qty},fee=fee,mats={}}
        if not A.valid(o) or A.capacity(o,bags,true)~="Fits by stack count" then return nil,"Check the lot size and fee." end
        lots[#lots+1]=o total=total+fee
    end
    return {lots=lots,total=total,who=who,scope=scope,terms=table.concat({off,promo,guild,loyalty}," / ").."%"}
end
function Y.sell(rows,off,scope,who,preview)
    local t,err=Y.quote(rows,off,scope,who)
    if not t then return nil,err end
    if not preview or preview.terms~=t.terms or preview.scope~=scope or preview.who~=t.who or #t.lots~=#preview.lots then return nil,"Refresh the quote." end
    local count=0
    for i,o in ipairs(t.lots) do
        local p=preview.lots[i]
        if p.fee~=o.fee or p.out.key~=o.out.key or p.out.qty~=o.out.qty then return nil,"Price changed. Refresh." end
        for _,v in ipairs(A.s.localOffers) do
            if i==1 and v.route then count=count+1 end
            if v.out.key==o.out.key and A.available(v,A.now()) then return nil,"Withdraw the existing variant first." end
        end
    end
    if count+#rows>12 or #A.s.localOffers+#rows>100 then return nil,"Make space for these listings first." end
    local posted={}
    for _,o in ipairs(t.lots) do
        local v,msg=A.save(o)
        local ok
        if v then ok,msg=N.list(v,scope,t.who) end
        if not ok then
            if v then A.remove(v) end
            for _,lot in ipairs(posted) do A.withdraw(lot) end
            return nil,msg
        end
        posted[#posted+1]=v
    end
    return posted
end
function Y.awards()
    local sales,repeatBuy,guild,help=0,{},0,0
    local regular=0
    for _,r in ipairs(A.db.receipts) do
        if r.sold then sales=sales+1
        else
            local n=(repeatBuy[r.partner] or 0)+1 repeatBuy[r.partner]=n regular=math.max(n,regular)
        end
        if r.sold and (r.guild7 or r.guild) and r.both then guild=guild+1 end
        if r.sold and (r.project or r.guild7 and r.fee==0) then help=help+1 end
    end
    local t=A.db.trading
    return {{"First successful trade",(t.sold or 0)+(t.bought or 0),1,"recorded trades"},
        {"100 confirmed exchanges",X.sales(),100,"partner confirmations"},
        {"1,000 gold in sales",math.floor(A.income()/10000),1000,"gold"},
        {"Trusted guild supplier",guild,5,"confirmed guild sales"},
        {"Master merchant",sales,50,"recent sales"},
        {"Dedicated customer",regular,5,"purchases from one seller"},
        {"Community contributor",help,3,"project sales or guild donations"}}
end
function Y.best()
    local list={}
    local map=X.pulse()
    local bags=A.bags()
    for _,r in pairs(map) do
        if r.sold>0 or r.want>0 then
            local have=bags and bags[r.key] and bags[r.key].count or 0
            r.need=math.max(0,r.sold-have) list[#list+1]=r
        end
    end
    table.sort(list,function(a,b) return a.sold>b.sold end)
    return list
end
function Y.pulse(now)
    if now>=(A.s.cleanup7 or 0) then
        A.s.cleanup7=now+30
        for k,r in pairs(A.s.reposts7) do if now-r.at>=60 then A.s.reposts7[k]=nil end end
        for k,at in pairs(A.s.caps7) do if now-at>900 then A.s.caps7[k]=nil end end
    end
    local m=A.s.meter7
    local t=N.stats
    if A.V.page=="Network7" then N.dirty=true end
    m.sent=(m.sent or t.sent) m.got=(m.got or t.received)
    m.up=t.sent-m.sent m.down=t.received-m.got m.peak=math.max(m.peak or 0,#N.queue)
    m.sent=t.sent m.got=t.received
    if Y.update then Y.update() end

end
