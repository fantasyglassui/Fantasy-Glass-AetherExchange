-- Build a reviewable snapshot locally. No report transport or saved report history.
local _,A=...
local V,N=A.V,A.net
local topics={{"bug","Bug report"},{"trade","Trade issue"},{"market","Realm snapshot"},{"sales","Sales recap"}}
local labels={}
for _,pair in ipairs(topics) do labels[pair[1]]=pair[2] end
local function clean(s,max)
    if issecretvalue and issecretvalue(s) then return "" end
    s=tostring(s or "")
    local lower=s:lower()
    if lower:find("webhooks/",1,true) or lower:find("://",1,true) or lower:find("discord.gg/",1,true) then
        return "[link removed]"
    end
    s=s:gsub("|H.-|h(.-)|h","%1"):gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r","")
    s=A.trim(s:gsub("[%c|<>]"," "):gsub("@","(at)"):gsub("[*\096~_]",""):gsub("%s+"," "))
    if #s<=max then return s end
    local cut=max-2
    while cut>1 and s:byte(cut)>=128 and s:byte(cut)<192 do cut=cut-1 end
    return s:sub(1,cut-1).."..."
end
local function stamp(t)
    return A.call(date,"%Y-%m-%d %H:%M",t) or tostring(t)
end
local function bug(d,out)
    local version,build,_,toc=A.call(GetBuildInfo)
    out[#out+1]="WoW Forever "..clean(version,20).." ("..clean(build,10)..")  /  "..clean(toc,8).."  /  "..clean(A.call(GetLocale),8)
    out[#out+1]="Screen  "..clean(d.prior,30).."  /  "..(A.window.aexTheme and "Fantasy Glass UI" or "Standalone glass")
    if d.network then
        local s=N.stats
        local state=not N.active() and "Unavailable or paused" or N.realm.enabled() and "Enabled" or "Off"
        out[#out+1]="Realm  "..state.."  /  "..N.realm.count().." connected  /  "..#N.queue.." queued"
        out[#out+1]="Session  "..s.sent.." sent  /  "..s.received.." received  /  "..s.failed.." failed  /  "..s.held.." throttled"
    end
end
local reasons={"Other issue","Changed terms","Missing goods","Wrong fee","No handover"}
local function trade(d,out)
    local t=d.trade
    out[#out+1]="Player-submitted issue for moderator review  /  "..reasons[d.reason or 1]
    if not t then out[#out+1]="No receipt or listing attached." return end
    out[#out+1]=t.source.."  /  "..t.item
    out[#out+1]="Fee  "..t.fee.."  /  "..t.count.." material types  /  Revision "..t.rev
    if t.id then out[#out+1]="Listing #"..t.id..(t.ticket and "  /  Hold #"..t.ticket or "") end
    if t.ref7 then out[#out+1]="Exchange reference  "..t.ref7 end
    if t.keys7 then out[#out+1]="Exact items  "..t.keys7 end
    if t.both then out[#out+1]="Matching partner confirmations" end
    if t.warning then out[#out+1]="A difference was observed during review. Final state unknown." end
    if t.at then out[#out+1]="Recorded  "..stamp(t.at).." local time" end
    if d.named and t.other then out[#out+1]="Other player  "..t.other end
end
local function market(_,out)
    -- Price history includes narrower audiences. Only aggregate live public Realm data here.
    local groups,list={},{}
    local function group(row)
        if not groups[row.key] then
            local v={key=row.key,ready=0,wanted=0}
            list[#list+1]=v groups[row.key]=v
        end
        return groups[row.key]
    end
    local now=A.now()
    if N.realm.enabled() then
        for _,o in ipairs(A.search("")) do
            if o.channel=="REALM" and o.status=="Available" and o.lease and o.lease>now then
                local g=group(o.out)
                g.ready=g.ready+o.out.qty
                if #o.mats==0 then
                    local unit=math.floor(o.fee/o.out.qty+.5)
                    g.fee=math.min(unit,g.fee or unit)
                end
            end
        end
        for _,o in pairs(A.s.orders) do
            if not o.guild and o.expires>now and o.lease>now then
                local g=group(o.out)
                g.wanted=g.wanted+o.out.qty
            end
        end
    end
    table.sort(list,function(a,b)
        if a.wanted~=b.wanted then return a.wanted>b.wanted end
        if a.ready~=b.ready then return a.ready>b.ready end
        return a.key<b.key
    end)
    if #list==0 then out[#out+1]="No active public offers or orders visible from other players." return end
    out[#out+1]="Top "..math.min(4,#list).." of "..#list.." items seen from other players, by demand"
    out[#out+1]="Units ready / wanted  -  lowest fee-only ask per unit"
    for i=1,math.min(4,#list) do
        local g=list[i]
        out[#out+1]=clean(A.title(g),38).."   "..g.ready.." / "..g.wanted.."   -   "..(g.fee and A.amount(g.fee) or "No fee-only ask")
    end
end
-- Only this opt-in, public-only snapshot is read by the companion. Never serialize the private preview.
function A.plus.export()
    AetherExchangeDigest=nil
    if not A.db.exportRealm or not N.realm.enabled() then return end
    local now=A.now()
    local lines={"AetherExchange 7.0.0  /  Realm snapshot  /  "..stamp(now).." local time"}
    market(nil,lines)
    if #lines<4 then return end
    local body=table.concat(lines,"\n")
    if #body<=1600 then
        local hex=body:gsub(".",function(c) return string.format("%02X",string.byte(c)) end)
        AetherExchangeDigest="AEX7:"..now..":"..hex
    end
end
local export=CreateFrame("Frame")
export:RegisterEvent("PLAYER_LOGOUT")
export:SetScript("OnEvent",function()
    if A.db and A.db.exportRealm then A.call(A.plus.export) end
end)
V.pages.Schedule=function(d)
    V.header("Discord schedule","Export a public Realm snapshot for the optional Windows sender.")
    A.plus.link(543,0,203,"More exports","Export6")
    V.inset(0,70,746,205,"aqua")
    local steps={
        "Enable export on this character. Only current public Realm quantities and fee-only asks are included.",
        "Reload the UI or log out to write the file. The sender cannot read live changes inside the game.",
        "In the sender, enter a trusted text-channel webhook and choose Schedule. Select this character's AetherExchange.lua under SavedVariables, review the preview and start the timer."
    }
    for i,s in ipairs(steps) do
        local y=81+(i-1)*60
        V.center(10,y,40,54,tostring(i),"gold","GameFontNormalLarge")
        V.text(57,y,668,55,s,"text")
    end
    V.text(0,285,738,66,"Keep the sender's schedule open. It skips missing, unchanged, empty or stale snapshots. Stop the timer there to end posting immediately.","dim")
    A.plus.footer()
    V.btn(150,369,186,"Preview snapshot",function() V.discord("market") end)
    V.btn(468,369,278,A.db.exportRealm and "Disable snapshot export" or "Enable snapshot export",function()
        A.db.exportRealm=not A.db.exportRealm A.plus.export() A.refresh()
        V.say("Reload or log out to update the saved file. The sender controls delivery.","aqua")
    end,A.db.exportRealm)
end
local function sales(_,out)
    local day,week=A.totals()
    out[#out+1]="Self-reported sale fees for one character, UTC days"
    out[#out+1]="Today  "..A.amount(day)
    out[#out+1]="Last 7 days including today  "..A.amount(week)
    out[#out+1]="Excludes material values and crafting costs."
    if not A.db.keepHistory then out[#out+1]="History recording is paused." end
end
local builders={bug=bug,trade=trade,market=market,sales=sales}
local function render(d)
    local lines={"AetherExchange 7.0.0  /  "..labels[d.topic].."  /  "..stamp(A.now()).." local time"}
    builders[d.topic](d,lines)
    d.base=table.concat(lines,"\n")
end
local function choose(d,topic)
    d.topic=topic d.reason=nil d.named=false d.network=true d.note=""
    render(d) A.refresh()
end
function V.discord(topic)
    if A.trade.open then return end
    if V.page=="Discord" then
        if labels[topic] and topic~=V.data.topic then choose(V.data,topic) end
        return
    end
    local data=V.data
    local receipt=V.page=="Receipt" and data.r
    local o=receipt or (V.page=="Details" and data.o and data.o.live and data.o)
    local d={topic=labels[topic] and topic or (o and "trade" or "bug"),network=true,note=""}
    if o then
        local other=receipt and receipt.partner or o.seller
        d.trade={source=receipt and (receipt.sold and "Sale receipt" or "Purchase receipt") or "Listing",
            item=clean(A.showItem(o.out),45),fee=A.amount(o.fee),count=#o.mats,
            ref7=o.ref7,keys7=(function()
                local keys={o.out.qty.."x"..o.out.key}
                for _,r in ipairs(o.mats) do keys[#keys+1]=r.qty.."x"..r.key end
                return table.concat(keys,", "):sub(1,340)
            end)(),id=o.id,ticket=o.ticket,both=o.both,warning=o.warning6,
            rev=clean(o.rev or "?",10),at=receipt and receipt.at or nil,
            other=A.person(other) and clean(other,96) or nil}
    end
    V.sub("Discord",d)
end
V.pages.Discord=function(d)
    if not d.base then render(d) end
    V.header("Discord report")
    V.small(400,4,342,"PRIVATE PREVIEW     /     MANUAL POST ONLY","aqua"):SetJustifyH("RIGHT")
    for i,pair in ipairs(topics) do
        local topic=pair[1]
        V.btn((i-1)*189,39,179,pair[2],function()
            if d.topic~=topic then choose(d,topic) end
        end,topic==d.topic)
    end
    local hints={
        bug="Describe what you did, what happened and what you expected.",
        trade="Choose a reason. Share privately with moderators.",
        market="Public Realm listings and orders only. Refresh before sharing.",
        sales="Includes your personal sale fees. Check both amounts before sharing."
    }
    V.text(0,76,d.topic=="trade" and 343 or 532,32,hints[d.topic],"dim")
    if d.topic=="trade" then
        V.btn(350,78,181,reasons[d.reason or 1],function()
            d.reason=(d.reason or 1)%#reasons+1 render(d) A.refresh()
        end,false,28)
    end
    if d.topic=="bug" then
        V.btn(540,78,206,d.network and "Remove network data" or "Include network data",function()
            d.network=not d.network render(d) A.refresh()
        end,false,28)
    elseif d.topic=="trade" and d.trade and d.trade.other then
        V.btn(540,78,206,d.named and "Remove player name" or "Include player name",function()
            d.named=not d.named render(d) A.refresh()
        end,d.named,28)
    end
    V.inset(0,115,746,177,"aqua")
    local box=V.reportField(13,126,720,154)
    local function update()
        local note=clean(d.note,165)
        box.preview=d.base..(note~="" and "\nNote  "..note or "")
        box:SetText(box.preview)
        box:SetCursorPosition(0)
    end
    update()
    V.small(0,298,746,"OPTIONAL NOTE    /    Omit passwords, private chat and webhook links. Changing type clears the note.","gold")
    V.input(0,321,746,d.note,function(t) d.note=t update() end,nil,160)
    V.returnButton(d)
    V.btn(116,369,134,"Refresh data",function() render(d) A.refresh() end)
    V.small(263,374,289,"Ctrl+C, then paste into Discord.","aqua")
    V.btn(551,369,195,"Select report",function()
        V.focus(box)
        V.say("Press Ctrl+C, then Ctrl+V in Discord or the optional Windows sender. Review before posting.","aqua")
    end,true)
end
V.hints.Discord="The add-on prepares text locally. Private notes, chat and account totals stay out of the report."
