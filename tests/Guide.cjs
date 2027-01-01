const vm = require('node:vm'),fs=require('node:fs'),assert=require('node:assert/strict');
const html=fs.readFileSync('docs/Salmans-IT-Guide-v1.2.html','utf8');
// Visitors should see all fifteen pictures without expanding a section.
for(const id of ['walkthrough','introWalkthrough']) assert(html.includes(`<details id="${id}" open>`),id);
for(const name of ['README.md','README.ar.md']){
 const readme=fs.readFileSync(name,'utf8');
 const cmds=Array.from(readme.matchAll(/^\| [^|]+ \| .\.\\START-HERE\.cmd (\w+)(?: ar)?. \|/gm),m=>m[1]);
 const expected=JSON.parse(fs.readFileSync('src/catalog.json','utf8')).tools.map(t=>t.id);
 assert.deepEqual(cmds,expected,'task order in '+name);
 const gallery=readme.split('\n## ')[1];
 assert(!gallery.includes('<details'),name);
 const pictures=Array.from(gallery.matchAll(/!\[[^\]]+\]\(docs\/walkthrough\/([^)]+)\)/g),m=>m[1]);
 assert.deepEqual(pictures,["01-GitHub.png","Windows-ZIP-Help.png","02-Windows.png","03-First-Check.png","04-Tools.png","05-Readiness.png","06-Live-Ping.png","07-Changes.png","08-Share.png","09-Invoice.png","10-Game-Test.png","11-Record.png","12-Compare.png","13-Drivers.png","14-Manufacturer.png"],name);
}
for(const file of fs.readdirSync('src').filter(n=>n.endsWith('.xaml'))){
 const source=fs.readFileSync('src/'+file,'utf8');
 for (const m of source.matchAll(/<(ControlTemplate|DataTemplate)\b[\s\S]*?<\/\1>/g)){
  assert(!/\sName="/.test(m[0]),'Template part registered as a window control in '+file);
 }
}
const quick=fs.readFileSync('docs/First-Test.html','utf8');
const help=quick.split('id="capture-help">')[1].split('id="fpsFallback"')[0];
for (const name of ['Game test','اختبار اللعب']) {
  assert(help.split('<b class="window-ref">'+name+'</b>').length >= 3,'Highlight the window for both switches in '+name);
}
assert(!/\bMint\b|مينت/.test(help));
assert(quick.includes('.window-ref{white-space:nowrap;color:#69e6c4'));
assert(fs.readFileSync('src/Gaming.xaml','utf8').includes('Name="Title" Foreground="#69E6C4"'));
for (const pic of ["10-Game-Test.png","11-Record.png","12-Compare.png","13-Drivers.png","14-Manufacturer.png"]) assert(quick.includes('src="walkthrough/'+pic+'"'),pic);
assert(html.includes('href="First-Test.html"'));
for(const lang of ['en','ar']) {
 const md=fs.readFileSync(lang==='en'?'README.md':'README.ar.md','utf8');
 for(const view of ['Cod','Rivals','Result','FpsCod','FpsRivals']){
  const relative='screens/'+view+'-'+lang+'.png';
  assert(quick.includes('src="'+relative+'"')&&md.includes('docs/'+relative),'Missing panel '+relative);
  const bytes=fs.readFileSync('docs/'+relative);
  assert(bytes.readUInt32BE(16)>=1000 && bytes.readUInt32BE(20)>=700,'Image too small '+relative);
 }
}
const catalog=JSON.parse(fs.readFileSync('src/catalog.json','utf8'));
class El{
 constructor(tag){this.tag=tag;this.content='';this.children=[];this.attr={}}
 set innerHTML(v){this.content=v;this.children=[]}
 get innerHTML(){return this.content}
 setAttribute(n,v){this.attr[n]=v}
 replaceChildren(){this.children=[]}
 append(o){this.children.push(o)}
 showModal(){this.visible=true}
}
let els={},copied;
for(const item of html.matchAll(/id="([a-zA-Z0-9]+)"/g)) els[item[1]]=new El(item[1]);
els.catalog.textContent=html.match(/id="catalog">(.+?)<\/script>/)[1];
assert.deepEqual(JSON.parse(els.catalog.textContent),catalog)
let doc={
 documentElement:{},
 createElement:tag=>new El(tag),
 getElementById:id=>{assert(els[id],id);return els[id]},
 querySelectorAll:s=>{assert.equal(s,'.navBtn');return els.navigation.children.filter(e=>e.className==='navBtn')}
};
let sandbox={document:doc,Option:class{constructor(n,id){this.name=n;this.value=id}},setTimeout:()=>1,clearTimeout:()=>{},navigator:{clipboard:{writeText:async s=>{copied=s}}},innerWidth:390,scrollTo:()=>{}};
let script=html.match(/<script>([\s\S]+?)<\/script>/)[1];
new vm.Script(script).runInNewContext(vm.createContext(sandbox),{timeout:1000});
(async()=>{
 for(const lang of ['en','ar']){
  if(lang==='ar') els.toggle.onclick();
  assert.equal(doc.documentElement.lang,lang);
  assert.equal(doc.documentElement.dir,lang==='en'?'ltr':'rtl');
  let btn=doc.querySelectorAll('.navBtn');assert.equal(btn.length,18);
  assert(doc.title.startsWith('v1.2 · '));
  assert(html.includes('.group,.sectionPicker button{color:var(--mint);background:var(--band)}'));
  assert(!html.includes('data-section'));
  const tabs=els.sectionPicker.children;
  assert.equal(tabs.length,catalog.groups.length);
  const headings=els.navigation.children.filter(e=>e.className==='group');
  catalog.groups.forEach((group,i)=>{
   assert.equal(headings[i].textContent,group[lang]);
   assert.equal(headings[i].className,headings[0].className);
   assert.equal(tabs[i].textContent,group[lang]);
  });
  for(const [i,a] of catalog.tools.entries()){
   const expected='.\\START-HERE.cmd '+a.id+(lang==='ar'?' ar':'');
   btn[i].onclick();
   assert.equal(els.advanced.open,false);
   assert.equal(els.page.attr['data-level'],a.level);
   assert.equal(btn[i].attr['aria-pressed'],'true');
   assert.equal(tabs[a.group].attr['aria-pressed'],'true');
   assert.equal(tabs.filter(t=>t.attr['aria-pressed']==='true').length,1);
   tabs[(a.group+1)%tabs.length].onclick();
   tabs[a.group].onclick();
   assert.equal(els.select.value,a.id);
   assert.equal(els.third.textContent,a.after[lang]);
   assert.equal(els.page.attr['data-guide'],a.id==='drivers'?'drivers':'standard');
   assert.equal(els.review.textContent,a.id==='drivers'?a.review[lang]:'');
   assert.equal(els.install.textContent,a.id==='drivers'?a.install[lang]:'');
   assert.equal(els.stuck.textContent,a.helpText[lang]);
   assert(els.second.innerHTML.includes(a.action[lang]));
   assert(els.second.innerHTML.includes(a.nav[lang]));
   assert(els.first.innerHTML.includes('START-HERE.cmd'));
   assert(doc.title.includes(lang==='en'?'Salman’s Unpaid IT Department':'قسم سلمان للدعم الفني بدون راتب'));
   els.advanced.open=true; assert.equal(els.command.textContent,expected);
   assert.equal(els.title.textContent,a.title[lang]);assert.equal(els.tip.textContent,a.tip[lang]);assert.equal(els.select.value,a.id);
   await els.copy.onclick();assert.equal(copied,expected);
   els.next.onclick();assert.equal(els.title.textContent,catalog.tools[(i+1)%18].title[lang]);
   els.select.value=a.id;els.select.onchange();assert.equal(els.command.textContent,expected);
   assert.equal(btn.filter(b=>b.attr['aria-pressed']==='true').length,1);
  }
  els.setup.onclick();assert(els.instructions.visible);assert.equal(els.steps.children.length,5);
  const startup=els.steps.children[0].innerHTML;
  assert(startup.includes('HelpDesk.ps1') && startup.includes('Unblock'));
  assert(startup.includes('walkthrough/Windows-ZIP-Help.png'));
  assert(startup.includes(lang==='en'?'Properties':'خصائص'));
  assert(els.steps.children[1].innerHTML.includes('Extract All'));
  assert(els.steps.children[1].innerHTML.includes(lang==='en'?'new folder':'مجلد جديد'));
  assert.equal(els.setupPictures.innerHTML,els.pictureList.innerHTML);
  const sources=Array.from(els.pictureList.innerHTML.matchAll(/src="(walkthrough\/[^"]+\.png)"/g),m=>m[1]);
  assert.equal(sources.length,15);
  assert(els.pictureList.innerHTML.includes('release/v1.2') && els.pictureList.innerHTML.includes('Download ZIP'));
  assert(els.invoiceTip.textContent.includes(lang==='en'?'coffee':'قهوتك'));
  assert.equal(sources[1],'walkthrough/Windows-ZIP-Help.png');
  for(const pic of sources) assert(fs.existsSync('docs/'+pic),pic);
  console.log(lang,'18 tools passed navigation / command / simulated clipboard / next / mobile selector / setup tests');
 }
})().catch(ex=>{console.error(ex);process.exitCode=1})
// The offline walkthrough and the Windows panel must recommend the same six setups.
const fps=JSON.parse(fs.readFileSync('src/FpsGuide.json','utf8'))
assert.deepEqual(JSON.parse(quick.match(/<script id="fpsData" type="application\/json">(.*?)<\/script>/s)[1]), fps)
assert.deepEqual(Object.keys(fps),['Cod','Rivals'])
for(const game of Object.values(fps)){
 assert.deepEqual(game.options.map(item=>item.size),['1920 × 1080','2560 × 1440','3840 × 2160'])
 for(const setup of game.options){
  assert.equal(setup.rows.length,5)
  assert.equal(new Set(setup.rows.map(row=>row.label)).size,5)
  for(const lang of ['en','ar']){
   assert(setup.first[lang]&&game.path[lang]&&game.fallback[lang])
   for(const row of setup.rows)assert(row.label&&row.value&&row.note[lang])
  }
 }
}
for (const id of ['fpsCod','fpsRivals','out0','out1','out2'])assert(quick.includes('id="'+id+'"'))
console.log('Windows and offline guide settings match across both games and three resolutions.')
