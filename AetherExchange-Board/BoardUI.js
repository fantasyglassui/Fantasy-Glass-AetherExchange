const {readFileSync}=require("fs");
const assert=require("assert");
class Element {
  constructor(){this.inner=[]}
  append(...nodes){this.inner.push(...nodes)}
  replaceChildren(){this.inner=[]}
  get childElementCount(){return this.inner.length}
}
const roots={};
global.document={querySelectorAll:()=>[],createElement:()=>new Element(),getElementById:id=>roots[id]||(roots[id]=new Element())};
global.location={reload(){}};
global.confirm=()=>true;
const raw=readFileSync("Board.txt","utf8").trim();
const lot={terms:JSON.stringify({key:"901",qty:1,fee:13100,name:"Example blade",mats:[["902",2]]}),owner:"Forge-Test",stamp:1900000000,ref:"Forge-Test/1/1",agreements:1};
let submitted;
global.fetch=async (url,opts)=>{
  assert.strictEqual(url,"/board");
  submitted=JSON.parse(opts.body);
  return {ok:true,json:async()=>({who:"Forge-Test",lots:[lot],history:[],shops:[{title:"Ember",owner:"Forge-Test",description:"Blades",agreements:1}],products:[{key:"901",qty:2,owner:"Forge-Test",label:"Blade",fee:7000}],watch:[{key:"901",cap:0}],prices:[{key:"901",day:123,low:100,high:120,n:2}],guild:{owner:"Forge-Test",title:"Raid",members:["Forge-Test"],targets:[]}})};
};
const get=document.getElementById;
get("search").value="";get("key").value="temporary";
require(process.cwd()+"/app.js");
async function test(){
  get("login").onsubmit({preventDefault(){}});
  await new Promise(resolve=>setImmediate(resolve));
  assert.strictEqual(get("lots").childElementCount,1);
  assert.strictEqual(get("shops").childElementCount,2);
  assert.strictEqual(get("watches").childElementCount,1);
  assert.strictEqual(get("guild").childElementCount,2);
  assert(!get("organizer").hidden);
  get("search").value="unknown";get("search").oninput();
  assert.strictEqual(get("count").textContent,"0 listings");
  get("search").value="blade";get("search").oninput();
  assert.strictEqual(get("count").textContent,"1 listings");
  get("file").files=[{name:"AetherExchange.lua",size:816,text:async()=>'AetherExchangeDB = {["notes"]="private"}\r\nAetherExchangeBoardDigest = "'+raw+'"\r\n'}];
  await get("file").onchange();
  assert(!get("publish").disabled && !get("preview").textContent.includes("private"));
  get("publish").onclick();
  assert.strictEqual(submitted.cmd,"publish");
  assert.strictEqual(submitted.body,Buffer.from(raw.split(":")[2],"hex").toString("utf8"));
  assert(!JSON.stringify(submitted).includes("private"));
  console.log("PASS  Board client sign-in, item search and local file extraction from a real Lua snapshot with a mock request.");
}
test().catch(e=>{console.error(e);process.exitCode=1});