local _,A=...
local V={pages={},tabs={},pool={},active={},timers={},page="Home",offset=1,data={}}
A.V=V
local function alloc(kind,make)
    local group=V.pool[kind]
    if not group then group={} V.pool[kind]=group end
    local w=table.remove(group) or make()
    w:Show()
    w:ClearAllPoints()
    V.active[#V.active+1]={kind,w}
    return w
end
function V.text(x,y,w,h,text,color,font)
    font=font or "GameFontHighlight"
    local s=alloc(font,function() return A.label(V.root,0,0,1,1,"",nil,font) end)
    s:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    s:SetSize(w,h)
    s:SetJustifyH("LEFT")
    A.ink(s,color)
    s:SetText(text or "")
    return s
end
function V.small(x,y,w,text,color)
    return V.text(x,y,w,18,text,color or "dim","GameFontNormalSmall")
end
function V.bar(x,y,w,h,color)
    local f=alloc("bar",function()
        local t=V.root:CreateTexture(nil,"BACKGROUND")
        return t
    end)
    f:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    f:SetSize(w,h)
    A.paint(f,"SetColorTexture",color or "base",h==1 and .92 or .68)
    return f
end
function V.image(which,x,y,size)
    local t=alloc("spot",function() return V.root:CreateTexture(nil,"ARTWORK") end)
    A.at(t,V.root,x,y,size,size)
    t:SetTexture(A.paths)
    t:SetTexCoord((which-1)/3,which/3,0,1)
end
function V.choice(x,y,w,h,fn)
    local button=alloc("choice",function()
        local b=CreateFrame("Button",nil,V.root)
        local glow=b:CreateTexture(nil,"HIGHLIGHT")
        glow:SetAllPoints(b)
        A.paint(glow,"SetColorTexture","aqua",.065)
        return b
    end)
    A.at(button,V.root,x,y,w,h)
    button:SetScript("OnClick",fn)
    button:SetScript("OnEnter",nil) button:SetScript("OnLeave",nil)
    return button
end
function V.center(x,y,w,h,text,color,font)
    local t=V.text(x,y,w,h,text,color,font)
    t:SetJustifyH("CENTER")
    return t
end
function V.line(x,y,w,h,key,alpha)
    local t=alloc("rim",function() return V.root:CreateTexture(nil,"BORDER") end)
    A.at(t,V.root,x,y,w,h)
    A.paint(t,"SetColorTexture",key,alpha or 1)
    return t
end
function V.inset(x,y,w,h,key)
    V.bar(x,y,w,h,"base")
    V.line(x,y,w,1,key,.68)
    V.line(x,y+h-1,w,1,"border",.86)
    V.line(x,y+1,1,h-2,"border",.65)
    V.line(x+w-1,y+1,1,h-2,"border",.65)
    V.line(x+5,y+5,12,1,key,.82)
    V.line(x+5,y+6,1,10,key,.82)
    V.line(x+w-17,y+h-6,12,1,key,.72)
    V.line(x+w-6,y+h-16,1,10,key,.72)
end
function V.btn(x,y,w,text,fn,primary,h)
    h=h or 30
    local b=alloc("btn",function() return A.button(V.root,0,0,w,h,"",nil) end)
    b:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    A.styleButton(b,w,h,primary and "primary")
    b.label:SetText(text)
    b:SetScript("OnClick",fn)
    return b
end
function V.input(x,y,w,value,set,enter,limit)
    local e=alloc("edit",function()
        local b=A.editBox(V.root,w,30)
        b:SetAutoFocus(false)
        b:SetTextInsets(8,8,0,0)
        b:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        b:SetScript("OnTabPressed",function(self)
            if self.aexNext and not (IsShiftKeyDown and IsShiftKeyDown()) then self.aexNext() return end
            local n=#V.fields
            for i,f in ipairs(V.fields) do
                if f==self then
                    local step=IsShiftKeyDown and IsShiftKeyDown() and -1 or 1
                    V.focus(V.fields[(i-1+step)%n+1])
                    break
                end
            end
        end)
        return b
    end)
    e:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    e:SetSize(w,30)
    V.fields[#V.fields+1]=e
    if e.aexField then A.at(e.aexField,e,1,1,w-2,28) end
    e.aexNext=nil
    e:SetScript("OnUpdate",nil)
    e:SetScript("OnReceiveDrag",nil)
    e:SetMaxLetters(limit or 512)
    e:SetScript("OnTextChanged",nil)
    e:SetText(value or "")
    e:SetCursorPosition(0)
    e:SetScript("OnTextChanged",function(self,user) if user and set then set(self:GetText()) end end)
    e:SetScript("OnEnterPressed",function(self) self:ClearFocus() if enter then enter() end end)
    return e
end
-- Use a dedicated multiline control. Single-line forms cannot inherit report text or scripts.
function V.reportField(x,y,w,h)
    local box=alloc("reportText",function()
        local e=CreateFrame("EditBox",nil,V.root)
        e:SetAutoFocus(false)
        e:SetMultiLine(true)
        e:SetFontObject("GameFontHighlight")
        A.font(e,"GameFontHighlight")
        A.ink(e,"text")
        e:SetJustifyH("LEFT")
        e:SetMaxLetters(1900)
        e:SetScript("OnEscapePressed",function(self) self:ClearFocus() end)
        e:SetScript("OnTextChanged",function(self,user)
            if user then self:SetText(self.preview or "") self:HighlightText() end
        end)
        return e
    end)
    A.at(box,V.root,x,y,w,h)
    return box
end
function V.focus(e)
    e:SetFocus()
    e:HighlightText()
end
function V.icon(x,y,row,size)
    local t=alloc("icon",function() return V.root:CreateTexture(nil,"ARTWORK") end)
    t:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    t:SetSize(size,size)
    local info=A.resolve(row.key)
    t:SetTexture(info and info.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
    local hover=alloc("hover",function()
        local b=CreateFrame("Button",nil,V.root)
        b:SetScript("OnLeave",function(self) if GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
        return b
    end)
    hover:SetPoint("TOPLEFT",V.root,"TOPLEFT",x,-y)
    hover:SetSize(size,size)
    hover:SetScript("OnEnter",function(self)
        if info and info.link then
            GameTooltip:SetOwner(self,"ANCHOR_LEFT")
            GameTooltip:SetHyperlink(info.link)
            GameTooltip:AddLine("Item  "..row.key,.5,.92,.87,true)
            GameTooltip:Show()
        end
    end)
end
function V.say(msg,color)
    A.ink(A.status,color or "alert")
    A.status:SetText(msg or "")
end
function V.header(text,subtitle)
    V.text(0,0,740,26,text,"gold","GameFontNormalLarge")
    if subtitle then V.text(0,28,740,23,subtitle,"dim") end
end
V.hints={
    Home="Choose a section or a quick action. Open a listing to review exact terms.",
    Favourites="Saved items and sellers are private to this character.",
    Analytics="Earnings count only completed sales you record. Asking prices can differ from actual sales.",
    Board="Crafting orders expire after 15 minutes. Keep all materials until the final trade.",
    Batch="Only selected, unlocked items are shared. Check every quantity and fee.",
    Pricing="Auctionator estimates use local data. Enter exact unit prices to refine the comparison.",
    ["Find gear"]="Live listings update automatically. You control every trade in the normal trade window.",
    ["My stock"]="A draft stays private. You choose when to share an offer and who gets the hold.",
    Requests="After a trade, come back here to record what happened.",
    Edit="Tab moves to the next field. You can choose items from your bags instead of typing IDs.",
    Hold="Enter a name or select your current target. Choosing a buyer still requires confirmation.",
    Bags="Only unlocked, unbound items are listed. Check tradability in the item tooltip.",
    Audience="Choose who receives the item, materials and fee. Private drafts are never shared.",
    Compare="You only need to price the materials that differ between the offers.",
    History="Only sales you mark completed count towards fee income.",
    Guide="Listing updates use the add-on channel. You control chat, items, money and acceptance.",
    Settings="These preferences apply to this character.",
}
local function guide()
    if V.page=="Guide" then
        local d=V.data
        V.page,V.data,V.offset=d.prior,d.values,d.start
        A.refresh()
    else
        V.go("Guide",{prior=V.page,values=V.data,start=V.offset,tab=V.data.tab or V.page})
    end
end
function A.buildGuideButton(body)
    V.guide=A.button(body,596,12,124,27,"Quick guide",guide)
end
V.pages.Guide=function()
    V.header("How to make one trade")
    local steps={
        {"Browse or post a request","Use Browse to filter listings. Save items in Favourites for alerts. For a custom item, use Orders, then Crafting orders."},
        {"Sell a finished item","Choose a bag item in Sell or offer it from a crafting order. Check the recipe and fee. Bulk listings are fee only."},
        {"Reserve one lot","Open Orders to review buyers. Approve one to reserve the lot for up to five minutes. Both checklists update automatically."},
        {"Make one trade","Check the player, items and money in the normal trade window. Both players decide whether to accept. Record the outcome in Orders."},
    }
    for i,step in ipairs(steps) do
        local y=36+(i-1)*79
        V.bar(0,y,746,74,i%2==0 and "base" or "deep")
        V.center(5,y+7,47,56,tostring(i),"gold","GameFontNormalLarge")
        V.text(58,y+4,670,23,step[1],"aqua","GameFontNormal")
        V.text(58,y+26,670,44,step[2])
    end
    V.btn(554,369,192,"Back to my task",guide,true)
end
function V.timer(x,y,w,o,short)
    local t=V.small(x,y,w,"","aqua")
    V.timers[#V.timers+1]={t,o,short}
end
function V.updateTime()
    for _,pair in ipairs(V.timers) do
        local s,o=pair[1],pair[2]
        local now=A.now()
        local n=math.max(0,(o.untilTime or o.expires or now)-now)
        local tm=string.format("%d:%02d",math.floor(n/60),n%60)
        local age=math.max(0,math.floor((now-(o.checked or now))/60))
        s:SetText(o.status=="Held" and ("Hold  "..tm) or pair[3] and (tm.." left") or ("Checked "..age.."m ago   /   "..tm.." left"))
    end
end
function V.pager(x,y,n,size)
    V.offset=math.max(1,math.min(V.offset,math.ceil(n/size)))
    if n>size then
        V.btn(x,y,34,"<",function() V.offset=math.max(1,V.offset-1) A.refresh() end,false,24)
        V.small(x+44,y+3,61,V.offset.." / "..math.ceil(n/size))
        V.btn(x+104,y,34,">",function() V.offset=V.offset+1 A.refresh() end,false,24)
    end
    return (V.offset-1)*size+1,math.min(V.offset*size,n)
end
function V.go(page,data)
    V.page=page V.data=data or {} V.offset=1
    A.refresh()
end
function V.back(name,x,y)
    V.btn(x or 0,y or 369,110,"Back",function() V.go(name) end)
end
local tabs={{"Home",88},{"Find gear",98,"Browse"},{"My stock",85,"Sell"},{"Requests",116,"Orders"},
    {"Favourites",120},{"Analytics",111},{"Settings",104}}
function A.build(body)
    local x=16
    for _,entry in ipairs(tabs) do
        local page=entry[1]
        V.tabs[page]=A.button(body,x,58,entry[2],31,entry[3] or page,function() V.go(page) end)
        V.tabs[page].aexWidth=entry[2]
        x=x+entry[2]+4
    end
    V.root=A.box(body,16,102,746,406)
    V.pinLabel=A.label(body,287,10,163,31,"","aqua","GameFontNormalSmall")
    V.pinLabel:SetJustifyH("RIGHT")
end
function V.badge()
    local n=A.net.incoming()
    V.tabs.Requests.label:SetText(n>0 and ("Orders ("..n..")") or "Orders")
    local p=A.s.pin
    local status=A.s.pending and "Orders  /  Record outcome" or n>0 and (n.." buyer request"..(n~=1 and "s" or "")) or
        p and (p.selling and p.source.ticket and not p.source.ack and "Awaiting buyer receipt" or "Orders  /  Terms pinned") or
        (A.net.pending and A.net.pending.o.progress) or ""
    V.pinLabel:SetText(status)
    local nJobs=#A.keys(A.s.contracts)
    A.workButton.label:SetText(nJobs>0 and ("Workbench ("..nJobs..")") or "Workbench")
end
function A.refresh()
    if A.floating then A.updateFloat() end
    if A.model5 then A.model5:Hide() end
    if not V.root or not A.window:IsShown() then return end
    for _,entry in ipairs(V.active) do
        local kind,w=entry[1],entry[2]
        if kind=="edit" then w:ClearFocus() end
        if kind=="reportText" then w:ClearFocus() w.preview=nil w:SetText("") end
        if (kind=="hover" or kind=="choice") and GameTooltip:IsOwned(w) then GameTooltip:Hide() end
        if kind=="bar" then w:SetDrawLayer("BACKGROUND") end
        w:Hide()
        table.insert(V.pool[kind],w)
    end
    V.active={} V.timers={} V.fields={}
    local page=V.page
    for name,b in pairs(V.tabs) do
        A.styleButton(b,b.aexWidth,31,name==(V.data.tab or page) and "selected" or "tab")
    end
    V.badge()
    V.guide.label:SetText(page=="Guide" and "Back" or "Quick guide")
    local errorText=A.net.errorUntil and A.now()<A.net.errorUntil and A.net.error
    V.say(errorText or A.s.notice or V.hints[page] or "Check both sides of the trade before accepting.",(errorText or A.s.notice) and "alert" or "dim")
    A.s.notice=nil
    A.seven.page(page)
    V.pages[page](V.data)
    V.updateTime()
end
function V.limit(o,selling)
    local bags=A.bags()
    local fit,b,s=A.capacity(o,bags,selling)
    local amount=A.call(GetMoney)
    if issecretvalue and issecretvalue(amount) then amount=nil end
    local msg=fit.."   /   Buyer "..b.slots.."/6   /   Seller "..s.slots.."/6"
    if not selling and type(amount)=="number" and amount<o.fee then msg=msg.."   /   Short "..A.amount(o.fee-amount) end
    if b.short then msg=msg.."   /   Materials missing" end
    if selling and s.short then msg=msg.."   /   Finished stock missing" end
    return msg,b,fit
end
function V.pin(o,selling)
    if A.net.pending or (A.s.pin and A.s.pin.source.ticket) then V.say("Finish or cancel your live agreement first.") return end
    local p,err=A.pin(o,selling,A.bags())
    if not p then V.say(err) return end
    if not selling then A.request(o) end
    V.go("Requests")
    V.say("Pinned locally. Confirm the identical revision with the other player. Open the normal trade window yourself.","aqua")
end
function V.showOffer(o,tab,back)
    V.go("Details",{o=o,tab=tab or "Find gear",back=back})
end
function V.details(o,selling,start)
    local y=start or 0
    V.bar(0,y,746,67,"base")
    V.icon(10,y+11,o.out,44)
    V.text(65,y+4,385,30,A.showItem(o.out),"text","GameFontNormalLarge")
    V.small(65,y+34,385,o.seller.."   /   Revision "..o.rev,"aqua")
    V.text(462,y+6,264,24,"Fee    "..A.amount(o.fee),"gold")
    if A.available(o,A.now()) then V.timer(462,y+34,275,o) else V.small(462,y+34,270,o.status) end
    local msg,b,fit=V.limit(o,selling)
    V.text(0,y+72,746,25,msg,fit~="Fits by stack count" and "alert" or "aqua")
    V.small(0,y+105,370,selling and "YOU RECEIVE     /     MATERIALS" or "YOU GIVE     /     MATERIALS","gold")
    V.small(397,y+105,195,selling and "BUYER'S BAGS" or "IN BAGS     /     MISSING","gold")
    V.small(610,y+105,130,"STACKS","gold")
    local first,last=V.pager(608,y+253,#b.lines,4)
    if #b.lines==0 then V.text(0,y+139,400,22,"No materials requested.","dim") end
    for i=first,last do
        local line=b.lines[i]
        local top=y+126+31*(i-first)
        V.bar(0,top,746,29,(i%2==0) and "base" or "deep")
        V.icon(4,top+2,line.row,25)
        V.text(37,top,351,29,A.showItem(line.row))
        local have=line.have
        local show=have and (have.."     /     "..line.missing) or "Check manually"
        if selling then show="Confirm together" end
        V.text(397,top,194,29,show,(line.missing and line.missing>0) and "alert" or "dim")
        V.text(610,top,115,29,tostring(line.slots),"aqua")
    end
    V.small(0,y+257,590,"Output item  "..o.out.key.."    /    Hover an icon for its full item data.")
    return fit
end
