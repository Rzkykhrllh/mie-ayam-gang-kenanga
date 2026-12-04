'use strict';
const $=sel=>document.querySelector(sel);
const stage=$('#stage'), main=$('#main'), nav=$('#nav'), ticket=$('#ticket'), modal=$('#modal'), ghost=$('#drag-ghost');
for(const [key,source] of Object.entries(ART)){
  let url=source;
  if(source.startsWith('data:')){
    const split=source.indexOf(',');
    const type=source.slice(5,source.indexOf(';'));
    const bytes=Uint8Array.from(atob(source.slice(split+1)),char=>char.charCodeAt(0));
    url=URL.createObjectURL(new Blob([bytes],{type}));
  }
  stage.style.setProperty('--'+key,`url("${url}")`);
}
let state=makeState(), muted=false, soundCtx=null, last=performance.now(), toastTimer, drag=null, pour=null;
const heard={tap:[350,240,.06],start:[190,300,.15],ready:[660,920,.2],order:[450,620,.25],serve:[550,1000,.26]};
function sound(kind){
  if(muted||!soundCtx||soundCtx.state!=='running')return;
  const [a,b,duration]=heard[kind];
  const t=soundCtx.currentTime,o=soundCtx.createOscillator(),g=soundCtx.createGain();
  o.type='sine';o.frequency.setValueAtTime(a,t);o.frequency.exponentialRampToValueAtTime(b,t+duration*.8);
  g.gain.setValueAtTime(.06,t);g.gain.exponentialRampToValueAtTime(.001,t+duration);
  o.connect(g).connect(soundCtx.destination);o.start(t);o.stop(t+duration);
}
function wake(){
  if(!soundCtx){
    const Audio=window.AudioContext||window.webkitAudioContext;
    if(Audio)try{soundCtx=new Audio();}catch{}
  }
  if(soundCtx?.state==='suspended')soundCtx.resume().catch(()=>{});
  state.running=true;
}
function toast(message){
  const el=$('#toast');el.textContent=message;el.classList.add('show');
  clearTimeout(toastTimer);toastTimer=setTimeout(()=>el.classList.remove('show'),2300);
}
function label(action,value,text,cls='control',attrs=''){
  return `<button type="button" class="${cls}" data-action="${action}" data-value="${value}" ${attrs}>${text}</button>`;
}
function sprite(key,cls=''){
  return `<span aria-hidden="true" class="sprite sprite-${key} ${cls}"></span>`;
}
function go(page){
  state.page=page;state.ingredient=null;state.seasoning=null;
}
function renderShell(){
  const waiting=state.people.filter(p=>visible(state,p)&&p.taken===null).length;
  const ready=state.pots.filter(p=>p&&potRatio(state,p)>=RULES.readyAt).length;
  nav.innerHTML=stations.map(([id,title])=>{
    const number=id==='pesan'?waiting:id==='rebus'?ready:0;
    return label('station',id,`<span class="navicon icon-${id}" aria-hidden="true"></span><span>${title}</span>${number?`<b>${number}</b>`:''}`,'control nav'+(state.page===id?' on':''),state.page===id?'aria-current="page"':'');
  }).join('');
  $('#tickets').innerHTML=state.people.map((p,i)=>{
    if(p.taken===null)return '';
    return label('ticket',i,p.order.name,'tab'+(state.active===i?' on':''),p.result?'disabled':'');
  }).join('');
  $('#sound').setAttribute('aria-pressed',String(muted));
}
function renderTicket(){
  const p=activeFor(state);
  if(!p){
    ticket.innerHTML='<h2>Pesanan</h2><p class="ticket-empty">Catat pesanan pelanggan buat pasang tiket di sini.</p>';
    return;
  }
  const {order}=p;
  const items=Object.entries(order.items).map(([id,count])=>count>1?`${count} ${lower(ingredients[id].name)}`:ingredients[id].name).join(' · ');
  const spices=Object.entries(order.spice).map(([id,count])=>count>1?`${seasonings[id].name} ${count} takar`:`${seasonings[id].name} ringan`).join(' · ');
  const rows=[['rebus','MI',order.kind],['topping','TOPPING',items],['racik','RACIKAN',spices],['sajikan','KUAH',order.broth]];
  ticket.innerHTML=`<h2>${p.order.name.toLocaleUpperCase('id-ID')}</h2>`+rows.map(([pg,title,value])=>
    `<div class="ticket-section${state.page===pg?' on':''}"><div class="content"><strong>${title}</strong><span>${value}</span></div></div>`).join('');
}
function ageText(p){
  return p.result?'Sudah makan':p.taken===null?'Menunggu':'Pesanan dicatat';
}
function orderView(){
  const open=state.people.map((p,i)=>({p,i})).filter(({p})=>visible(state,p)&&!p.result);
  if(!open.length)return '<div class="scene"><div class="empty-message">Warung lagi lengang.<span class="hint">Pelanggan berikutnya lagi jalan ke sini.</span></div></div>';
  const {p,i}=open.find(x=>x.i===state.focus)||open[0];
  const actor=p.order.actor;
  return `<div class="scene">
    <div class="character actor ${actor}" aria-hidden="true"></div>
    <div class="speech"><strong>${p.order.name}</strong>${p.order.line}</div>
    <div class="counter">
      <div class="customer-buttons">${open.map(({p:entry,i:j})=>label('customer',j,`${entry.order.name}<small>${ageText(entry)}</small><span class="patience"><i data-patience="${j}"></i></span>`,'control customer'+(i===j?' on':''))).join('')}</div>
      ${p.taken===null?label('take',i,'Catat Pesanan','control green'):label('station','rebus','Ke Rebus','control green')}
    </div>
  </div>`;
}
function stockView(action){
  return `<div class="stock-list">${state.stock.map(n=>label(action,n.id,`${sprite(noodleSprite(n.kind))}<span>Mi ${n.kind}<small>${readiness(n.ratio)==='Siap angkat'?'Matang pas':n.ratio<RULES.readyAt?'Masih keras':'Agak lembek'}</small></span>`,'stock-item')).join('')}</div>`;
}
function boilView(){
  const pots=state.pots.map((pot,i)=>{
    const contents=pot?basketSprite(pot.kind):'a';
    const time=pot?`<span class="steam"></span><span class="steam"></span>`:'';
    return label('basket',i,`${sprite(contents)}${time}<span class="basket-label"><span data-state="${i}">${pot?'Rebus':'+ Isi mi'}</span>${pot?`<span class="progress" style="display:block"><i data-progress="${i}"></i></span>`:''}</span>`,
      'basket'+(i===state.pot&&pot?' sel':''),`aria-label="Saringan ${i+1}"`);
  }).join('');
  return `<div class="scene boil">
    <div class="cooker" aria-label="Empat saringan rebus">${pots}</div>
    <div class="stock"><h2>Mi di mangkuk · ${state.stock.length}</h2>${state.stock.length?stockView('inspect'):'<p>Angkat mi dari saringan buat isi mangkuk.</p>'}</div>
    <div class="boil-controls">
      ${['Keriting','Kecil'].map(n=>label('noodle',n,'Mi '+n,'control'+(state.noodle===n?' on':''))).join('')}
      <span class="cook-note">Sawi ikut direbus.</span>
      ${label('lift','','Angkat','control hot',state.pots[state.pot]?'':'disabled')}
    </div>
  </div>`;
}
function emptyBowl(){
  const p=activeFor(state);
  if(!p)return `<div class="scene"><div class="empty-message"><p>Catat pesanan dulu.</p>${label('station','pesan','Ke Meja Pesanan','control green')}</div></div>`;
  if(!state.stock.length)return `<div class="scene"><div class="empty-message"><p>Belum ada mi di mangkuk.</p>${label('station','rebus','Ke Rebus','control green')}</div></div>`;
  return `<div class="scene choice-stock"><div class="empty-message"><p>Pilih mangkuk buat ${p.order.name}.</p>${stockView('assign')}</div></div>`;
}
function dish(b,interactive=false){
  const broth=b.broth==='Pisah'?sprite('k','broth'):'';
  const toppings=b.toppings.map(t=>`<span class="placed sprite sprite-${ingredients[t.id].sprite}" style="left:${t.x}%;top:${t.y}%"></span>`).join('');
  return `<div class="dish${b.broth==='Jadi Satu'?' sauced':''}" ${interactive?'id="target-dish" role="button" tabindex="0" aria-label="Taruh topping di mangkuk"':''}>${sprite(noodleSprite(b.noodle.kind),'bowl')}${toppings}${broth}</div>`;
}
function toppingView(){
  const p=activeFor(state);
  if(!p?.bowl)return emptyBowl();
  const trays=Object.entries(ingredients).map(([id,item])=>
    `<button class="control tray${state.ingredient===id?' on':''}" data-ingredient="${id}" aria-pressed="${state.ingredient===id}">${sprite(item.sprite)}<span>${item.name}</span></button>`).join('');
  const count=p.bowl.toppings.length;
  return `<div class="scene prep">
    <div class="prep-work">
      <div class="board">${dish(p.bowl,true)}</div>
      <div class="prep-aside">
        <p>Pilih bahan lalu ketuk mangkuk, atau seret topping langsung.</p>
        ${label('undo','','Urungkan','control',count?'':'disabled')}
        ${label('station','racik','Ke Racik','control green')}
      </div>
    </div>
    <div class="trays">${trays}</div>
  </div>`;
}
function spiceView(){
  const p=activeFor(state);
  if(!p?.bowl)return emptyBowl();
  const seasoning=state.seasoning, target=p.order.spice[seasoning]||0;
  return `<div class="scene prep">
    <div class="prep-work">
      <div class="board">${dish(p.bowl)}<span class="spice-dust" aria-hidden="true"></span></div>
      <div class="prep-aside">
        ${seasoning?`<div class="callout meter">${seasonings[seasoning].name}
          <div class="progress" role="meter" aria-label="Takaran" aria-valuemin="0" aria-valuemax="4"><i id="spice-fill"></i>${target?`<span class="mark" style="left:${(target-.18)*25}%;width:9%"></span>`:''}</div>
          <small id="spice-num"></small>
        </div>${label('undo-spice','','Kosongkan bumbu ini','control')}`:'<p>Tahan botol buat racik. Bidik garis takaran sesuai tiket.</p>'}
        ${label('station','sajikan','Ke Sajikan','control green')}
      </div>
    </div>
    <div class="trays">${Object.entries(seasonings).map(([id,sp])=>
      `<button class="control tray${seasoning===id?' on':''}" data-seasoning="${id}" aria-pressed="${seasoning===id}"><span class="condiment-art condiment-${id}" aria-hidden="true"></span><span>${sp.name}</span></button>`).join('')}
    </div>
  </div>`;
}
function serveView(){
  const p=activeFor(state);
  if(!p?.bowl)return emptyBowl();
  return `<div class="scene serve-scene">
    <div class="board">${dish(p.bowl)}</div>
    <div class="serve-controls">
      ${['Pisah','Jadi Satu'].map(value=>label('broth',value,'Kuah '+value,'control'+(p.bowl.broth===value?' on':''))).join('')}
      ${label('serve','','Sajikan','control hot')}
    </div>
  </div>`;
}
const remarks=['Maaf ya, tadi nunggu agak lama.','Minya belum pas nih, cek rebusannya ya.','Coba cek topping di tiketku lagi, ya.','Racikannya belum pas nih.','Aku pesen kuahnya beda, ya.'];
function renderModal(){
  if(!state.modal&&!state.done){modal.hidden=true;modal.innerHTML='';return;}
  modal.hidden=false;
  if(state.done){
    const served=state.people.filter(p=>p.result);
    modal.innerHTML=`<section class="card"><h2>Warung Tutup</h2><p>${served.length} dari ${orders.length} pesanan tersaji</p><div class="total">${currency(state.tip)}</div>
    <p>Rata-rata ${served.length?Math.round(served.reduce((n,p)=>n+p.result.overall,0)/served.length)+'/100':'—'}</p>${label('restart','','Main Lagi','control green')}</section>`;
    return;
  }
  const result=state.modal,p=state.people[result.id],low=Math.min(...result.scores);
  modal.innerHTML=`<section class="card"><div class="character ${p.order.actor}" aria-hidden="true"></div><h2>${p.order.name}</h2><div class="total">${result.overall}/100 · ${currency(result.tip)}</div>
    <p>${low>=70?'Mantap, makasih! Besok mampir lagi, ya.':remarks[result.scores.indexOf(low)]}</p>
    <dl>${['Tunggu','Rebus','Topping','Racikan','Kuah'].map((name,i)=>`<dt>${name}</dt><dd>${result.scores[i]}/100</dd>`).join('')}</dl>
    ${label('continue','','Lanjut','control green')}</section>`;
}
function render(){
  renderShell();renderTicket();
  const title=stations.find(([id])=>id===state.page)[2];
  const template={pesan:orderView,rebus:boilView,topping:toppingView,racik:spiceView,sajikan:serveView}[state.page];
  main.innerHTML=`<h1>${title}</h1>${template()}`;
  renderModal();updateLabels();
}
function updateLabels(){
  const minute=Math.floor(state.elapsed*2);
  const clock=$('#clock'), stamp=minute+'-'+state.tip;
  if(clock.dataset.stamp!==stamp){
    clock.dataset.stamp=stamp;
    clock.innerHTML=`${String(11+Math.floor(minute/60)).padStart(2,'0')}.${String(minute%60).padStart(2,'0')}<span>${currency(state.tip)}</span>`;
  }
  document.querySelectorAll('[data-patience]').forEach(el=>{
    const p=state.people[Number(el.dataset.patience)];
    el.style.width=100*clamp(1-(state.elapsed-(p.taken??p.order.at))/RULES.patience)+'%';
  });
  for(const [i,pot] of state.pots.entries()){
    if(!pot)continue;
    const ratio=potRatio(state,pot);
    const text=main.querySelector(`[data-state="${i}"]`);
    const bar=main.querySelector(`[data-progress="${i}"]`);
    if(text){
      const status=readiness(ratio);
      if(text.textContent!==status)text.textContent=status;
      text.parentElement.dataset.ready=status==='Siap angkat'?'yes':'no';
    }
    if(bar){bar.style.width=100*clamp(ratio/RULES.cruise)+'%';bar.className=ratio>RULES.overAt?'over':ratio>=RULES.readyAt?'ready':'';}
  }
  const spiceFill=$('#spice-fill');
  if(spiceFill){
    const amount=activeFor(state)?.bowl?.spice[state.seasoning]||0;
    spiceFill.style.width=amount*25+'%';
    spiceFill.parentElement.setAttribute('aria-valuenow',amount.toFixed(2));
    $('#spice-num').textContent=amount.toLocaleString('id-ID',{maximumFractionDigits:1})+' takar';
  }
}
function tapAction(action,value){
  if(action==='mute'){
    muted=!muted;$('#sound').setAttribute('aria-pressed',String(muted));return;
  }
  if(state.done&&action!=='restart')return;
  if(state.modal&&action!=='continue')return;
  if(action==='restart'){
    state=makeState();render();return;
  }
  wake();
  const index=Number(value);
  const b=activeFor(state)?.bowl;
  switch(action){
    case 'station':go(value);break;
    case 'customer':state.focus=index;break;
    case 'take':
      if(takeOrder(state,index)){sound('order');toast('Tiket dicatat. Mi bisa mulai direbus.');}
      break;
    case 'ticket':
      if(takeOrder(state,index)){state.focus=index;state.ingredient=null;state.seasoning=null;}
      break;
    case 'noodle':state.noodle=value;break;
    case 'basket':
      if(addPot(state,index))sound('start');
      else state.pot=index;
      break;
    case 'lift':{
      const n=lift(state,state.pot);
      if(n){
        sound('start');
        toast(readiness(n.ratio)==='Siap angkat'?'Mi matang pas. Siap dipakai.':'Mi dipindah ke mangkuk.');
        const next=state.pots.findIndex(Boolean);
        if(next>=0)state.pot=next;
      }
      break;
    }
    case 'inspect':
      if(!activeFor(state)){toast('Catat pesanan sebelum pilih mangkuk.');break;}
      if(activeFor(state).bowl){toast('Pesanan ini sudah punya mangkuk.');break;}
      if(useStock(state,index))go('topping');
      break;
    case 'assign':if(useStock(state,index))toast('Mangkuk dipakai buat '+activeFor(state).order.name+'.');break;
    case 'undo':b?.toppings.pop();break;
    case 'undo-spice':if(b&&state.seasoning)delete b.spice[state.seasoning];break;
    case 'broth':if(b)b.broth=value;break;
    case 'serve':if(serveOrder(state))sound('serve');break;
    case 'continue':
      state.modal=null;
      if(state.people.every(p=>p.result)||state.elapsed>=RULES.day)state.done=true;
      else{
        const next=state.people.findIndex(p=>p.taken!==null&&!p.result);
        state.active=next>=0?next:null;
        state.focus=next>=0?next:0;
        go('pesan');
      }
      break;
    default:return;
  }
  render();
}
function putTopping(id,clientX,clientY){
  const b=activeFor(state)?.bowl, el=$('#target-dish');
  if(!el||!b||!ingredients[id])return false;
  const box=el.getBoundingClientRect();
  const x=clientX===undefined?50:(clientX-box.left)*100/box.width;
  const y=clientY===undefined?43:(clientY-box.top)*100/box.height;
  if(((x-50)/44)**2+((y-44)/38)**2>1)return false;
  b.toppings.push({id,x:clamp(x,19,80),y:clamp(y,18,65)});
  sound('tap');return true;
}
function spiceAdd(amount){
  if(!pour)return;
  pour.bowl.spice[pour.id]=clamp((pour.bowl.spice[pour.id]||0)+amount,0,4);
}
function resize(){
  const viewport=window.visualViewport;
  stage.style.setProperty('--scale',Math.min((viewport?.width||innerWidth)/1280,(viewport?.height||innerHeight)/720));
}
addEventListener('resize',resize);
window.visualViewport?.addEventListener('resize',resize);
stage.addEventListener('click',e=>{
  if(e.detail===0&&e.target.closest('[data-ingredient]')){
    state.ingredient=e.target.closest('[data-ingredient]').dataset.ingredient;render();return;
  }
  if(e.detail===0&&e.target.closest('[data-seasoning]')){
    const b=activeFor(state)?.bowl,id=e.target.closest('[data-seasoning]').dataset.seasoning;
    if(b){state.seasoning=id;b.spice[id]=clamp((b.spice[id]||0)+.25,0,4);render();}
    return;
  }
  const control=e.target.closest('[data-action]');
  if(control&&!control.disabled)tapAction(control.dataset.action,control.dataset.value);
});
stage.addEventListener('keydown',e=>{
  if((e.key==='Enter'||e.key===' ')&&e.target.id==='target-dish'&&state.ingredient){
    e.preventDefault();putTopping(state.ingredient);render();
  }
});
stage.addEventListener('pointerdown',e=>{
  if(e.button!==0||!e.isPrimary||state.modal||state.done)return;
  const id=e.target.closest('[data-ingredient]')?.dataset.ingredient;
  const spice=e.target.closest('[data-seasoning]')?.dataset.seasoning;
  const b=activeFor(state)?.bowl;
  if(id){
    wake();e.preventDefault();stage.setPointerCapture(e.pointerId);
    drag={id,pointer:e.pointerId,x:e.clientX,y:e.clientY,moved:false};
  }else if(spice&&b){
    wake();e.preventDefault();stage.setPointerCapture(e.pointerId);
    state.seasoning=spice;pour={id:spice,bowl:b,pointer:e.pointerId,seconds:0};stage.classList.add('pouring');
    render();
  }else if(e.target.closest('#target-dish')&&state.ingredient){
    wake();e.preventDefault();
    if(putTopping(state.ingredient,e.clientX,e.clientY))render();
  }
});
stage.addEventListener('pointermove',e=>{
  if(drag?.pointer!==e.pointerId)return;
  if(!drag.moved&&Math.hypot(e.clientX-drag.x,e.clientY-drag.y)<7)return;
  drag.moved=true;
  const box=stage.getBoundingClientRect(), factor=1280/box.width;
  ghost.className=`sprite sprite-${ingredients[drag.id].sprite} show`;
  ghost.style.left=(e.clientX-box.left)*factor+'px';
  ghost.style.top=(e.clientY-box.top)*factor+'px';
});
function endPointer(e,cancel){
  if(drag?.pointer===e.pointerId){
    const {id,moved}=drag;drag=null;ghost.classList.remove('show');
    if(!cancel){
      if(moved)putTopping(id,e.clientX,e.clientY);
      else state.ingredient=state.ingredient===id?null:id;
      render();
    }
  }
  if(pour?.pointer===e.pointerId){
    if(!cancel&&pour.seconds<.13)spiceAdd(.25);
    pour=null;stage.classList.remove('pouring');updateLabels();
  }
}
stage.addEventListener('pointerup',e=>endPointer(e,false));
stage.addEventListener('pointercancel',e=>endPointer(e,true));
stage.addEventListener('lostpointercapture',e=>endPointer(e,true));
stage.addEventListener('contextmenu',e=>e.preventDefault());
function frame(now){
  const dt=clamp((now-last)/1000,0,.12);last=now;
  if(state.running&&!state.done&&!state.modal){
    state.elapsed=Math.min(RULES.day,state.elapsed+dt);
    const arrived=orders.filter(o=>state.elapsed>=o.at).length;
    if(arrived>state.lastArrivals){
      state.lastArrivals=arrived;sound('order');toast(orders[arrived-1].name+' datang.');
      if(!drag&&!pour)render();else renderShell();
    }
    let changed=false;
    for(const pot of state.pots)if(pot&&!pot.notified&&potRatio(state,pot)>=RULES.readyAt){
      pot.notified=true;changed=true;sound('ready');
    }
    if(changed)renderShell();
    if(pour){pour.seconds+=dt;if(pour.seconds>=.11)spiceAdd(dt*RULES.gauge);}
    if(state.elapsed>=RULES.day){state.done=true;drag=null;pour=null;stage.classList.remove('pouring');ghost.classList.remove('show');render();}
  }
  updateLabels();
  requestAnimationFrame(frame);
}
resize();render();requestAnimationFrame(frame);
