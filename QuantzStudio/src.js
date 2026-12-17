import {basicSetup} from 'codemirror'
import {EditorView,keymap} from '@codemirror/view'
import {Compartment} from '@codemirror/state'
import {oneDark} from '@codemirror/theme-one-dark'
import {html} from '@codemirror/lang-html'
import {python} from '@codemirror/lang-python'
import {LayoutDashboard,SquareCode,Monitor,Settings2,Plus,ChevronRight,ArrowUpRight,Network,Usb,RefreshCw,X,Radio,Cpu,MemoryStick,HardDrive,Thermometer,Wind,Zap,PenLine,Check,Search,Save,Play,Send,FolderOpen,FileCode2,Download,Clock,PanelLeft,Trash2,Server,Activity,Unplug,ArrowLeft,Terminal,Layers,Fullscreen} from 'lucide'

const $=s=>document.querySelector(s), content=$('#content'),dlg=$('#dialog')
const esc=x=>String(x??'').replace(/[&<>"']/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]))
const icon=(paths,size=18)=>`<svg width="${size}" height="${size}" aria-hidden="true" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.8" stroke-linecap="round" stroke-linejoin="round">${paths.map(([tag,obj])=>`<${tag} ${Object.entries(obj).map(([k,v])=>k+'="'+v+'"').join(' ')}/ >`.replace('/ >','/>')).join('')}</svg>`
const btn=(action,ico,label='',cls='',attr='')=>`<button type="button" data-act="${action}" class="${cls}" ${attr}>${ico?icon(ico):''}${label}</button>`
const dot=(on=true)=>`<i class="dot ${on?'on':''}"></i>`
const bar=x=>`<div class="track ${x>85?'warn':''}"><i style="width:${Math.max(0,Math.min(100,Number(x)||0))}%"></i></div>`
const row=(x,y)=>`<div class="flex line"><span class="dim">${esc(x)}</span><b>${esc(y??'—')}</b></div>`
const num=(x,unit='')=>Number.isFinite(x)?x+unit:'—'
const session=location.hash.slice(1)||sessionStorage.getItem('session')
sessionStorage.setItem('session',session);history.replaceState(null,'','/')
async function api(action,obj={}){
 const r=await fetch('/api',{method:'POST',headers:{'X-Quantz':session,'Content-Type':'application/json'},body:JSON.stringify({action,...obj})})
 const data=await r.json()
 if(!r.ok)throw Error(data.error||'Command failed')
 return data
}
const pages={fleet:['Boards',LayoutDashboard],editor:['Code editor',SquareCode],display:['Displays',Monitor],settings:['Settings',Settings2]}
let page='fleet',id='',state={devices:[],limit:30,interval:3},search='',filter='all',timer,editor,project='workbench.html',saved='',dirty=false,loaded='',code,choice='',lastPreview='',isHTML=true
const historyData=new Map(),current=()=>state.devices.find(d=>d.id===id)
const online=d=>d.last>0&&!d.error&&Date.now()-d.last<Math.max(15000,state.interval*3000)
const summary=d=>d.model+'  ·  '+d.address
const dataOf=d=>online(d)?d.metrics:{}
const viewOf=d=>({...dataOf(d),name:d.name,model:d.model})
function toast(msg){
 $('#toast').textContent=msg;$('#toast').className='show'
 clearTimeout(timer);timer=setTimeout(()=>$('#toast').className='',4000)
}
function fail(e){if(dlg.open&&$('#error'))$('#error').textContent=e.message;else toast(e.message)}
function dialog(title,body,apply,label='Save',danger=false){
 dlg.innerHTML=`<form><div class="flex"><h2>${esc(title)}</h2>${btn('close',X,'','tiny','aria-label="Close"')}</div>${body}<div id="error" class="err"></div>${apply?`<div class="actions">${btn('close',null,'Cancel')}<button class="${danger?'danger':'primary'}" type="submit">${label}</button></div>`:''}</form>`
 $('form').onsubmit=async e=>{
  e.preventDefault()
  if(!apply)return
  const b=e.currentTarget.querySelector('[type=submit]');b.disabled=true
  try{await apply(new FormData(e.target));dlg.close();await refresh()}catch(e){fail(e)}finally{b.disabled=false}
 }
 if(!dlg.open)dlg.showModal()
}
function confirmAction(title,msg,ok,fn){dialog(title,`<p>${esc(msg)}</p>`,fn,ok,true)}
function choices(){
 const usb=state.usb||[],lan=state.lan||[]
 const picks=[...usb.map(a=>[a,'usb',Usb,'M1 USB']),...lan.map(a=>[a,'network',Network,'C1 LAN'])]
 return picks.map(([a,k,i,name])=>btn(k,i,esc(name+'  ·  '+a)+icon(ChevronRight),'devicePick',`data-address="${esc(a)}"`)).join('')||`<div class="note">${state.scanning?'Looking for Quantz devices…':'No boards found. Connect the M1 to J1 or join the same network as the C1.'}</div>`
}
function add(){
 dialog('Add a board',`<p>${state.devices.length} of ${state.limit} boards connected or saved</p><div class="flex"><b>Discovered nearby</b>${btn('scan',RefreshCw,'Scan','tiny')}</div><div id="results">${choices()}</div><div class="actions">${btn('network',Network,'Enter C1 address','primary')}</div>`)
 api('scan').then(refresh).catch(fail)
}
function pair(address){
 dialog('Pair a C1',`<p>Use the fingerprint and access key on the board’s setup card. You can also run <code>sudo c1-service card</code> on the C1.</p>
 <label>IP address or .local name<input name="address" required placeholder="10.42.0.1" value="${esc(address)}"></label>
 <label>SHA-256 fingerprint<textarea name="pin" required rows="3" class="mono" spellcheck="false"></textarea></label>
 <label>Access key<input autocomplete="off" type="password" name="token" required></label>
 <label class="row"><input type="checkbox" name="remember" checked>Remember in system keychain</label>`,
 async f=>{await api('pair',{address:f.get('address').trim(),pin:f.get('pin'),token:f.get('token').trim(),remember:f.has('remember')});go('fleet');toast('Board paired')},'Pair board')
}
function chrome(){
 const boards=state.devices
 $('#add').innerHTML=icon(Plus)+'Add board'
 $('#nav').innerHTML=['fleet','editor','display'].map(k=>btn(k,pages[k][1],pages[k][0],page===k||k==='fleet'&&page==='board'?'active':'')).join('')
 $('#bottom').innerHTML=`<div class="capacity"><div class="flex"><span>${state.farm?'Farm Mode':'Board slots'}</span><b>${boards.length} / ${state.limit}</b></div>${bar(100*boards.length/state.limit)}</div>${btn('settings',Settings2,'Settings',page==='settings'?'active':'')}`
 $('#side').innerHTML=boards.map(d=>btn('board',null,dot(online(d))+`<span class="truncate">${esc(d.name)}</span>`,d.id===id&&page==='board'?'active':'',`data-id="${esc(d.id)}"`)).join('')||'<p>No boards paired</p>'
 $('#crumb').innerHTML=page==='board'?btn('fleet',ArrowLeft,'Boards','tiny')+icon(ChevronRight,14)+`<span class="truncate">${esc(current()?.name)}</span>`:`<span class="dim">Workspace</span>${icon(ChevronRight,15)}${pages[page][0]}`
 const n=boards.filter(online).length
 $('#live').innerHTML=dot(n>0)+(n?n+' online':state.scanning?'Discovering':'No boards online')
}
function go(k){
 if(editor){code=editor.state.doc.toString(); editor.destroy();editor=null}
 page=k;content.className='';content.scrollTop=0
 if(['editor','display'].includes(page)){if(current()&&page==='editor')choice=id;work()}
 else if(page==='settings')settings()
 else if(page==='board')details()
 else fleet()
 chrome()
}
function fleet(){
 if(!state.devices.length){
  content.innerHTML=`<div class="panel hero"><div><span class="kicker">QUANTZ STUDIO</span><h1>Connect your<br>first board.</h1><p>Plug an M1 into USB or find a C1 on your local network to start monitoring it here.</p><div class="row">${btn('add',Plus,'Add board','primary')}${btn('editor',SquareCode,'Open editor')}</div></div><img src="board.webp" alt="Quantz C1 carrier board"></div>
  <div class="flex sectionTitle"><h2>Workspace</h2><span id="found" class="dim"></span></div>
  <div class="grid">${[['add',Radio,'Discover devices','Find boards on USB and your network.'],['display',Monitor,'Design a display','Preview a live dashboard or a custom screen.'],['settings',Server,'Farm Mode','Manage up to 100 boards in one workspace.']].map(([k,i,t,desc])=>`<button data-act="${k}" class="tile"><div class="symbol">${icon(i)}</div><span class="arrow">${icon(ArrowUpRight)}</span><h3>${t}</h3><p>${desc}</p></button>`).join('')}</div>`
  drawFleet();return
 }
 content.innerHTML=`<div class="intro flex"><div><h1>${state.farm?'Board farm':'Boards'}</h1><p>Monitoring every ${state.interval} seconds</p></div>${btn('scan',RefreshCw,'Rescan')}</div><div class="stats" id="totals"></div>
 <div class="sectionTitle flex"><h2>All boards</h2><div class="row"><input id="query" aria-label="Search boards" placeholder="Search name or address" value="${esc(search)}"><select aria-label="Filter boards" id="filter"><option value="all">All</option><option>Online</option><option>Offline</option><option>C1</option><option>M1</option></select></div></div><div class="panel table" id="list"></div>`
 $('#filter').value=filter;$('#filter').onchange=e=>{filter=e.target.value;drawFleet()};$('#query').oninput=e=>{search=e.target.value;drawFleet()}
 drawFleet()
}
function stat(i,name,v,u='',tail=''){return `<article><div class="statname">${icon(i,17)}${name}</div><div class="value">${esc(v??'—')}<span>${v==null?'':u}</span></div>${tail}</article>`}
function drawFleet(){
 if(!$('#totals')){
  if(state.devices.length){fleet();return}
  $('#found').textContent=state.scanning?'Looking for boards…':((state.usb?.length||0)+(state.lan?.length||0))+' nearby';return
 }
 if(!state.devices.length){fleet();return}
 const up=state.devices.filter(online),temps=up.map(d=>d.metrics.cpu).filter(Number.isFinite),power=up.map(d=>d.metrics.watts).filter(Number.isFinite)
 $('#totals').innerHTML=stat(Radio,'Online',up.length,' / '+state.devices.length)+stat(Unplug,'Offline',state.devices.length-up.length)+stat(Thermometer,'Hottest CPU',temps.length?Math.max(...temps):null,'°C')+stat(Zap,'Measured power',power.length?power.reduce((a,b)=>a+b,0).toFixed(1):null,'W')
 const filtered=state.devices.filter(d=>(d.name+' '+d.address+' '+d.metrics.serial+' '+d.model).toLowerCase().includes(search.trim().toLowerCase())&&['all',d.model,online(d)?'Online':'Offline'].includes(filter))
 $('#list').innerHTML='<div class="tr"><span>Board</span><span>Status</span><span>Temp</span><span>CPU</span><span>RAM</span><span>Disk</span><span></span></div>'+ (filtered.map(d=>{
  const m=dataOf(d)
  return `<button data-act="board" data-id="${esc(d.id)}" class="tr"><div class="row"><div class="model ${d.model==='M1'?'m1':''}">${d.model}</div><div class="truncate"><b>${esc(d.name)}</b><div class="dim truncate">${esc(d.address)}</div></div></div>${badge(d)}<span>${num(m.cpu,' °C')}</span>${[m.usage,m.memory,m.disk].map(x=>`<span>${num(x,'%')}${Number.isFinite(x)?bar(x):''}</span>`).join('')}${icon(ChevronRight,16)}</button>`
 }).join('')||'<div class="empty">No matching boards</div>')
}
function badge(d){return `<span class="badge ${online(d)?'':'offline'}">${dot(online(d))}${online(d)?'Online':'Offline'}</span>`}
function spark(key){
 const list=(historyData.get(id)||[]).map(m=>m[key]).filter(Number.isFinite)
 if(list.length<2)return ''
 return `<svg class="spark" viewBox="0 0 160 40" preserveAspectRatio="none"><polyline fill="none" stroke="#18a376" stroke-width="2" points="${list.map((v,i)=>i*160/(list.length-1)+','+(38-Math.min(v,100)*.36)).join(' ')}"/></svg>`
}
function details(){
 const d=current();if(!d)return go('fleet')
 content.innerHTML=`<div class="intro flex wrap"><div style="max-width:65%"><div class="row"><h1 class="truncate" id="title">${esc(d.name)}</h1>${btn('rename',PenLine,'','tiny','title="Rename" aria-label="Rename"')}</div><p>${esc(summary(d))}</p></div><div class="row">${d.model==='C1'?btn('control',Settings2,'Controls')+btn('editor',SquareCode,'Edit code','primary'):btn('editor',SquareCode,'Edit code')}</div></div><div id="values"></div>
 ${d.model==='M1'?`<div class="panel details"><h3>USB console</h3><div class="row wrap details">${['version','clock','storage','slot','status','sync','ble on','ble off','ble read'].map(c=>btn('command',null,c==='sync'?'Sync UTC':c,'',`data-cmd="${c}"`)).join('')}</div><div class="console mono details" id="terminal">Choose a command to read the board.</div></div>`:''}
 <div class="flex details"><span class="dim" id="last"></span><div class="row">${d.model==='C1'?btn('network',Network,'Pair again','',`data-address="${esc(d.address)}"`):''}${btn('forget',Trash2,'Remove','danger')}</div></div>`
 drawDetails()
}
function drawDetails(){
 const d=current();if(!d)return go('fleet')
 const m=dataOf(d),ctl=m.controller||{},r=m.radio||{}
 $('#title').textContent=d.name
 $('#last').textContent=d.last?'Last sample  '+new Date(d.last).toLocaleTimeString():'Waiting for a reading'
 $('#values').innerHTML=`${d.error?`<div class="note">${esc(d.error)}</div>`:''}${d.model==='C1'?`<div class="stats">${[[Thermometer,'CPU temp','cpu','°C'],[Cpu,'CPU load','usage','%'],[MemoryStick,'Memory','memory','%'],[HardDrive,'Data disk','disk','%']].map(([ico,label,k,unit])=>stat(ico,label,m[k],unit,spark(k))).join('')}</div>`:''}
 <div class="pair details"><div class="panel"><div class="flex"><h3>Device</h3>${badge(d)}</div>${row('Serial',d.metrics.serial)}${row('Connection',d.model==='M1'?'USB · 115200':'HTTPS · 8443')}${d.model==='C1'?row('Profile',m.settings?.mode)+row('Uptime',Number.isFinite(m.uptime)?Math.floor(m.uptime/3600)+' h '+Math.floor(m.uptime%3600/60)+' min':null)+row('CPU ceiling',num(m.cap,'%')):row('Onboard capacity',m.bytes?(m.bytes/1e9).toFixed(2)+' GB':null)+row('RTC',m.clock)}</div>
 <div class="panel">${d.model==='C1'?'<h3>Cooling & power</h3>'+row('Fan speed',num(ctl.rpm,' RPM'))+row('Fan duty',num(ctl.fan,'%'))+row('Heatsink',num(ctl.sink,' °C'))+row('Input power',num(m.watts,' W'))+row('Supply',Number.isFinite(ctl.mv)?(ctl.mv/1000).toFixed(2)+' V':null)+(ctl.stall?'<div class="err">Fan stalled</div>':''):'<h3>Radio</h3>'+row('Name',r.radio)+row('Wi-Fi address',r.ip)+row('Bluetooth',typeof r.ble==='boolean'?(r.ble?'On':'Off'):null)+row('BLE clients',r.clients)+(m.message?row('Radio status',m.message):'')}</div></div>`
}
function settings(){
 content.innerHTML=`<div class="settings"><h1>Settings</h1><div class="panel"><h3>Device management</h3><label class="row"><input type="checkbox" id="farm" ${state.farm?'checked':''}>Farm Mode</label><p>Connect up to 100 boards. Standard mode supports 30. Saved offline boards keep their slots.</p>
 <label>Refresh readings every<select id="rate">${[2,3,5,10,15,30,60].map(n=>`<option value="${n}" ${state.interval===n?'selected':''}>${n} seconds</option>`).join('')}</select></label>
 <div class="actions">${btn('apply',Check,'Save settings','primary')}</div></div><div class="panel"><h3>Project folder</h3><div class="note mono">${esc(state.folder)}</div><p>Open files in this folder from the code editor. Access keys stay in your system keychain when you select Remember.</p></div><p>Quantz Studio 1.0.0 · M1 USB and C1 network</p></div>`
}

import {templates} from './examples.js'
code=templates[project];saved=code
const mode=new Compartment
function language(){return project.endsWith('.py')?python():project.endsWith('.html')?html():[]}
function selected(){return state.devices.find(d=>d.id===choice)}
function selectBoards(){
 if(!$('#target'))return
 const htmlStr='<option value="">Local preview</option>'+state.devices.map(d=>`<option value="${esc(d.id)}">${esc(d.name)} · ${d.model}${online(d)?'':' (offline)'}</option>`).join('')
 if($('#target').innerHTML!==htmlStr)$('#target').innerHTML=htmlStr
 if(!selected())choice=''
 $('#target').value=choice
 const able=selected()?.model==='C1'&&!!selected()?.metrics.studio&&online(selected())
 for(const action of ['publish','pull','clear']){
  const b=$('[data-act="'+action+'"]')
  if(b){b.disabled=!able||(action==='publish'&&!project.endsWith('.html'));b.title=able?'Quantz Display':'Select an online C1 with Studio support'}
 }
}
function work(){
 content.className='work'
 const edit=page==='editor'
 content.innerHTML=`<div class="toolbar flex"><div class="row wrap">
 ${btn('new',FileCode2,'New')}${btn('open',FolderOpen,'Open')}
 ${edit?`<input aria-label="Project filename" id="filename" class="mono" spellcheck="false" value="${esc(project)}">${btn('save',Save,'Save')}`:btn('editor',SquareCode,'Edit code')}
 </div><div class="row wrap"><select id="target" aria-label="Board output" style="max-width:200px"></select>${btn('publish',Send,'Send to C1','primary')}</div></div>
 <div class="workspace ${edit?'':'only'}">${edit?`<div class="editor"><div class="strip flex"><span>${icon(SquareCode)} &nbsp; Source</span><span id="dirty"></span></div><div id="edit"></div></div>`:''}
 <div class="preview"><div class="strip flex"><span class="row">${icon(Monitor,16)} <span id="previewTitle">Preview</span></span><div class="row">${btn('run',Play,'Run','tiny')}${btn(edit?'display':'editor',edit?Fullscreen:PanelLeft,'','tiny','title="Toggle editor" aria-label="Toggle editor"')}</div></div><div class="screen" id="screen"></div></div></div>
 <div class="flex wrap foot"><span class="dim grow" id="hint"></span><div class="row">${btn('pull',Download,'Read C1 screen','tiny')}${btn('clear',X,'Clear screen','tiny')}</div></div>`
 if(edit){
  editor=new EditorView({parent:$('#edit'),doc:code,extensions:[basicSetup,oneDark,mode.of(language()),EditorView.lineWrapping,keymap.of([{key:'Mod-s',run:()=>{save().catch(fail);return true}}]),EditorView.updateListener.of(update=>{if(update.docChanged){code=update.state.doc.toString();changes()}})]})
  $('#filename').oninput=e=>{project=e.target.value;editor.dispatch({effects:mode.reconfigure(language())});changes();selectBoards()}
  changes()
 }
 $('#target').onchange=e=>{choice=e.target.value;selectBoards();sendMetrics()}
 selectBoards()
 if(project in templates&&code===templates[project]||lastPreview===code)preview()
 else $('#screen').innerHTML='<p>Press Run to preview this HTML file.</p>'
 hints()
}
function hints(){
 if(!$('#hint'))return
 $('#hint').textContent=!project.endsWith('.html')?'Source file · Save locally. Open HTML to run a display.':selected()?.model==='M1'?'M1 telemetry is available in the local preview.':selected()&&!selected().metrics.studio?'Install the C1 Studio service for screen output.':'On the C1, open Quantz Display to show the sent screen.'
}
function changes(){
 dirty=code!==saved||!!loaded&&project!==loaded
 if($('#dirty'))$('#dirty').textContent=(dirty?'Edited · ':'')+new TextEncoder().encode(code).length.toLocaleString()+' B'
 hints()
}
function sendMetrics(){
 const d=selected()
 $('#screen iframe')?.contentWindow?.postMessage({quantz:d?viewOf(d):{}},'*')
 hints()
}
function preview(){
 if(!project.endsWith('.html')){$('#screen').innerHTML='<p>Display previews run HTML, CSS and JavaScript.</p>';return}
 lastPreview=code
 const frame=document.createElement('iframe')
 frame.title='Isolated display preview';frame.setAttribute('sandbox','allow-scripts')
 frame.srcdoc=`<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data: blob:; form-action 'none'; base-uri 'none'">`+code
 frame.onload=sendMetrics;$('#screen').replaceChildren(frame)
 $('#previewTitle').textContent=project
}
async function save(){
 await api('save',{source:code,file:project,overwrite:loaded===project})
 saved=code;loaded=project;changes();toast('Saved '+project)
}
function replaceFile(name,text,existing=false){
 if(editor){editor.destroy();editor=null}
 loaded=existing?name:'';project=name;code=text;saved=existing?code:(templates[name]??'');lastPreview=''
 dlg.close();go('editor')
}
async function picker(isNew){
 const list=isNew?Object.keys(templates):(await api('files')).files
 dialog(isNew?'Start from a template':'Open project',`<p>${isNew?'Choose a file to edit.':esc(state.folder)}</p>${dirty?'<div class="note">Opening a file will discard unsaved edits.</div>':''}${list.map(f=>btn(isNew?'template':'file',FileCode2,esc(f),'devicePick',`data-file="${esc(f)}"`)).join('')||'<div class="note">Save your first project or place a file in the project folder.</div>'}`)
}
function controls(){
 const d=current(),cfg=d.metrics.settings
 if(!cfg)throw Error('Wait for a C1 reading')
 dialog('C1 controls',`<label>Performance profile<select name="mode">${['adaptive','multicore','balanced','quiet'].map(n=>`<option ${cfg.mode===n?'selected':''}>${n}</option>`).join('')}</select></label>${[['floor','Minimum fan duty (%)',25,100],['limit','Power budget (W)',10,40],['hz','Auxiliary PWM (Hz)',100,100000],['duty','Auxiliary duty (%)',0,100]].map(([k,name,lo,hi])=>`<label>${name}<input name="${k}" required type="number" min="${lo}" max="${hi}" value="${Number(cfg[k])}"></label>`).join('')}`,async f=>{
  const settings=Object.fromEntries(f)
  for(const k of ['floor','limit','hz','duty'])settings[k]=Number(settings[k])
  await api('settings',{id:d.id,settings});toast('Controls applied')
 },'Apply')
}
let tick=0
async function refresh(){
 const job=++tick
 const result=await api('state')
 if(job!==tick)return
 state=result;state.devices.sort((a,b)=>a.name.localeCompare(b.name,undefined,{numeric:true}))
 for(const d of state.devices){
  if(!online(d))continue
  let h=historyData.get(d.id)||[]
  if(h.at(-1)?.sample!==d.last)h.push({...d.metrics,sample:d.last})
  historyData.set(d.id,h.slice(-60))
 }
 chrome()
 if($('#results'))$('#results').innerHTML=choices()
 if(!content.children.length)go('fleet')
 else if(page==='fleet')drawFleet()
 else if(page==='board')drawDetails()
 else if(page!=='settings'){selectBoards();sendMetrics()}
}
async function click(b){
 const {act,address,cmd,file}=b.dataset
 const d=current()
 if(act in pages)return go(act)
 switch(act){
 case 'close':dlg.close();break
 case 'add':add();break
 case 'scan':await api('scan');toast('Scanning USB and local network');break
 case 'network':pair(address||'');break
 case 'usb':await api('usb',{address});dlg.close();go('fleet');toast('M1 connected');break
 case 'board':id=b.dataset.id;choice=id;go('board');break
 case 'rename':dialog('Name your board',`<label>Board name<input name="name" maxlength="48" required value="${esc(d.name)}"></label><p>${d.metrics.studio?'Saved on this C1.':'Saved in this workspace.'}</p>`,async f=>{await api('rename',{id,name:f.get('name')});toast('Board renamed')});break
 case 'control':controls();break
 case 'forget':confirmAction('Remove board?',d.name+' will be removed from this workspace and its saved key will be deleted.','Remove',async()=>{await api('forget',{id});historyData.delete(id);id='';go('fleet')});break
 case 'apply':await api('preferences',{farm:$('#farm').checked,interval:+$('#rate').value});toast('Settings saved');break
 case 'command':{
  const terminal=$('#terminal')
  terminal.textContent='> '+cmd+' …'
  const res=await api('console',{id,command:cmd})
  terminal.textContent='> '+cmd+'\n'+res.output
  break
 }
 case 'run':preview();break
 case 'save':await save();break
 case 'new':await picker(true);break
 case 'open':await picker(false);break
 case 'template':replaceFile(file,templates[file]);break
 case 'file':replaceFile(file,(await api('open',{file})).source,true);break
 case 'pull':{
  const src=(await api('pull',{id:choice})).source
  if(!src)throw Error('This C1 has no display project')
  if(dirty)confirmAction('Replace current edits?','Unsaved edits will be discarded.','Read screen',()=>replaceFile('screen.html',src))
  else replaceFile('screen.html',src)
  break
 }
 case 'publish':case 'clear':{
  const target=selected(),clear=act==='clear',source=clear?'':code
  dialog(clear?'Clear display?':'Send to '+target.name+'?',`<p>${clear?'Return to the waiting screen.':'Replace the current C1 display with '+esc(project)+'. Open Quantz Display on the C1 to view it.'}</p>`,async()=>{await api('publish',{id:target.id,source});toast(clear?'Display cleared':'Sent to '+target.name)},clear?'Clear':'Send',clear)
  break
 }
 }
 await refresh()
}
document.addEventListener('click',async e=>{
 const b=e.target.closest('button[data-act]');if(!b||b.disabled)return
 b.disabled=true
 try{await click(b)}catch(e){fail(e)}finally{b.disabled=false}
})
refresh().catch(fail);setInterval(()=>refresh().catch(fail),1500)

