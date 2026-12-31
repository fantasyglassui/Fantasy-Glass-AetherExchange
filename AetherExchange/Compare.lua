local _,A=...
-- Pure comparison. No frame access, money rounding or display-name matching.
function A.compare(pin,snapshot)
    local s=snapshot or {}
    local t=pin.terms
    local diff,unknown={},{}
    local function mismatch(v) diff[#diff+1]=v end
    local function unsure(v) unknown[#unknown+1]=v end
    if not s.fresh then unsure("Trade data is stale.") end
    if not s.events then unsure("Trade updates are incomplete.") end
    if pin.manual then unsure("Check the private terms and slot limits manually.") end
    if not A.person(s.partner) or not A.person(pin.partner) then
        unsure("Check partner name and realm.")
        if type(s.partner)=="string" and s.partner:match("^[%a\128-\255]+$") and A.person(pin.partner)
            and pin.partner:match("^[^-]+"):lower()~=s.partner:lower() then
            mismatch("Partner is "..s.partner..", expected "..pin.partner..".")
        end
    elseif pin.partner:lower()~=s.partner:lower() then
        mismatch("Partner is "..s.partner..", expected "..pin.partner..".")
    end
    local function check(label,side,items,fee)
        if type(side)~="table" then unsure(label..": missing trade data.") return end
        if not A.int(side.money,0,A.MAX) then unsure(label..": check money.")
        elseif side.money~=fee then
            local delta=side.money-fee
            mismatch(label..": "..A.amount(math.abs(delta))..(delta>0 and " extra" or " missing").." in money.")
        end
        local actual,expected={},{}
        local incomplete=false
        for _,m in ipairs(items) do expected[m.key]=m.qty end
        local slots=side.slots or {}
        for i=1,A.slots do
            local r=slots[i]
            if r~=false then -- false means an explicitly empty transferable slot.
                if type(r)~="table" or not r.key or A.key(r.key)~=r.key or not A.int(r.qty,1,99999) then
                    incomplete=true
                    unsure(label.." slot "..i..": check item, variant and quantity.")
                else
                    actual[r.key]=(actual[r.key] or 0)+r.qty
                end
            end
        end
        for _,m in ipairs(items) do
            local n=actual[m.key] or 0
            if n>m.qty or (n<m.qty and not incomplete) then
                mismatch(label..": "..(n==0 and "missing " or "wrong quantity for ").."#"..m.key.." ("..n.."/"..m.qty..").")
            end
        end
        for key,n in pairs(actual) do
            if not expected[key] then mismatch(label..": unexpected item or variant #"..key.." x"..n..".") end
        end
    end
    local seller,buyer={t.out},t.mats
    check("You give",s.give,pin.selling and seller or buyer,pin.selling and 0 or t.fee)
    check("You receive",s.get,pin.selling and buyer or seller,pin.selling and t.fee or 0)
    return {state=#diff>0 and "Mismatch" or #unknown>0 and "Cannot verify" or "Matches agreed terms",
        differences=diff,unknown=unknown,snapshot=s}
end
function A.resetResult(session,reason)
    session.result=nil
    session.reason=reason
    session.generation=(session.generation or 0)+1
    return session.generation
end
function A.evaluate(session,source)
    local generation=A.resetResult(session,"Checking both sides.")
    if not session.pin then return end
    local ok,s=pcall(source)
    if session.generation~=generation then return end
    local good,res=pcall(A.compare,session.pin,ok and s or {})
    if good then session.result=res end
    return session.result
end
