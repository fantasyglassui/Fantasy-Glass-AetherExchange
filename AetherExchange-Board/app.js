"use strict";
const el=id=>document.getElementById(id);
let session="",state=null,draft=null,pending=false;
function node(tag,label){const n=document.createElement(tag);n.textContent=label;return n}
function price(n){return Math.floor(n/10000)+"g "+Math.floor(n/100)%100+"s "+n%100+"c"}
function action(root,label,payload){
  const btn=node("button",label);
  btn.onclick=()=>{if(confirm(label+"? Verify the exact terms in game first."))request(payload)};
  root.append(btn);
}
function render(){
  el("who").textContent=state.who;
  renderExtras();
  for(const key of ["lots","history"]){
    const root=el(key==="lots"?"lots":"records");
    root.replaceChildren();
    for(const row of state[key]){
      const t=JSON.parse(row.terms);
      if(key==="lots" && ![row.owner,t.name,t.key].join(" ").toLowerCase().includes(el("search").value.toLowerCase()))continue;
      const card=node("article",""),info=node("div","");
      const terms=t.mats.map(([k,q])=>q+" × #"+k).join(", ");
      info.append(node("b",t.qty+" × "+t.name+" · "+price(t.fee)),node("small","#"+t.key+" · "+(terms||"Fee only")),
        node("small",row.ref+" · "+new Date(row.stamp*1000).toLocaleString()));
      card.append(info);
      if(key==="lots"){
        info.append(node("small",row.agreements+" agreements as seller"));
        if(row.owner===state.who) action(card,"Withdraw",{cmd:"withdraw",ref:row.ref});
        else action(card,"I completed this trade",{cmd:"report",ref:row.ref});
      }else{
        info.append(node("small","Record "+row.id+" · "+row.buyer+" bought from "+row.owner+" · "+row.state));
        if(row.owner===state.who && row.state==="Reported"){
          action(card,"Confirm sale",{cmd:"confirm",id:row.id});
          action(card,"Dispute",{cmd:"dispute",id:row.id});
        }
      }
      root.append(card);
    }
    if(key==="lots")el("count").textContent=root.childElementCount+" listings";
    if(!root.childElementCount)root.append(node("p",key==="lots"?"No matching listings.":"No records yet."));
  }
}
async function request(payload){
  if(pending)return;
  pending=true;
  try{
    const res=await fetch("/board",{method:"POST",redirect:"error",headers:{"Content-Type":"application/json",Authorization:"Bearer "+session},body:JSON.stringify(payload)});
    const data=await res.json();
    if(!res.ok)throw new Error(data.error||"Check the board connection.");
    state=data;el("entry").hidden=true;el("work").hidden=false;
    el("notice").textContent=payload.cmd==="read"?"":"Board updated.";
    if(payload.cmd==="publish")clearPreview();
    render();
  }catch(e){el("notice").textContent=e.message}
  finally{pending=false}
}
function clearPreview(){draft=null;el("publish").disabled=true;el("preview").textContent="";el("file").value=""}
el("file").onchange=async()=>{
  const file=el("file").files[0];clearPreview();
  try{
    if(!file||file.name!=="AetherExchange.lua"||file.size>8388608)throw Error();
    const hits=[...(await file.text()).matchAll(/^AetherExchangeBoardDigest[ \t]*=[ \t]*"BOARD[67]:(\d{10}):([A-F0-9]+)"[ \t]*\r?$/gm)];
    if(hits.length!==1||hits[0][2].length%2||hits[0][2].length>96000)throw Error();
    const body=new TextDecoder("utf-8",{fatal:true}).decode(Uint8Array.from(hits[0][2].match(/../g),x=>parseInt(x,16)));
    if(body.split("\n")[0]!==state.who)throw Error();
    el("preview").textContent="Seller, then lot ID | revision | item | units | fee in copper | name | materials. A single dash withdraws all lots.\n\n"+body;
    draft={cmd:"publish",stamp:hits[0][1],body};el("publish").disabled=false;
  }catch{el("notice").textContent="No matching board snapshot. Check the character, Realm stock and export setting."}
};
el("publish").onclick=()=>{if(draft&&confirm("Replace your previous listings with this snapshot?"))request(draft)};
el("login").onsubmit=e=>{e.preventDefault();if(!pending){session=el("key").value.trim();el("key").value="";request({cmd:"read"})}};
el("search").oninput=render;
el("refresh").onclick=()=>request({cmd:"read"});
el("logout").onclick=()=>{session="";location.reload()};

for(const form of document.querySelectorAll("form[data-cmd]")){
  form.onsubmit=e=>{
    e.preventDefault();
    const data=Object.fromEntries(new FormData(form));
    if(confirm("Save this change on the community board?")) request({...data,cmd:form.dataset.cmd});
  };
}
function renderExtras(){
  const {guild,who,shops=[],products=[],watch=[],prices=[],invites=[]}=state;
  const q=el("search").value.toLowerCase().trim();
  const line=(root,title,info)=>{
    const card=node("article",""),body=node("div","");
    body.append(node("b",title),node("small",info));card.append(body);el(root).append(card);return card;
  };
  for(const k of ["shops","myshop","watches","prices","guild"])el(k).replaceChildren();
  for(const s of shops){
    const items=products.filter(p=>p.owner===s.owner);
    const visible=[s.title,s.owner,s.description].join(" ").toLowerCase().includes(q);
    const rows=items.filter(p=>visible||(p.key+" "+p.label).toLowerCase().includes(q));
    if(s.owner===who)action(el("myshop"),"Delete shop and catalogue",{cmd:"closeShop"});
    if(!visible&&!rows.length)continue;
    const main=line("shops",s.title+" / "+s.owner,s.description+"   /   "+s.agreements+" confirmed sales");
    main.className="banner";
    for(const p of rows){
      const card=line("shops",p.qty+" x "+p.label+" / "+price(p.fee),"Catalogue #"+p.key+" / Recheck stock");
      if(s.owner===who)action(card,"Remove product",{cmd:"delProduct",key:p.key});
    }
  }
  if(!el("shops").childElementCount)el("shops").append(node("p","No matching shops yet."));
  for(const w of watch){
    const hits=state.lots.filter(l=>{
      const t=JSON.parse(l.terms);
      return !t.mats.length&&t.key===w.key&&(!w.cap||t.fee<=w.cap*t.qty);
    });
    const card=line("watches","#"+w.key+" / "+hits.length+" matches",w.cap?price(w.cap)+" each":"Any cash price");
    const btn=node("button","Show listings");btn.onclick=()=>{el("search").value=w.key;render()};card.append(btn);
    action(card,"Unwatch",{cmd:"unwatch",key:w.key});
  }
  const filtered=prices.filter(p=>q?p.key.includes(q):watch.some(w=>w.key===p.key));
  for(const p of filtered.slice(0,30))line("prices","#"+p.key+" / "+new Date(p.day*86400000).toISOString().slice(0,10),
    price(p.low)+" to "+price(p.high)+" per unit / "+p.n+" asks");
  if(!filtered.length)el("prices").append(node("p","Search by item ID or watch an item for price history."));
  el("makeguild").hidden=!!guild;
  el("organizer").hidden=!guild||guild.owner!==who;
  for(const g of invites){
    const card=line("guild",g.title,"Invitation from "+g.owner);
    action(card,"Join",{cmd:"join",owner:g.owner});action(card,"Decline",{cmd:"leave",member:who});
  }
  if(!guild)return;
  const admin=guild.owner===who;
  const card=line("guild",guild.title,"Organizer / "+guild.owner);
  action(card,admin?"Dissolve guild and clear plans":"Leave guild",{cmd:"leave",member:who});
  for(const member of guild.members){
    const row=line("guild",member,"Guild member");
    if(admin&&member!==who)action(row,"Remove member",{cmd:"leave",member});
  }
  for(const t of guild.targets){
    const row=line("guild","#"+t.key+" / "+t.done+" of "+t.qty,(t.assigned||"Open")+" / due "+new Date(t.due*1000).toLocaleDateString());
    if(admin){
      const btn=node("button","Record total");
      btn.onclick=()=>{const qty=prompt("Total units received",String(t.done));if(qty!==null)request({cmd:"progress",id:t.id,qty})};
      row.append(btn);
    }
  }
}
